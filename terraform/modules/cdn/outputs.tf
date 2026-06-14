# ============================================================
# AR Museum — CDN Module Outputs
# Values consumed by the environment root module
# ============================================================

output "cloudfront_domain_name" {
  description = "CloudFront distribution domain name (e.g. dXXXXXXXX.cloudfront.net)"
  value       = aws_cloudfront_distribution.main.domain_name
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID — used for cache invalidation in CI/CD"
  value       = aws_cloudfront_distribution.main.id
}

output "assets_bucket_name" {
  description = "S3 bucket name for AR assets (3D models, audio, video, images)"
  value       = aws_s3_bucket.assets.bucket
}

output "logs_bucket_name" {
  description = "S3 bucket name for ALB and CloudFront access logs"
  value       = aws_s3_bucket.logs.bucket
}

output "cognito_user_pool_id" {
  description = "Cognito User Pool ID — passed to ECS task environment"
  value       = aws_cognito_user_pool.main.id
}

output "cognito_mobile_client_id" {
  description = "Cognito App Client ID for the Flutter mobile app"
  value       = aws_cognito_user_pool_client.mobile.id
}

output "cognito_cms_client_id" {
  description = "Cognito App Client ID for the web CMS (has client secret)"
  value       = aws_cognito_user_pool_client.cms.id
  sensitive   = true
}

output "cognito_user_pool_domain" {
  description = "Cognito hosted UI domain prefix"
  value       = aws_cognito_user_pool_domain.main.domain
}

output "kinesis_stream_name" {
  description = "Kinesis Data Stream name for visitor event ingestion"
  value       = aws_kinesis_stream.visitor_events.name
}

output "kinesis_stream_arn" {
  description = "Kinesis Data Stream ARN"
  value       = aws_kinesis_stream.visitor_events.arn
}

output "sqs_interactions_url" {
  description = "SQS queue URL for async interaction event processing"
  value       = aws_sqs_queue.interactions.url
}

output "sqs_interactions_dlq_url" {
  description = "SQS dead-letter queue URL for failed interaction events"
  value       = aws_sqs_queue.interactions_dlq.url
}

output "rekognition_collection_id" {
  description = "AWS Rekognition collection ID for exhibit image recognition"
  value       = aws_rekognition_collection.exhibits.id
}

output "waf_web_acl_id" {
  description = "WAFv2 Web ACL ID attached to the CloudFront distribution"
  value       = aws_wafv2_web_acl.main.id
}
