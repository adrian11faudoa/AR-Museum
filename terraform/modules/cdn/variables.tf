variable "project"                { type = string }
variable "env"                    { type = string }
variable "aws_region"             { type = string }
variable "account_id"             { type = string }
variable "domain_names"           { type = list(string) }
variable "cms_domain"             { type = string }
variable "alb_dns_name"           { type = string }
variable "acm_certificate_arn"    { type = string }
variable "kms_key_arn"            { type = string }
variable "common_tags"            { type = map(string) default = {} }
