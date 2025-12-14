# Teste 4 - AWS RDS MySQL

Provisionamento de database MySQL na AWS usando RDS com Infrastructure as Code (Terraform).

## 📁 Estrutura

```
04-database/
├── terraform/
│   ├── versions.tf
│   ├── variables.tf
│   ├── main.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
├── sql/
│   ├── init.sql
│   └── queries/
│       └── health_check.sql
└── README.md
```

## 🚀 Deploy com Terraform

### 1. Configurar variáveis

```bash
cd 04-database/terraform
cp terraform.tfvars.example terraform.tfvars
vim terraform.tfvars
```

**Configuração:**

```hcl
aws_region   = "us-east-1"
environment  = "production"  # ou "staging"
db_name      = "myapp"
db_username  = "admin"
db_password  = "STRONG-PASSWORD-HERE"  # Usar AWS Secrets Manager!

# Instance
db_instance_class          = "db.t3.medium"
db_allocated_storage       = 100
db_max_allocated_storage   = 500

# HA e Backup
db_multi_az                = true
db_backup_retention_period = 30

# Security
allowed_security_group_ids = ["sg-xxxxxxxxx"]  # Security group do EKS
```

### 2. Aplicar Terraform

```bash
terraform init
terraform validate
terraform plan
terraform apply
```

### 3. Obter informações

```bash
# Endpoint do RDS
terraform output db_instance_endpoint

# String de conexão
terraform output db_connection_string
```

## 🗄️ Recursos Provisionados

- **VPC** (10.0.0.0/16) com 3 AZs
- **Subnets Públicas** e **Privadas**
- **RDS MySQL 8.0** com encryption at rest
- **Security Groups** restritivos
- **Parameter Group** customizado
- **CloudWatch Alarms** (CPU, Memória, Storage, Conexões)
- **Read Replica** (apenas production)

## 🔍 Comandos SQL de Verificação

### 1. Verificar status do servidor

```sql
SELECT VERSION(), CURRENT_TIMESTAMP;
```

### 2. Verificar conexões ativas

```sql
SHOW PROCESSLIST;
```

### 3. Verificar status das tabelas

```sql
SHOW TABLE STATUS FROM myapp;
```

### 4. Verificar privilégios do usuário

```sql
SHOW GRANTS FOR 'admin'@'%';
```

### 5. Verificar configurações de replicação (Multi-AZ)

```sql
SHOW REPLICA STATUS\G
```

### 6. Verificar tamanho do banco de dados

```sql
SELECT
    table_schema AS 'Database',
    ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'Size (MB)'
FROM information_schema.tables
GROUP BY table_schema;
```

### 7. Verificar performance de queries

```sql
SELECT * FROM mysql.slow_log
ORDER BY query_time DESC
LIMIT 10;
```

### 8. Teste de conectividade simples

```sql
SELECT 'Connection OK' AS status;
```

### Health check completo

```bash
mysql -h <endpoint> -u admin -p < sql/queries/health_check.sql
```

## 🔐 Checklist de Segurança

- ✅ **Encryption at rest** (KMS)
- ✅ **Encryption in transit** (SSL/TLS)
- ✅ **Multi-AZ** para alta disponibilidade
- ✅ **Backup automático** (30 dias)
- ✅ **Security Groups** restritivos (apenas EKS)
- ✅ **IAM Authentication** habilitado
- ✅ **Private subnets** (sem acesso público)
- ✅ **Deletion Protection** ativado
- ✅ **CloudWatch Logs** habilitado (error, general, slowquery)
- ✅ **Performance Insights** ativado

## 📚 Referências

- [AWS RDS MySQL Documentation](https://docs.aws.amazon.com/rds/latest/UserGuide/CHAP_MySQL.html)
- [Terraform AWS Provider - RDS](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/db_instance)
