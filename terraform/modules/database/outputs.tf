output "aurora_cluster_endpoint" { value = aws_rds_cluster.main.endpoint       sensitive = true }
output "aurora_reader_endpoint"  { value = aws_rds_cluster.main.reader_endpoint sensitive = true }
output "redis_primary_endpoint"  { value = aws_elasticache_replication_group.main.primary_endpoint_address sensitive = true }
output "redis_reader_endpoint"   { value = aws_elasticache_replication_group.main.reader_endpoint_address  sensitive = true }
output "kms_key_arn"             { value = aws_kms_key.database.arn }
