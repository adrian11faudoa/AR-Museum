# AR Museum — Production Mobile Application

> Augmented Reality museum experience platform for iOS and Android.
> Flutter + NestJS + AWS cloud-native infrastructure.

---

## Project Structure

```
ar-museum/
├── .github/
│   └── workflows/
│       └── ci-cd.yml               # GitHub Actions CI/CD pipeline
│
├── terraform/
│   ├── modules/
│   │   ├── networking/             # VPC, subnets, NAT, security groups
│   │   ├── ecs/                    # Fargate cluster, ALB, auto-scaling
│   │   ├── database/               # Aurora PostgreSQL, ElastiCache Redis
│   │   └── cdn/                    # CloudFront, S3, WAF, Cognito, Rekognition
│   └── environments/
│       ├── staging/                # Staging environment (develop branch)
│       └── production/             # Production environment (main branch)
│
├── flutter-app/
│   ├── lib/
│   │   ├── main.dart               # App entry point, Amplify init
│   │   ├── core/
│   │   │   ├── ar/
│   │   │   │   ├── recognition_service.dart   # On-device TFLite + Rekognition
│   │   │   │   └── ar_asset_manager.dart      # Offline asset cache
│   │   │   ├── router/app_router.dart         # GoRouter with auth guards
│   │   │   ├── theme/app_theme.dart           # Design system, colorblind modes
│   │   │   └── network/api_client.dart        # Dio HTTP client
│   │   ├── features/
│   │   │   ├── home/home_screen.dart          # Home tab with exhibit grid
│   │   │   ├── ar_view/ar_camera_screen.dart  # AR camera + recognition UI
│   │   │   ├── exhibits/                      # Detail, list, providers
│   │   │   ├── gamification/
│   │   │   │   ├── quiz_screen.dart           # Interactive exhibit quiz
│   │   │   │   └── treasure_hunt_screen.dart  # Children's AR hunt
│   │   │   ├── navigation/museum_map_screen.dart
│   │   │   ├── collection/my_collection_screen.dart
│   │   │   └── settings/settings_screen.dart  # Accessibility + language
│   │   └── shared/
│   │       ├── models/exhibit.dart            # Freezed data classes
│   │       ├── providers/accessibility_provider.dart
│   │       └── widgets/                       # Reusable UI components
│   └── pubspec.yaml
│
└── nestjs-backend/
    ├── src/
    │   ├── main.ts                 # Bootstrap, Swagger, X-Ray, CORS
    │   ├── app.module.ts           # Root module, TypeORM, Redis, throttler
    │   └── modules/
    │       ├── auth/               # Cognito JWT strategy, guards, decorators
    │       ├── exhibits/           # Exhibit CRUD + Rekognition recognition
    │       ├── ar-assets/          # S3 upload, CDN URL signing, asset registry
    │       ├── analytics/          # Kinesis streaming, heatmaps, dashboards
    │       ├── visits/             # Visit sessions, feedback, interactions
    │       ├── tours/              # Self-guided and curated tours
    │       ├── navigation/         # Indoor wayfinding graph
    │       └── health/             # ALB health check endpoint
    ├── migrations/
    │   └── 001_initial_schema.sql  # Full DB schema with RLS, partitioning
    └── package.json
```

---

## Quick Start

### Prerequisites
- Flutter 3.22+ (`flutter --version`)
- Node.js 20+ (`node --version`)
- Terraform 1.6+ (`terraform --version`)
- AWS CLI configured (`aws configure`)
- Docker Desktop running

---

### 1. Infrastructure (Terraform)

```bash
# Bootstrap Terraform state bucket (one-time)
aws s3 mb s3://ar-museum-terraform-state --region us-east-1
aws dynamodb create-table \
  --table-name ar-museum-terraform-locks \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST

# Deploy staging
cd terraform/environments/staging
terraform init
terraform plan -var-file="staging.tfvars"
terraform apply -var-file="staging.tfvars"

# Deploy production
cd terraform/environments/production
terraform init
terraform plan -var-file="production.tfvars"
terraform apply -var-file="production.tfvars"  # Requires approval
```

**Required `production.tfvars`:**
```hcl
account_id          = "123456789012"
api_domain          = "api.armuseum.app"
assets_domain       = "assets.armuseum.app"
cms_domain          = "cms.armuseum.app"
hosted_zone_name    = "armuseum.app"
acm_certificate_arn = "arn:aws:acm:us-east-1:..."
jwt_secret          = "..."   # min 32 chars
redis_auth_token    = "..."
alarm_email         = "ops@armuseum.app"
```

---

### 2. Database Migration

```bash
cd nestjs-backend

# Copy .env.example and fill in values
cp .env.example .env.local

# Run migration against Aurora
psql $DATABASE_URL < src/migrations/001_initial_schema.sql

# Or via TypeORM CLI
npm run migration:run
```

---

### 3. Backend (NestJS)

```bash
cd nestjs-backend
npm install
npm run start:dev       # Development with hot reload

# Run tests
npm run test            # Unit tests
npm run test:cov        # With coverage report
npm run test:e2e        # End-to-end

# Build Docker image
docker build -t ar-museum-api .
docker run -p 3000:3000 --env-file .env.local ar-museum-api

# API docs (development only)
open http://localhost:3000/api/docs
```

**Required `.env.local`:**
```env
NODE_ENV=development
PORT=3000
DATABASE_URL=postgresql://user:pass@localhost:5432/ar_museum
REDIS_HOST=localhost
REDIS_PORT=6379
JWT_SECRET=your-dev-secret-minimum-32-characters
AWS_REGION=us-east-1
COGNITO_USER_POOL_ID=us-east-1_XXXXXXX
COGNITO_CLIENT_ID=XXXXXXXXXXXXXXX
S3_BUCKET=ar-museum-dev-assets
CDN_URL=https://your-dev-distribution.cloudfront.net
CLOUDFRONT_DISTRIBUTION_ID=EXXXXXXXXXXXXX
REKOGNITION_PROJECT_ARN=arn:aws:rekognition:...
KINESIS_STREAM_NAME=ar-museum-dev-visitor-events
SQS_INTERACTIONS_URL=https://sqs.us-east-1.amazonaws.com/.../ar-museum-dev-interactions
```

---

### 4. Flutter App

```bash
cd flutter-app
flutter pub get

# Generate Freezed models, Riverpod providers, Retrofit clients
dart run build_runner build --delete-conflicting-outputs

# Run on simulator/device
flutter run

# Run on iOS simulator specifically
flutter run -d "iPhone 15 Pro"

# Run tests
flutter test
flutter test --coverage

# Build release
flutter build apk --release                  # Android APK
flutter build appbundle --release            # Android AAB (Play Store)
flutter build ipa --release --no-codesign   # iOS IPA
```

**Required `assets/config/app_config.json`:**
```json
{
  "apiBaseUrl":       "https://api.armuseum.app/api/v1",
  "cognitoUserPoolId": "us-east-1_XXXXXXX",
  "cognitoClientId":   "XXXXXXXXXXXXXXX",
  "cdnBaseUrl":       "https://assets.armuseum.app"
}
```

---

## CI/CD

The GitHub Actions pipeline in `.github/workflows/ci-cd.yml` runs on every push:

| Branch    | Actions                                                      |
|-----------|--------------------------------------------------------------|
| `*` (PR)  | Lint, unit tests, security scan (Trivy), Flutter analyze     |
| `develop` | All above + Docker build + deploy to **staging** (auto)      |
| `main`    | All above + Docker build + deploy to **production** (manual approval gate) + Flutter AAB/IPA build |

**Required GitHub Secrets:**
```
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
CLOUDFRONT_DISTRIBUTION_ID
API_BASE_URL
COGNITO_USER_POOL_ID
COGNITO_CLIENT_ID
```

---

## API Reference

All endpoints are versioned under `/api/v1/`.

| Method | Path                              | Auth          | Description                          |
|--------|-----------------------------------|---------------|--------------------------------------|
| POST   | `/auth/login`                     | Public        | Cognito sign-in, returns JWT         |
| GET    | `/exhibits`                       | Visitor+      | Paginated exhibit list               |
| GET    | `/exhibits/:id`                   | Visitor+      | Exhibit detail + AR assets           |
| POST   | `/exhibits/recognize`             | Visitor+      | Rekognition image recognition        |
| GET    | `/ar-assets/exhibit/:id`          | Visitor+      | Platform-optimised asset URLs        |
| POST   | `/ar-assets/presigned-upload`     | Curator+      | Get S3 pre-signed upload URL         |
| POST   | `/ar-assets/confirm-upload`       | Curator+      | Register confirmed upload            |
| POST   | `/visits`                         | Visitor+      | Start visit session                  |
| PATCH  | `/visits/:id/end`                 | Visitor+      | End visit session                    |
| POST   | `/visits/feedback`                | Visitor+      | Submit exhibit feedback              |
| POST   | `/analytics/interactions`         | Visitor+      | Log interaction event                |
| GET    | `/analytics/dashboard`            | Curator+      | Museum analytics dashboard           |
| GET    | `/analytics/heatmap/:floor`       | Curator+      | Visitor movement heatmap             |
| GET    | `/navigation/route`               | Visitor+      | Indoor AR navigation route           |
| GET    | `/tours`                          | Visitor+      | List museum tours                    |
| GET    | `/health`                         | Public        | ALB health check                     |

Full Swagger UI available at `/api/docs` in non-production environments.

---

## AWS Architecture

```
Mobile App (Flutter)
       │ HTTPS
       ▼
  CloudFront CDN ──── WAF + Shield
       │                    │
  API Gateway          S3 Assets
       │               (glTF/USDZ
       ▼                audio/video)
  ECS Fargate
  NestJS API ──────── ElastiCache Redis
       │
       ├── Aurora PostgreSQL (Multi-AZ)
       ├── AWS Rekognition (exhibit recognition)
       ├── Amazon Translate (auto-translation)
       ├── Kinesis → Lambda → QuickSight (analytics)
       ├── SageMaker (personalization)
       ├── SNS + Pinpoint (push notifications)
       └── X-Ray + CloudWatch (observability)
```

---

## Accessibility Compliance

- **WCAG 2.1 Level AA** target across all screens
- Text scaling: 0.8× – 1.6× via settings
- Colorblind modes: Deuteranopia, Protanopia, Tritanopia
- High-contrast dark theme
- Reduced motion mode (disables non-essential animations)
- Full VoiceOver (iOS) and TalkBack (Android) support
- Large touch target mode (min 52px height)
- Sign language video overlays (ASL + 10 regional variants)
- Audio descriptions for every exhibit

---

## Cost Summary

| Scale                          | Monthly AWS Cost |
|--------------------------------|-----------------|
| MVP (1 museum, 500 visitors/day)   | ~$215/mo        |
| Growth (5 museums, 2K visitors/day)| ~$1,200/mo      |
| Production (10+ museums, 5K/day)   | ~$3,025/mo      |

---

## Development Roadmap

| Phase | Timeline | Key Deliverables |
|-------|----------|-----------------|
| 1 — MVP         | Months 1–4  | AR camera, QR recognition, audio, basic CMS, AWS infra |
| 2 — Enhanced AR | Months 5–7  | Image recognition, 3D models, multilingual, gamification |
| 3 — Engagement  | Months 8–10 | Treasure hunt, BLE navigation, personalization, analytics |
| 4 — Scale       | Months 11–14| Multi-tenant, white-label, enterprise SSO, 20+ languages |

---

## License

Proprietary — All rights reserved. AR Museum Platform.
