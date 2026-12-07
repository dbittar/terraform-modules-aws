output "id" {
  description = "Nome (ID) do bucket."
  value       = aws_s3_bucket.this.id
}

output "arn" {
  description = "ARN do bucket."
  value       = aws_s3_bucket.this.arn
}

output "region" {
  description = "Região do bucket."
  value       = aws_s3_bucket.this.region
}

output "bucket_domain_name" {
  description = "Domínio global do bucket (bucket.s3.amazonaws.com)."
  value       = aws_s3_bucket.this.bucket_domain_name
}

output "bucket_regional_domain_name" {
  description = "Domínio regional do bucket."
  value       = aws_s3_bucket.this.bucket_regional_domain_name
}

output "hosted_zone_id" {
  description = "Hosted zone ID do Route 53 da região do bucket."
  value       = aws_s3_bucket.this.hosted_zone_id
}

output "website_endpoint" {
  description = "Endpoint do site estático (vazio se não configurado)."
  value       = try(aws_s3_bucket_website_configuration.this[0].website_endpoint, null)
}
