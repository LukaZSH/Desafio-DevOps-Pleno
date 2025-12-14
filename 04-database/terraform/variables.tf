variable "aws_region" {
  description = "Região AWS para deploy"
  type        = string
  default     = "us-east-1"
}

variable "environment" {
  description = "Ambiente (staging, production)"
  type        = string
  validation {
    condition     = contains(["staging", "production"], var.environment)
    error_message = "Environment deve ser 'staging' ou 'production'."
  }
}

variable "project_name" {
  description = "Nome do projeto"
  type        = string
  default     = "nodejs-api"
}

# VPC Configuration
variable "vpc_cidr" {
  description = "CIDR block para VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "availability_zones" {
  description = "AZs para deploy Multi-AZ"
  type        = list(string)
  default     = ["us-east-1a", "us-east-1b", "us-east-1c"]
}

# RDS Configuration
variable "db_identifier" {
  description = "Identificador do RDS instance"
  type        = string
  default     = ""
}

variable "db_name" {
  description = "Nome do database inicial"
  type        = string
  default     = "myapp"
}

variable "db_username" {
  description = "Username do database master"
  type        = string
  default     = "admin"
  sensitive   = true
}

variable "db_password" {
  description = "Password do database master"
  type        = string
  sensitive   = true
}

variable "db_instance_class" {
  description = "Instance class do RDS"
  type        = string
  default     = "db.t3.small"
}

variable "db_allocated_storage" {
  description = "Storage alocado em GB"
  type        = number
  default     = 20
}

variable "db_max_allocated_storage" {
  description = "Storage máximo para autoscaling (GB)"
  type        = number
  default     = 100
}

variable "db_engine_version" {
  description = "Versão do MySQL"
  type        = string
  default     = "8.0.35"
}

variable "db_multi_az" {
  description = "Habilitar Multi-AZ deployment"
  type        = bool
  default     = false
}

variable "db_backup_retention_period" {
  description = "Período de retenção de backups em dias"
  type        = number
  default     = 7
}

variable "db_backup_window" {
  description = "Janela de backup diário (UTC)"
  type        = string
  default     = "03:00-04:00"
}

variable "db_maintenance_window" {
  description = "Janela de manutenção (UTC)"
  type        = string
  default     = "sun:04:00-sun:05:00"
}

variable "db_deletion_protection" {
  description = "Habilitar proteção contra deleção"
  type        = bool
  default     = false
}

variable "db_skip_final_snapshot" {
  description = "Pular snapshot final ao deletar"
  type        = bool
  default     = false
}

variable "db_performance_insights_enabled" {
  description = "Habilitar Performance Insights"
  type        = bool
  default     = false
}

variable "db_performance_insights_retention_period" {
  description = "Retenção do Performance Insights (dias)"
  type        = number
  default     = 7
}

variable "db_enabled_cloudwatch_logs_exports" {
  description = "Logs para exportar para CloudWatch"
  type        = list(string)
  default     = ["error", "general", "slowquery"]
}

variable "db_monitoring_interval" {
  description = "Intervalo de enhanced monitoring (segundos)"
  type        = number
  default     = 60
}

# Security
variable "allowed_cidr_blocks" {
  description = "CIDR blocks permitidos para acesso ao RDS"
  type        = list(string)
  default     = []
}

variable "allowed_security_group_ids" {
  description = "Security groups permitidos para acesso ao RDS"
  type        = list(string)
  default     = []
}

# Tags
variable "tags" {
  description = "Tags adicionais para recursos"
  type        = map(string)
  default     = {}
}
