# ============================================================
# AR Museum — Database Module
# Aurora PostgreSQL Serverless v2, ElastiCache Redis
# ============================================================

# ── KMS Key for encryption at rest ───────────────────────────
resource "aws_kms_key" "database" {
  description             = "${var.project}-${var.env} database encryption"
  deletion_window_in_days = 7
  enable_key_rotation     = true
  tags                    = var.common_tags
}

resource "aws_kms_alias" "database" {
  name          = "alias/${var.project}-${var.env}-database"
  target_key_id = aws_kms_key.database.key_id
}

# ── Aurora Subnet Group ───────────────────────────────────────
resource "aws_db_subnet_group" "main" {
  name        = "${var.project}-${var.env}-db-subnet-group"
  description = "Subnet group for Aurora cluster"
  subnet_ids  = var.database_subnet_ids

  tags = var.common_tags
}

# ── Aurora Cluster Parameter Group ───────────────────────────
resource "aws_rds_cluster_parameter_group" "main" {
  name        = "${var.project}-${var.env}-aurora-pg"
  family      = "aurora-postgresql15"
  description = "Custom parameters for AR Museum Aurora cluster"

  parameter {
    name  = "shared_preload_libraries"
    value = "pg_stat_statements,auto_explain"
  }

  parameter {
    name  = "log_min_duration_statement"
    value = "1000" # log queries > 1s
  }

  parameter {
    name  = "log_connections"
    value = "1"
  }

  parameter {
    name  = "timezone"
    value = "UTC"
  }

  parameter {
    name  = "max_connections"
    value = "500"
  }

  parameter {
    name  = "row_security"
    value = "on" # Enable Row Level Security
  }

  tags = var.common_tags
}

# ── Aurora Cluster (Serverless v2) ────────────────────────────
resource "aws_rds_cluster" "main" {
  cluster_identifier      = "${var.project}-${var.env}"
  engine                  = "aurora-postgresql"
  engine_version          = "15.4"
  database_name           = var.database_name
  master_username         = var.database_username
  manage_master_user_password = true # Secrets Manager rotation

  db_subnet_group_name    = aws_db_subnet_group.main.name
  vpc_security_group_ids  = [var.database_security_group_id]
  db_cluster_parameter_group_name = aws_rds_cluster_parameter_group.main.name

  storage_encrypted = true
  kms_key_id        = aws_kms_key.database.arn

  backup_retention_period   = var.env == "production" ? 35 : 7
  preferred_backup_window   = "02:00-03:00"
  preferred_maintenance_window = "sun:04:00-sun:05:00"
  skip_final_snapshot       = var.env != "production"
  final_snapshot_identifier = "${var.project}-${var.env}-final-${formatdate("YYYY-MM-DD", timestamp())}"
  copy_tags_to_snapshot     = true

  deletion_protection = var.env == "production"

  # Enable Data API for Lambda/Serverless access
  enable_http_endpoint = true

  enabled_cloudwatch_logs_exports = ["postgresql"]

  serverlessv2_scaling_configuration {
    min_capacity = var.aurora_min_capacity
    max_capacity = var.aurora_max_capacity
  }

  tags = var.common_tags
}

# ── Aurora Instances ──────────────────────────────────────────
resource "aws_rds_cluster_instance" "writer" {
  identifier         = "${var.project}-${var.env}-writer"
  cluster_identifier = aws_rds_cluster.main.id
  instance_class     = "db.serverless"
  engine             = aws_rds_cluster.main.engine
  engine_version     = aws_rds_cluster.main.engine_version

  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  monitoring_interval                   = 60
  monitoring_role_arn                   = aws_iam_role.rds_enhanced_monitoring.arn

  auto_minor_version_upgrade = true
  tags                       = merge(var.common_tags, { Role = "writer" })
}

resource "aws_rds_cluster_instance" "reader" {
  count              = var.env == "production" ? 2 : 1
  identifier         = "${var.project}-${var.env}-reader-${count.index + 1}"
  cluster_identifier = aws_rds_cluster.main.id
  instance_class     = "db.serverless"
  engine             = aws_rds_cluster.main.engine
  engine_version     = aws_rds_cluster.main.engine_version

  performance_insights_enabled          = true
  performance_insights_retention_period = 7
  monitoring_interval                   = 60
  monitoring_role_arn                   = aws_iam_role.rds_enhanced_monitoring.arn

  tags = merge(var.common_tags, { Role = "reader" })
}

# ── RDS Enhanced Monitoring IAM ───────────────────────────────
resource "aws_iam_role" "rds_enhanced_monitoring" {
  name = "${var.project}-${var.env}-rds-monitoring"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "monitoring.rds.amazonaws.com" }
    }]
  })

  tags = var.common_tags
}

resource "aws_iam_role_policy_attachment" "rds_monitoring" {
  role       = aws_iam_role.rds_enhanced_monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonRDSEnhancedMonitoringRole"
}

# ── CloudWatch Alarms for RDS ─────────────────────────────────
resource "aws_cloudwatch_metric_alarm" "aurora_cpu" {
  alarm_name          = "${var.project}-${var.env}-aurora-cpu"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  alarm_actions       = var.alarm_sns_topic_arns

  dimensions = { DBClusterIdentifier = aws_rds_cluster.main.cluster_identifier }
  tags       = var.common_tags
}

# ── ElastiCache Redis ─────────────────────────────────────────
resource "aws_elasticache_subnet_group" "main" {
  name        = "${var.project}-${var.env}-cache-subnet-group"
  subnet_ids  = var.private_subnet_ids
  description = "ElastiCache subnet group for AR Museum"
  tags        = var.common_tags
}

resource "aws_elasticache_parameter_group" "main" {
  name   = "${var.project}-${var.env}-redis-params"
  family = "redis7"

  parameter {
    name  = "maxmemory-policy"
    value = "allkeys-lru"
  }

  parameter {
    name  = "activerehashing"
    value = "yes"
  }

  parameter {
    name  = "tcp-keepalive"
    value = "300"
  }

  tags = var.common_tags
}

resource "aws_elasticache_replication_group" "main" {
  replication_group_id = "${var.project}-${var.env}"
  description          = "Redis cluster for AR Museum session/metadata cache"

  node_type            = var.redis_node_type
  num_cache_clusters   = var.env == "production" ? 3 : 2
  parameter_group_name = aws_elasticache_parameter_group.main.name
  subnet_group_name    = aws_elasticache_subnet_group.main.name
  security_group_ids   = [var.elasticache_security_group_id]

  engine_version       = "7.0"
  port                 = 6379

  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  auth_token                 = var.redis_auth_token
  kms_key_id                 = aws_kms_key.database.arn

  automatic_failover_enabled = true
  multi_az_enabled           = var.env == "production"

  snapshot_retention_limit  = 3
  snapshot_window           = "03:00-04:00"
  maintenance_window        = "sun:05:00-sun:06:00"

  log_delivery_configuration {
    destination      = aws_cloudwatch_log_group.redis.name
    destination_type = "cloudwatch-logs"
    log_format       = "text"
    log_type         = "slow-log"
  }

  tags = var.common_tags
}

resource "aws_cloudwatch_log_group" "redis" {
  name              = "/elasticache/${var.project}-${var.env}/redis"
  retention_in_days = 14
  tags              = var.common_tags
}

# ── Outputs ────────────────────────────────────────────────────
output "aurora_cluster_endpoint" {
  value       = aws_rds_cluster.main.endpoint
  description = "Aurora writer endpoint"
  sensitive   = true
}

output "aurora_reader_endpoint" {
  value       = aws_rds_cluster.main.reader_endpoint
  description = "Aurora reader endpoint for read replicas"
  sensitive   = true
}

output "redis_primary_endpoint" {
  value       = aws_elasticache_replication_group.main.primary_endpoint_address
  description = "Redis primary endpoint address"
  sensitive   = true
}

output "redis_reader_endpoint" {
  value       = aws_elasticache_replication_group.main.reader_endpoint_address
  description = "Redis reader endpoint for read operations"
  sensitive   = true
}
