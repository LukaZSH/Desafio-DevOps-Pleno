output "vpc_id" {
  description = "ID da VPC criada"
  value       = aws_vpc.main.id
}

output "private_subnet_ids" {
  description = "IDs das subnets privadas"
  value       = aws_subnet.private[*].id
}

output "public_subnet_ids" {
  description = "IDs das subnets públicas"
  value       = aws_subnet.public[*].id
}

output "db_instance_id" {
  description = "ID da instância RDS"
  value       = aws_db_instance.main.id
}

output "db_instance_arn" {
  description = "ARN da instância RDS"
  value       = aws_db_instance.main.arn
}

output "db_instance_endpoint" {
  description = "Endpoint da instância RDS"
  value       = aws_db_instance.main.endpoint
}

output "db_instance_address" {
  description = "Endereço (hostname) da instância RDS"
  value       = aws_db_instance.main.address
}

output "db_instance_port" {
  description = "Porta da instância RDS"
  value       = aws_db_instance.main.port
}

output "db_name" {
  description = "Nome do database"
  value       = aws_db_instance.main.db_name
}

output "db_username" {
  description = "Username master do database"
  value       = aws_db_instance.main.username
  sensitive   = true
}

output "db_security_group_id" {
  description = "ID do security group do RDS"
  value       = aws_security_group.rds.id
}

output "db_subnet_group_name" {
  description = "Nome do DB subnet group"
  value       = aws_db_subnet_group.main.name
}

output "db_parameter_group_name" {
  description = "Nome do parameter group"
  value       = aws_db_parameter_group.main.name
}

output "db_option_group_name" {
  description = "Nome do option group"
  value       = aws_db_option_group.main.name
}

output "db_read_replica_endpoint" {
  description = "Endpoint da read replica (production apenas)"
  value       = var.environment == "production" ? aws_db_instance.read_replica[0].endpoint : null
}

output "db_read_replica_address" {
  description = "Endereço da read replica (production apenas)"
  value       = var.environment == "production" ? aws_db_instance.read_replica[0].address : null
}

# Connection String formatada
output "db_connection_string" {
  description = "String de conexão MySQL (sem senha)"
  value       = "mysql://${aws_db_instance.main.username}@${aws_db_instance.main.endpoint}/${aws_db_instance.main.db_name}"
  sensitive   = true
}

# Para usar em Kubernetes ConfigMap
output "db_config_map" {
  description = "Configurações para ConfigMap do Kubernetes"
  value = {
    DB_HOST     = aws_db_instance.main.address
    DB_PORT     = tostring(aws_db_instance.main.port)
    DB_NAME     = aws_db_instance.main.db_name
    DB_USERNAME = aws_db_instance.main.username
  }
  sensitive = true
}

# Outputs para CloudWatch
output "cloudwatch_log_groups" {
  description = "Log groups do CloudWatch para RDS"
  value = [
    for log_type in var.db_enabled_cloudwatch_logs_exports :
    "/aws/rds/instance/${aws_db_instance.main.id}/${log_type}"
  ]
}
