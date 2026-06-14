# ============================================================
# AR Museum — CDN, S3 Assets, WAF, Cognito, AI Services
# ============================================================

# ─────────────────────────────────────────────────────────────
# S3 — Asset Storage
# ─────────────────────────────────────────────────────────────
resource "aws_s3_bucket" "assets" {
  bucket        = "${var.project}-${var.env}-assets-${var.account_id}"
  force_destroy = var.env != "production"
  tags          = var.common_tags
}

resource "aws_s3_bucket_versioning" "assets" {
  bucket = aws_s3_bucket.assets.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = var.kms_key_arn
    }
    bucket_key_enabled = true
  }
}

resource "aws_s3_bucket_public_access_block" "assets" {
  bucket                  = aws_s3_bucket.assets.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Intelligent tiering for cost optimization on AR assets
resource "aws_s3_bucket_intelligent_tiering_configuration" "assets" {
  bucket = aws_s3_bucket.assets.id
  name   = "ar-assets-tiering"

  tiering {
    access_tier = "DEEP_ARCHIVE_ACCESS"
    days        = 180
  }

  tiering {
    access_tier = "ARCHIVE_ACCESS"
    days        = 90
  }
}

# S3 bucket for ALB access logs
resource "aws_s3_bucket" "logs" {
  bucket        = "${var.project}-${var.env}-logs-${var.account_id}"
  force_destroy = true
  tags          = var.common_tags
}

resource "aws_s3_bucket_lifecycle_configuration" "logs" {
  bucket = aws_s3_bucket.logs.id
  rule {
    id     = "expire-logs"
    status = "Enabled"
    filter {}
    expiration { days = 90 }
  }
}

# ─────────────────────────────────────────────────────────────
# CloudFront OAC + Distribution
# ─────────────────────────────────────────────────────────────
resource "aws_cloudfront_origin_access_control" "assets" {
  name                              = "${var.project}-${var.env}-oac"
  description                       = "OAC for AR Museum S3 assets"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

resource "aws_s3_bucket_policy" "assets_cloudfront" {
  bucket = aws_s3_bucket.assets.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "AllowCloudFrontServicePrincipal"
      Effect = "Allow"
      Principal = { Service = "cloudfront.amazonaws.com" }
      Action   = "s3:GetObject"
      Resource = "${aws_s3_bucket.assets.arn}/*"
      Condition = {
        StringEquals = {
          "AWS:SourceArn" = aws_cloudfront_distribution.main.arn
        }
      }
    }]
  })
}

resource "aws_cloudfront_cache_policy" "ar_assets" {
  name        = "${var.project}-${var.env}-ar-assets"
  comment     = "Cache policy for AR 3D models and audio"
  default_ttl = 86400    # 24 hours
  max_ttl     = 31536000 # 1 year (versioned files)
  min_ttl     = 3600     # 1 hour

  parameters_in_cache_key_and_forwarded_to_origin {
    cookies_config  { cookie_behavior = "none" }
    headers_config  { header_behavior = "none" }
    query_strings_config { query_string_behavior = "none" }
    enable_accept_encoding_gzip   = true
    enable_accept_encoding_brotli = true
  }
}

resource "aws_cloudfront_distribution" "main" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${var.project}-${var.env} AR Museum CDN"
  default_root_object = "index.html"
  aliases             = var.domain_names
  price_class         = "PriceClass_100" # US/EU/Asia

  # S3 origin for AR assets
  origin {
    domain_name              = aws_s3_bucket.assets.bucket_regional_domain_name
    origin_id                = "s3-assets"
    origin_access_control_id = aws_cloudfront_origin_access_control.assets.id
  }

  # API origin
  origin {
    domain_name = var.alb_dns_name
    origin_id   = "api-alb"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "https-only"
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  # AR Assets behavior (long TTL)
  ordered_cache_behavior {
    path_pattern             = "/ar-assets/*"
    allowed_methods          = ["GET", "HEAD", "OPTIONS"]
    cached_methods           = ["GET", "HEAD"]
    target_origin_id         = "s3-assets"
    cache_policy_id          = aws_cloudfront_cache_policy.ar_assets.id
    viewer_protocol_policy   = "redirect-to-https"
    compress                 = true
  }

  # API behavior (no caching)
  ordered_cache_behavior {
    path_pattern             = "/api/*"
    allowed_methods          = ["DELETE", "GET", "HEAD", "OPTIONS", "PATCH", "POST", "PUT"]
    cached_methods           = ["GET", "HEAD"]
    target_origin_id         = "api-alb"
    viewer_protocol_policy   = "redirect-to-https"
    cache_policy_id          = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad" # CachingDisabled
    origin_request_policy_id = "b689b0a8-53d0-40ab-baf2-68738e2966ac" # AllViewerExceptHostHeader
    compress                 = true
  }

  # Default: S3 assets with moderate TTL
  default_cache_behavior {
    allowed_methods          = ["GET", "HEAD", "OPTIONS"]
    cached_methods           = ["GET", "HEAD"]
    target_origin_id         = "s3-assets"
    cache_policy_id          = aws_cloudfront_cache_policy.ar_assets.id
    viewer_protocol_policy   = "redirect-to-https"
    compress                 = true
  }

  restrictions {
    geo_restriction { restriction_type = "none" }
  }

  viewer_certificate {
    acm_certificate_arn      = var.acm_certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  web_acl_id = aws_wafv2_web_acl.main.arn

  tags = var.common_tags
}

# ─────────────────────────────────────────────────────────────
# WAF v2
# ─────────────────────────────────────────────────────────────
resource "aws_wafv2_web_acl" "main" {
  name  = "${var.project}-${var.env}-waf"
  scope = "CLOUDFRONT"

  default_action { allow {} }

  # AWS Managed Rules — Common Rule Set
  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 1
    override_action { none {} }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "CommonRuleSetMetric"
      sampled_requests_enabled   = true
    }
  }

  # SQL Injection protection
  rule {
    name     = "AWSManagedRulesSQLiRuleSet"
    priority = 2
    override_action { none {} }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesSQLiRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "SQLiRuleSetMetric"
      sampled_requests_enabled   = true
    }
  }

  # Rate limiting per IP
  rule {
    name     = "RateLimitPerIP"
    priority = 3
    action   { block {} }

    statement {
      rate_based_statement {
        limit              = 2000
        aggregate_key_type = "IP"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimitMetric"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${var.project}-${var.env}-waf"
    sampled_requests_enabled   = true
  }

  tags = var.common_tags
}

# ─────────────────────────────────────────────────────────────
# Cognito — Authentication
# ─────────────────────────────────────────────────────────────
resource "aws_cognito_user_pool" "main" {
  name = "${var.project}-${var.env}"

  username_attributes      = ["email"]
  auto_verified_attributes = ["email"]

  password_policy {
    minimum_length    = 12
    require_lowercase = true
    require_numbers   = true
    require_symbols   = true
    require_uppercase = true
  }

  mfa_configuration = "OPTIONAL"

  software_token_mfa_configuration {
    enabled = true
  }

  account_recovery_setting {
    recovery_mechanism {
      name     = "verified_email"
      priority = 1
    }
  }

  email_configuration {
    email_sending_account = "COGNITO_DEFAULT"
  }

  # Custom attributes for museum visitors
  schema {
    name                     = "museum_id"
    attribute_data_type      = "String"
    developer_only_attribute = false
    mutable                  = true
    string_attribute_constraints { min_length = 0; max_length = 36 }
  }

  schema {
    name                     = "preferred_language"
    attribute_data_type      = "String"
    developer_only_attribute = false
    mutable                  = true
    string_attribute_constraints { min_length = 2; max_length = 5 }
  }

  schema {
    name                     = "accessibility_prefs"
    attribute_data_type      = "String"
    developer_only_attribute = false
    mutable                  = true
    string_attribute_constraints { min_length = 0; max_length = 2048 }
  }

  user_pool_add_ons {
    advanced_security_mode = "ENFORCED"
  }

  tags = var.common_tags
}

resource "aws_cognito_user_pool_client" "mobile" {
  name         = "${var.project}-${var.env}-mobile"
  user_pool_id = aws_cognito_user_pool.main.id

  generate_secret     = false
  explicit_auth_flows = [
    "ALLOW_USER_SRP_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH",
    "ALLOW_USER_PASSWORD_AUTH",
  ]

  access_token_validity  = 1    # 1 hour
  id_token_validity      = 1
  refresh_token_validity = 30   # 30 days

  token_validity_units {
    access_token  = "hours"
    id_token      = "hours"
    refresh_token = "days"
  }

  supported_identity_providers = ["COGNITO", "Google", "SignInWithApple"]
  allowed_oauth_flows          = ["code"]
  allowed_oauth_scopes         = ["openid", "email", "profile"]
  callback_urls                = ["ar-museum://auth/callback"]
  logout_urls                  = ["ar-museum://auth/logout"]
  allowed_oauth_flows_user_pool_client = true
}

resource "aws_cognito_user_pool_client" "cms" {
  name         = "${var.project}-${var.env}-cms"
  user_pool_id = aws_cognito_user_pool.main.id

  generate_secret = true
  explicit_auth_flows = [
    "ALLOW_USER_SRP_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH",
  ]

  supported_identity_providers         = ["COGNITO"]
  allowed_oauth_flows                  = ["code"]
  allowed_oauth_scopes                 = ["openid", "email", "profile"]
  callback_urls                        = ["https://${var.cms_domain}/auth/callback"]
  logout_urls                          = ["https://${var.cms_domain}/auth/logout"]
  allowed_oauth_flows_user_pool_client = true
}

resource "aws_cognito_user_pool_domain" "main" {
  domain       = "${var.project}-${var.env}"
  user_pool_id = aws_cognito_user_pool.main.id
}

# ─────────────────────────────────────────────────────────────
# AI Services — Rekognition Collection + Kinesis
# ─────────────────────────────────────────────────────────────
resource "aws_rekognition_collection" "exhibits" {
  collection_id = "${var.project}-${var.env}-exhibits"
  tags          = var.common_tags
}

resource "aws_kinesis_stream" "visitor_events" {
  name             = "${var.project}-${var.env}-visitor-events"
  shard_count      = var.env == "production" ? 4 : 1
  retention_period = 24 # hours

  stream_mode_details {
    stream_mode = "PROVISIONED"
  }

  encryption_type = "KMS"
  kms_key_id      = var.kms_key_arn

  tags = var.common_tags
}

resource "aws_sqs_queue" "interactions_dlq" {
  name                      = "${var.project}-${var.env}-interactions-dlq"
  message_retention_seconds = 1209600 # 14 days
  tags                      = var.common_tags
}

resource "aws_sqs_queue" "interactions" {
  name                       = "${var.project}-${var.env}-interactions"
  visibility_timeout_seconds = 60
  message_retention_seconds  = 86400 # 24 hours

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.interactions_dlq.arn
    maxReceiveCount     = 5
  })

  tags = var.common_tags
}

# ─────────────────────────────────────────────────────────────
# Outputs
# ─────────────────────────────────────────────────────────────
output "cloudfront_domain_name"    { value = aws_cloudfront_distribution.main.domain_name }
output "cloudfront_distribution_id"{ value = aws_cloudfront_distribution.main.id }
output "assets_bucket_name"        { value = aws_s3_bucket.assets.bucket }
output "cognito_user_pool_id"      { value = aws_cognito_user_pool.main.id }
output "cognito_mobile_client_id"  { value = aws_cognito_user_pool_client.mobile.id }
output "kinesis_stream_name"       { value = aws_kinesis_stream.visitor_events.name }
output "sqs_interactions_url"      { value = aws_sqs_queue.interactions.url }
output "rekognition_collection_id" { value = aws_rekognition_collection.exhibits.id }
