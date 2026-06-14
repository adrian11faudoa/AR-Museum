# ============================================================
# AR Museum — Production Environment
# Root module wiring all sub-modules together
# ============================================================

terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
  }

  backend "s3" {
    bucket         = "ar-museum-terraform-state"
    key            = "production/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "ar-museum-terraform-locks"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project
      Environment = "production"
      ManagedBy   = "terraform"
      Owner       = "platform-team"
    }
  }
}

# CloudFront requires ACM cert in us-east-1
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

locals {
  env         = "production"
  common_tags = { Project = var.project, Environment = local.env }
}

# ── SNS alarm topic ───────────────────────────────────────────
resource "aws_sns_topic" "alarms" {
  name = "${var.project}-${local.env}-alarms"
  tags = local.common_tags
}

resource "aws_sns_topic_subscription" "alarms_email" {
  topic_arn = aws_sns_topic.alarms.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

# ── Networking ────────────────────────────────────────────────
module "networking" {
  source = "../../modules/networking"

  project            = var.project
  env                = local.env
  aws_region         = var.aws_region
  vpc_cidr           = "10.0.0.0/16"
  availability_zones = ["${var.aws_region}a", "${var.aws_region}b", "${var.aws_region}c"]
  app_port           = 3000
  common_tags        = local.common_tags
}

# ── CDN, S3, WAF, Cognito, AI ─────────────────────────────────
module "cdn" {
  source = "../../modules/cdn"

  project            = var.project
  env                = local.env
  aws_region         = var.aws_region
  account_id         = var.account_id
  domain_names       = [var.api_domain, var.assets_domain]
  cms_domain         = var.cms_domain
  alb_dns_name       = module.ecs.alb_dns_name
  acm_certificate_arn = var.acm_certificate_arn
  kms_key_arn        = module.database.kms_key_arn
  common_tags        = local.common_tags
}

# ── Database ──────────────────────────────────────────────────
module "database" {
  source = "../../modules/database"

  project                       = var.project
  env                           = local.env
  aws_region                    = var.aws_region
  vpc_id                        = module.networking.vpc_id
  private_subnet_ids            = module.networking.private_subnet_ids
  database_subnet_ids           = module.networking.database_subnet_ids
  database_security_group_id    = module.networking.database_security_group_id
  elasticache_security_group_id = module.networking.elasticache_security_group_id
  database_name                 = "ar_museum"
  database_username             = "ar_museum_admin"
  aurora_min_capacity           = 1.0
  aurora_max_capacity           = 16.0
  redis_node_type               = "cache.r6g.large"
  redis_auth_token              = var.redis_auth_token
  alarm_sns_topic_arns          = [aws_sns_topic.alarms.arn]
  common_tags                   = local.common_tags
}

# ── ECS ───────────────────────────────────────────────────────
module "ecs" {
  source = "../../modules/ecs"

  project                  = var.project
  env                      = local.env
  aws_region               = var.aws_region
  account_id               = var.account_id
  vpc_id                   = module.networking.vpc_id
  public_subnet_ids        = module.networking.public_subnet_ids
  private_subnet_ids       = module.networking.private_subnet_ids
  alb_security_group_id    = module.networking.alb_security_group_id
  ecs_security_group_id    = module.networking.ecs_security_group_id
  app_port                 = 3000
  image_tag                = var.image_tag
  task_cpu                 = 1024
  task_memory              = 2048
  desired_count            = 3
  min_capacity             = 3
  max_capacity             = 20
  acm_certificate_arn      = var.acm_certificate_arn
  logs_bucket_name         = module.cdn.logs_bucket_name
  assets_bucket_name       = module.cdn.assets_bucket_name
  cdn_url                  = "https://${var.assets_domain}"
  redis_host               = module.database.redis_primary_endpoint
  cognito_user_pool_id     = module.cdn.cognito_user_pool_id
  cognito_client_id        = module.cdn.cognito_mobile_client_id
  rekognition_collection_id = module.cdn.rekognition_collection_id
  kinesis_stream_name      = module.cdn.kinesis_stream_name
  alarm_sns_topic_arns     = [aws_sns_topic.alarms.arn]
  common_tags              = local.common_tags
}

# ── SSM Parameters ────────────────────────────────────────────
resource "aws_ssm_parameter" "database_url" {
  name  = "/${var.project}/${local.env}/database-url"
  type  = "SecureString"
  value = "postgresql://${module.database.aurora_cluster_endpoint}:5432/ar_museum"
  tags  = local.common_tags
}

resource "aws_ssm_parameter" "jwt_secret" {
  name  = "/${var.project}/${local.env}/jwt-secret"
  type  = "SecureString"
  value = var.jwt_secret
  tags  = local.common_tags
}

# ── Route 53 DNS ──────────────────────────────────────────────
data "aws_route53_zone" "main" {
  name = var.hosted_zone_name
}

resource "aws_route53_record" "api" {
  zone_id = data.aws_route53_zone.main.zone_id
  name    = var.api_domain
  type    = "A"

  alias {
    name                   = module.cdn.cloudfront_domain_name
    zone_id                = "Z2FDTNDATAQYW2" # CloudFront hosted zone
    evaluate_target_health = false
  }
}

# ── Outputs ───────────────────────────────────────────────────
output "api_url"                   { value = "https://${var.api_domain}" }
output "cdn_url"                   { value = "https://${var.assets_domain}" }
output "cognito_user_pool_id"      { value = module.cdn.cognito_user_pool_id }
output "cognito_mobile_client_id"  { value = module.cdn.cognito_mobile_client_id }
output "cloudfront_distribution_id"{ value = module.cdn.cloudfront_distribution_id }
output "ecs_cluster_name"          { value = module.ecs.cluster_name }
output "ecr_repository_url"        { value = module.ecs.ecr_repository_url }
