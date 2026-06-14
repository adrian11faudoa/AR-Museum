-- ============================================================
-- AR Museum — Initial Database Migration
-- Aurora PostgreSQL 15 — Multi-tenant with Row Level Security
-- ============================================================

-- ── Extensions ───────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";       -- fuzzy text search
CREATE EXTENSION IF NOT EXISTS "btree_gin";     -- GIN index support
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements";

-- ── Enum types ───────────────────────────────────────────────
CREATE TYPE exhibit_category AS ENUM (
  'artifact', 'painting', 'sculpture', 'fossil',
  'manuscript', 'installation', 'digital'
);

CREATE TYPE user_role AS ENUM ('visitor', 'editor', 'curator', 'admin');

CREATE TYPE subscription_tier AS ENUM ('starter', 'growth', 'enterprise');

CREATE TYPE ar_asset_type AS ENUM (
  'model_primary', 'model_lod_1', 'model_lod_2',
  'audio_narration', 'audio_ambience',
  'video_reconstruction', 'image_reference',
  'sign_language_video', 'animation_sequence'
);

CREATE TYPE interaction_type AS ENUM (
  'ar_recognized', 'ar_model_viewed', 'ar_animation_played',
  'audio_played', 'audio_completed',
  'quiz_started', 'quiz_completed',
  'exhibit_bookmarked', 'exhibit_shared',
  'tour_started', 'tour_completed',
  'navigation_used', 'treasure_hunt_clue', 'feedback_submitted'
);

-- ── Museums (tenant root) ─────────────────────────────────────
CREATE TABLE museums (
  id               UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  name             VARCHAR(255) NOT NULL,
  slug             VARCHAR(100) NOT NULL UNIQUE,
  timezone         VARCHAR(50)  NOT NULL DEFAULT 'UTC',
  subscription_tier subscription_tier NOT NULL DEFAULT 'starter',
  settings         JSONB        NOT NULL DEFAULT '{}',
  is_active        BOOLEAN      NOT NULL DEFAULT true,
  created_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_museums_slug ON museums(slug);

-- ── Galleries ─────────────────────────────────────────────────
CREATE TABLE galleries (
  id          UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
  museum_id   UUID         NOT NULL REFERENCES museums(id) ON DELETE CASCADE,
  name        VARCHAR(255) NOT NULL,
  floor       SMALLINT     NOT NULL DEFAULT 1,
  coordinates JSONB,       -- SVG/floor plan polygon
  is_active   BOOLEAN      NOT NULL DEFAULT true,
  sort_order  INTEGER      NOT NULL DEFAULT 0,
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
  updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_galleries_museum ON galleries(museum_id);

-- ── Exhibits ──────────────────────────────────────────────────
CREATE TABLE exhibits (
  id                    UUID             PRIMARY KEY DEFAULT uuid_generate_v4(),
  gallery_id            UUID             NOT NULL REFERENCES galleries(id),
  museum_id             UUID             NOT NULL REFERENCES museums(id),
  name                  VARCHAR(255)     NOT NULL,
  era                   VARCHAR(100),
  category              exhibit_category NOT NULL DEFAULT 'artifact',
  recognition_model_key VARCHAR(255),    -- Rekognition label name
  geolocation           JSONB,           -- {x, y, floor}
  is_published          BOOLEAN          NOT NULL DEFAULT false,
  is_featured           BOOLEAN          NOT NULL DEFAULT false,
  sort_order            INTEGER          NOT NULL DEFAULT 0,
  quiz_data             JSONB,
  tags                  TEXT[],
  view_count            INTEGER          NOT NULL DEFAULT 0,
  avg_rating            NUMERIC(3, 2),
  published_at          TIMESTAMPTZ,
  created_at            TIMESTAMPTZ      NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_exhibits_museum    ON exhibits(museum_id);
CREATE INDEX idx_exhibits_gallery   ON exhibits(gallery_id, is_published);
CREATE INDEX idx_exhibits_tags      ON exhibits USING GIN(tags);
CREATE INDEX idx_exhibits_name_trgm ON exhibits USING GIN(name gin_trgm_ops);

-- ── AR Assets ─────────────────────────────────────────────────
CREATE TABLE ar_assets (
  id          UUID          PRIMARY KEY DEFAULT uuid_generate_v4(),
  exhibit_id  UUID          NOT NULL REFERENCES exhibits(id) ON DELETE CASCADE,
  asset_type  ar_asset_type NOT NULL,
  s3_key      VARCHAR(512)  NOT NULL,
  cdn_url     VARCHAR(512),
  file_size   BIGINT,
  format      VARCHAR(20),  -- gltf, glb, usdz, mp3, mp4
  duration_sec INTEGER,     -- for audio/video
  metadata    JSONB,        -- animation names, LOD info
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_ar_assets_exhibit ON ar_assets(exhibit_id, asset_type);

-- ── Exhibit Content (multilingual) ────────────────────────────
CREATE TABLE exhibit_content (
  id               UUID        PRIMARY KEY DEFAULT uuid_generate_v4(),
  exhibit_id       UUID        NOT NULL REFERENCES exhibits(id) ON DELETE CASCADE,
  language_code    VARCHAR(5)  NOT NULL,
  title            VARCHAR(255) NOT NULL,
  description      TEXT        NOT NULL,
  audio_url        VARCHAR(512),
  transcript       TEXT,
  sign_language_url VARCHAR(512),
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(exhibit_id, language_code)
);

CREATE INDEX idx_exhibit_content_exhibit_lang ON exhibit_content(exhibit_id, language_code);

-- ── Users ─────────────────────────────────────────────────────
CREATE TABLE users (
  id                  UUID      PRIMARY KEY DEFAULT uuid_generate_v4(),
  cognito_sub         VARCHAR(128) NOT NULL UNIQUE,
  email               VARCHAR(255) NOT NULL UNIQUE,
  preferred_language  VARCHAR(5)  NOT NULL DEFAULT 'en',
  role                user_role   NOT NULL DEFAULT 'visitor',
  museum_id           UUID        REFERENCES museums(id),  -- NULL = visitor
  accessibility_prefs JSONB       NOT NULL DEFAULT '{}',
  created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_users_cognito_sub ON users(cognito_sub);
CREATE INDEX idx_users_museum      ON users(museum_id) WHERE museum_id IS NOT NULL;

-- ── Visits ────────────────────────────────────────────────────
CREATE TABLE visits (
  id          UUID      PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id     UUID      REFERENCES users(id),
  museum_id   UUID      NOT NULL REFERENCES museums(id),
  started_at  TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  ended_at    TIMESTAMPTZ,
  device_os   VARCHAR(20),
  app_version VARCHAR(20),
  ticket_ref  VARCHAR(100)
);

CREATE INDEX idx_visits_user    ON visits(user_id);
CREATE INDEX idx_visits_museum  ON visits(museum_id, started_at);

-- ── Interactions (append-only analytics, never UPDATE) ────────
CREATE TABLE interactions (
  id               UUID             PRIMARY KEY DEFAULT uuid_generate_v4(),
  visit_id         UUID             REFERENCES visits(id),
  museum_id        UUID             NOT NULL REFERENCES museums(id),
  exhibit_id       UUID             REFERENCES exhibits(id),
  session_id       VARCHAR(128),    -- anonymous session tracking
  interaction_type interaction_type NOT NULL,
  duration_sec     INTEGER,
  metadata         JSONB,
  device_os        VARCHAR(20),
  app_version      VARCHAR(20),
  geolocation      JSONB,           -- {x, y, floor}
  created_at       TIMESTAMPTZ NOT NULL DEFAULT NOW()
) PARTITION BY RANGE (created_at);  -- monthly partitions for scale

-- Create initial partitions (automate via pg_partman in production)
CREATE TABLE interactions_2025_01 PARTITION OF interactions
  FOR VALUES FROM ('2025-01-01') TO ('2025-02-01');
CREATE TABLE interactions_2025_q2 PARTITION OF interactions
  FOR VALUES FROM ('2025-04-01') TO ('2025-07-01');
CREATE TABLE interactions_current PARTITION OF interactions
  FOR VALUES FROM ('2025-07-01') TO ('2026-01-01');
CREATE TABLE interactions_future PARTITION OF interactions
  FOR VALUES FROM ('2026-01-01') TO ('2030-01-01');

CREATE INDEX idx_interactions_museum_ts  ON interactions(museum_id, created_at);
CREATE INDEX idx_interactions_exhibit    ON interactions(exhibit_id);
CREATE INDEX idx_interactions_visit      ON interactions(visit_id);
CREATE INDEX idx_interactions_type       ON interactions(interaction_type, museum_id);

-- ── Bookmarks ─────────────────────────────────────────────────
CREATE TABLE bookmarks (
  id         UUID      PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id    UUID      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  exhibit_id UUID      NOT NULL REFERENCES exhibits(id) ON DELETE CASCADE,
  notes      TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(user_id, exhibit_id)
);

CREATE INDEX idx_bookmarks_user ON bookmarks(user_id);

-- ── Feedback ──────────────────────────────────────────────────
CREATE TABLE feedback (
  id              UUID     PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id         UUID     REFERENCES users(id),
  exhibit_id      UUID     REFERENCES exhibits(id),
  museum_id       UUID     NOT NULL REFERENCES museums(id),
  rating          SMALLINT CHECK (rating BETWEEN 1 AND 5),
  comment         TEXT,
  sentiment_score NUMERIC(4, 3),  -- -1.0 to 1.0 from Comprehend
  created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_feedback_exhibit ON feedback(exhibit_id);
CREATE INDEX idx_feedback_museum  ON feedback(museum_id, created_at);

-- ── Tours ─────────────────────────────────────────────────────
CREATE TABLE tours (
  id                    UUID      PRIMARY KEY DEFAULT uuid_generate_v4(),
  museum_id             UUID      NOT NULL REFERENCES museums(id),
  name                  VARCHAR(255) NOT NULL,
  is_self_guided        BOOLEAN   NOT NULL DEFAULT true,
  exhibit_sequence      JSONB     NOT NULL DEFAULT '[]',  -- ordered exhibit IDs + notes
  estimated_duration_min INTEGER,
  target_audience       VARCHAR(50), -- 'family', 'student', 'general', 'researcher'
  is_published          BOOLEAN   NOT NULL DEFAULT false,
  created_at            TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at            TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_tours_museum ON tours(museum_id, is_published);

-- ── updated_at trigger ────────────────────────────────────────
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at = NOW(); RETURN NEW; END;
$$;

DO $$ DECLARE t TEXT;
BEGIN
  FOR t IN SELECT unnest(ARRAY['museums','galleries','exhibits','exhibit_content','users','tours'])
  LOOP
    EXECUTE format(
      'CREATE TRIGGER trg_%I_updated_at BEFORE UPDATE ON %I
       FOR EACH ROW EXECUTE FUNCTION update_updated_at()', t, t
    );
  END LOOP;
END $$;

-- ── Row Level Security ────────────────────────────────────────
-- Enable RLS on all multi-tenant tables
DO $$ DECLARE t TEXT;
BEGIN
  FOR t IN SELECT unnest(ARRAY[
    'galleries','exhibits','ar_assets','exhibit_content',
    'visits','interactions','feedback','tours'
  ])
  LOOP
    EXECUTE format('ALTER TABLE %I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE %I FORCE ROW LEVEL SECURITY', t);
    -- Allow service role (API) full access; end-user connections get RLS filtered
    EXECUTE format(
      'CREATE POLICY %I_service_policy ON %I TO ar_museum_service USING (true)',
      t, t
    );
  END LOOP;
END $$;

-- ── Database roles ────────────────────────────────────────────
CREATE ROLE ar_museum_service LOGIN;  -- API connection role
CREATE ROLE ar_museum_readonly LOGIN; -- Analytics/QuickSight role

GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES    IN SCHEMA public TO ar_museum_service;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO ar_museum_service;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO ar_museum_readonly;

-- ── Sample seed data ──────────────────────────────────────────
INSERT INTO museums (id, name, slug, timezone, subscription_tier) VALUES
  ('00000000-0000-0000-0000-000000000001', 'National History Museum', 'nhm', 'America/New_York', 'growth'),
  ('00000000-0000-0000-0000-000000000002', 'City Art Gallery',        'cag', 'Europe/London',    'starter');

INSERT INTO galleries (id, museum_id, name, floor) VALUES
  ('10000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-000000000001', 'Ancient Civilizations', 1),
  ('10000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-000000000001', 'Natural World',         2);
