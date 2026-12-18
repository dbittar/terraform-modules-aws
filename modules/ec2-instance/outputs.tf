output "id" {
  description = "ID da instância (i-...)."
  value       = aws_instance.this.id
}

output "arn" {
  description = "ARN da instância."
  value       = aws_instance.this.arn
}

output "private_ip" {
  description = "IP privado."
  value       = aws_instance.this.private_ip
}

output "public_ip" {
  description = "IP público (vazio se não houver)."
  value       = aws_instance.this.public_ip
}

output "availability_zone" {
  description = "Zona de disponibilidade."
  value       = aws_instance.this.availability_zone
}

output "ami_id" {
  description = "AMI usada na criação."
  value       = aws_instance.this.ami
}

output "key_name" {
  description = "Key pair associado (vazio se não houver)."
  value       = aws_instance.this.key_name
}

output "iam_role_name" {
  description = "Role criada para o SSM (null se não foi criada)."
  value       = local.create_profile ? aws_iam_role.this[0].name : null
}

output "root_volume_id" {
  description = "ID do volume raiz."
  value       = aws_instance.this.root_block_device[0].volume_id
}
