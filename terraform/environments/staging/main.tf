terraform {
  required_version = ">= 1.6"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
  }
  backend "s3" {
    bucket         = "ar-museum-terraform-state"
    key            = "staging/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "ar-museum-terraform-locks"
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = { Project = var.project, Environment = "staging", ManagedBy = "terraform" }
  }
}

locals {
  env         = "staging"
  common_tags = { Project = var.project, Environment = local.env }
}

resource "aws_sns_topic" "alarms" {
  name = "${var.project}-${local.env}-alarms"
  tags = local.common_tags
}

module "networking" {
  source             = "../../modules/networking"
  project            = var.project
  env                = local.env
  aws_region         = var.aws_region
  vpc_cidr           = "10.1.0.0/16"
  availability_zones = ["${var.aws_region}a", "${var.aws_region}b"]
  common_tags        = local.common_tags
}

module "cdn" {
  source              = "../../modules/cdn"
  project             = var.project
  env                 = local.env
  aws_region          = var.aws_region
  account_id          = var.account_id
  domain_names        = ["api-staging.${var.base_domain}"]
  cms_domain          = "cms-staging.${var.base_domain}"
  alb_dns_name        = module.ecs.alb_dns_name
  acm_certificate_arn = var.acm_certificate_arn
  kms_key_arn         = module.database.kms_key_arn
  common_tags         = local.common_tags
}

module "database" {
  source                        = "../../modules/database"
  project                       = var.project
  env                           = local.env
  aws_region                    = var.aws_region
  vpc_id                        = module.networking.vpc_id
  private_subnet_ids            = module.networking.private_subnet_ids
  database_subnet_ids           = module.networking.database_subnet_ids
  database_security_group_id    = module.networking.database_security_group_id
  elasticache_security_group_id = module.networking.elasticache_security_group_id
  aurora_min_capacity           = 0.5
  aurora_max_capacity           = 4.0
  redis_node_type               = "cache.t3.micro"
  redis_auth_token              = var.redis_auth_token
  alarm_sns_topic_arns          = [aws_sns_topic.alarms.arn]
  common_tags                   = local.common_tags
}

module "ecs" {
  source                    = "../../modules/ecs"
  project                   = var.project
  env                       = local.env
  aws_region                = var.aws_region
  account_id                = var.account_id
  vpc_id                    = module.networking.vpc_id
  public_subnet_ids         = module.networking.public_subnet_ids
  private_subnet_ids        = module.networking.private_subnet_ids
  alb_security_group_id     = module.networking.alb_security_group_id
  ecs_security_group_id     = module.networking.ecs_security_group_id
  image_tag                 = var.image_tag
  task_cpu                  = 512
  task_memory               = 1024
  desired_count             = 1
  min_capacity              = 1
  max_capacity              = 6
  acm_certificate_arn       = var.acm_certificate_arn
  logs_bucket_name          = module.cdn.logs_bucket_name
  assets_bucket_name        = module.cdn.assets_bucket_name
  cdn_url                   = "https://api-staging.${var.base_domain}"
  redis_host                = module.database.redis_primary_endpoint
  cognito_user_pool_id      = module.cdn.cognito_user_pool_id
  cognito_client_id         = module.cdn.cognito_mobile_client_id
  rekognition_collection_id = module.cdn.rekognition_collection_id
  kinesis_stream_name       = module.cdn.kinesis_stream_name
  alarm_sns_topic_arns      = [aws_sns_topic.alarms.arn]
  common_tags               = local.common_tags
}
