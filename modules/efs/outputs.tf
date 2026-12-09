output "id" {
  description = "ID do sistema de arquivos (fs-...)."
  value       = aws_efs_file_system.this.id
}

output "arn" {
  description = "ARN do sistema de arquivos."
  value       = aws_efs_file_system.this.arn
}

output "dns_name" {
  description = "DNS para montar o sistema de arquivos (fs-xxxx.efs.<região>.amazonaws.com)."
  value       = aws_efs_file_system.this.dns_name
}

output "mount_target_ids" {
  description = "IDs dos mount targets, por subnet."
  value       = { for k, v in aws_efs_mount_target.this : k => v.id }
}

output "mount_target_dns_names" {
  description = "DNS de cada mount target, por subnet."
  value       = { for k, v in aws_efs_mount_target.this : k => v.mount_target_dns_name }
}

output "access_point_arns" {
  description = "ARNs dos access points, por nome."
  value       = { for k, v in aws_efs_access_point.this : k => v.arn }
}

output "access_point_ids" {
  description = "IDs dos access points, por nome."
  value       = { for k, v in aws_efs_access_point.this : k => v.id }
}
