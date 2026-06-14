variable "project"                       { type = string }
variable "env"                           { type = string }
variable "aws_region"                    { type = string }
variable "vpc_id"                        { type = string }
variable "private_subnet_ids"            { type = list(string) }
variable "database_subnet_ids"           { type = list(string) }
variable "database_security_group_id"    { type = string }
variable "elasticache_security_group_id" { type = string }
variable "database_name"                 { type = string  default = "ar_museum" }
variable "database_username"             { type = string  default = "ar_museum_admin" }
variable "aurora_min_capacity"           { type = number  default = 0.5 }
variable "aurora_max_capacity"           { type = number  default = 8.0 }
variable "redis_node_type"               { type = string  default = "cache.t3.micro" }
variable "redis_auth_token"              { type = string  sensitive = true }
variable "alarm_sns_topic_arns"          { type = list(string) default = [] }
variable "common_tags"                   { type = map(string)  default = {} }
