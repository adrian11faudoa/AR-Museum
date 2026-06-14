variable "project"                { type = string }
variable "env"                    { type = string }
variable "aws_region"             { type = string }
variable "account_id"             { type = string }
variable "vpc_id"                 { type = string }
variable "public_subnet_ids"      { type = list(string) }
variable "private_subnet_ids"     { type = list(string) }
variable "alb_security_group_id"  { type = string }
variable "ecs_security_group_id"  { type = string }
variable "app_port"               { type = number  default = 3000 }
variable "image_tag"              { type = string  default = "latest" }
variable "task_cpu"               { type = number  default = 512 }
variable "task_memory"            { type = number  default = 1024 }
variable "desired_count"          { type = number  default = 2 }
variable "min_capacity"           { type = number  default = 2 }
variable "max_capacity"           { type = number  default = 20 }
variable "acm_certificate_arn"    { type = string }
variable "logs_bucket_name"       { type = string }
variable "assets_bucket_name"     { type = string }
variable "cdn_url"                { type = string }
variable "redis_host"             { type = string }
variable "cognito_user_pool_id"   { type = string }
variable "cognito_client_id"      { type = string }
variable "rekognition_collection_id" { type = string }
variable "kinesis_stream_name"    { type = string }
variable "alarm_sns_topic_arns"   { type = list(string) default = [] }
variable "common_tags"            { type = map(string)  default = {} }
