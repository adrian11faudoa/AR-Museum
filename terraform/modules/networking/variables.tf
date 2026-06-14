variable "project"            { type = string }
variable "env"                { type = string }
variable "aws_region"         { type = string }
variable "vpc_cidr"           { type = string  default = "10.0.0.0/16" }
variable "availability_zones" { type = list(string) }
variable "app_port"           { type = number  default = 3000 }
variable "common_tags"        { type = map(string) default = {} }
