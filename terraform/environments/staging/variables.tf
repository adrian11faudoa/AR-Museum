variable "project"            { default = "ar-museum" }
variable "aws_region"         { default = "us-east-1" }
variable "account_id"         {}
variable "image_tag"          { default = "latest" }
variable "base_domain"        {}
variable "acm_certificate_arn"{}
variable "jwt_secret"         { sensitive = true }
variable "redis_auth_token"   { sensitive = true }
