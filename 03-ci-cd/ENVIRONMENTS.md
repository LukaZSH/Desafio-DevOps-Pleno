# Gerenciamento de Ambientes

Documentação sobre os diferentes ambientes e suas configurações.

---

## Ambientes Disponíveis

### 1. Development (Local)

**Propósito:**
- Desenvolvimento local
- Testes rápidos
- Debug

**Infraestrutura:**
- Docker Compose (local)
- Minikube (Kubernetes local)

**Configuração:**
```bash
# Docker Compose
cd 01-docker
docker-compose up

# Minikube
minikube start --cpus=4 --memory=8192
kubectl apply -k 02-kubernetes/
```

**Características:**
- Sem deploy automatizado
- Dados voláteis
- Sem monitoramento
- Logs apenas locais

### 2. Staging

**Propósito:**
- Testes de integração
- QA testing
- Validação pré-produção
- Performance testing

**Infraestrutura:**
- AWS EKS (1 node, t3.medium)
- RDS MySQL (db.t3.small)
- Application Load Balancer
- CloudWatch logs

**Deploy:**
- Automático após merge em main
- Via GitHub Actions CD workflow
- Zero-downtime deployment

**Configuração:**
```yaml
Cluster: staging-cluster
Region: us-east-1
Namespace: nodejs-app
Replicas: 2 (min) - 5 (max)
Resources:
  CPU: 100m-500m
  Memory: 128Mi-512Mi
```

**URL:**
```
https://staging-api.example.com
```

**Acesso:**
- Público (com autenticação)
- VPN não necessária

**Dados:**
- Database: staging-db.xxxxx.us-east-1.rds.amazonaws.com
- Backup: Snapshots diários (retenção 7 dias)
- Dados de teste (podem ser resetados)

**Monitoramento:**
- CloudWatch metrics
- CloudWatch logs
- Health checks a cada 30s

### 3. Production

**Propósito:**
- Ambiente de produção
- Usuários reais
- Dados críticos

**Infraestrutura:**
- AWS EKS (2+ nodes, t3.large)
- RDS MySQL (db.t3.medium, Multi-AZ)
- Application Load Balancer
- CloudFront CDN
- WAF habilitado
- CloudWatch logs

**Deploy:**
- Manual com aprovação
- Via GitHub Actions CD workflow
- Requer review de 1-2 pessoas
- Blue/Green deployment
- Backup automático antes de deploy

**Configuração:**
```yaml
Cluster: production-cluster
Region: us-east-1
Namespace: nodejs-app
Replicas: 3 (min) - 10 (max)
Resources:
  CPU: 250m-1000m
  Memory: 256Mi-1Gi
```

**URL:**
```
https://api.example.com
```

**Acesso:**
- Público
- Rate limiting habilitado
- WAF proteção

**Dados:**
- Database: production-db.xxxxx.us-east-1.rds.amazonaws.com
- Backup: Snapshots diários (retenção 30 dias)
- Point-in-time recovery (7 dias)
- Read replicas para leitura

**Monitoramento:**
- CloudWatch metrics
- CloudWatch logs
- Datadog APM
- Sentry error tracking
- Uptime monitoring (Pingdom)
- Alertas via PagerDuty

---

## Comparação de Ambientes

| Aspecto | Development | Staging | Production |
|---------|-------------|---------|------------|
| Deploy | Manual | Automático | Manual + Aprovação |
| Infraestrutura | Local | AWS EKS (1 node) | AWS EKS (2+ nodes) |
| Database | MySQL local | RDS (single-AZ) | RDS (Multi-AZ) |
| Réplicas | 1 | 2-5 | 3-10 |
| HPA | Não | Sim | Sim |
| Backups | Não | Diário (7d) | Diário (30d) + PITR |
| Monitoramento | Logs | CloudWatch | CloudWatch + Datadog |
| Alertas | Não | Slack | Slack + PagerDuty |
| SSL/TLS | Não | Sim (Let's Encrypt) | Sim (ACM) |
| CDN | Não | Não | CloudFront |
| WAF | Não | Não | Sim |
| Rate Limiting | Não | Básico | Avançado |
| Custo/mês | $0 | ~$150 | ~$500 |
| SLA | N/A | 95% | 99.9% |

---

## Fluxo de Deploy

### Development → Staging

```bash
# 1. Desenvolver localmente
git checkout -b feature/nova-funcionalidade
# fazer alterações
npm test
docker-compose up

# 2. Criar PR
git push origin feature/nova-funcionalidade
gh pr create

# 3. CI executa automaticamente
# - Testes
# - Build
# - Security scan

# 4. Review + Merge
gh pr merge --squash

# 5. CD executa automaticamente
# - Deploy para staging
# - Health checks
# - Smoke tests
```

### Staging → Production

```bash
# 1. Validar em staging
curl https://staging-api.example.com/health

# 2. Testes manuais de QA
# - Testes funcionais
# - Testes de performance
# - Testes de segurança

# 3. Iniciar deploy para produção
gh workflow run cd.yml -f environment=production

# 4. Aprovar deployment
# GitHub Actions > CD > Review deployments > Approve

# 5. Deploy executa
# - Backup configuração atual
# - Blue/Green deployment
# - Health checks
# - Smoke tests

# 6. Monitorar
# - Logs
# - Métricas
# - Alertas

# 7. Rollback se necessário
kubectl rollout undo deployment/nodejs-api -n nodejs-app
```

---

## Variáveis de Ambiente por Ambiente

### Development

```bash
NODE_ENV=development
PORT=3000
DATABASE_HOST=localhost
DATABASE_PORT=3306
LOG_LEVEL=debug
ENABLE_DEBUG=true
```

### Staging

```bash
NODE_ENV=staging
PORT=3000
DATABASE_HOST=staging-db.xxxxx.rds.amazonaws.com
DATABASE_PORT=3306
LOG_LEVEL=debug
ENABLE_DEBUG=true
CORS_ORIGINS=https://staging.example.com
```

### Production

```bash
NODE_ENV=production
PORT=3000
DATABASE_HOST=production-db.xxxxx.rds.amazonaws.com
DATABASE_PORT=3306
LOG_LEVEL=info
ENABLE_DEBUG=false
CORS_ORIGINS=https://example.com,https://www.example.com
RATE_LIMIT_MAX=100
SENTRY_DSN=https://...
```

---

## Secrets Management

### Development

- `.env` file (não commitado)
- Valores não-sensíveis

### Staging

**GitHub Secrets:**
```
DOCKER_USERNAME
DOCKER_PASSWORD
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
MYSQL_ROOT_PASSWORD
MYSQL_USER
MYSQL_PASSWORD
```

**AWS Secrets Manager:**
```
staging/mysql/credentials
staging/api/secrets
```

### Production

**GitHub Secrets:**
- Mesmos de staging (diferentes valores)
- + DATADOG_API_KEY
- + NEW_RELIC_LICENSE_KEY
- + SENTRY_DSN
- + PAGERDUTY_INTEGRATION_KEY

**AWS Secrets Manager:**
```
production/mysql/credentials
production/api/secrets
production/external-api/keys
```

**Rotação:**
- Secrets rotacionados a cada 90 dias
- Rotação automática via Lambda

---

## Promoção de Código

### Gitflow Simplificado

```
feature/* → develop → main → production
```

**Branches:**
- `main`: Código em staging/production
- `develop`: Integração de features
- `feature/*`: Desenvolvimento de features
- `hotfix/*`: Correções urgentes

**Regras:**
- PRs obrigatórios para main
- Testes devem passar
- Aprovação necessária
- Squash merge preferido

---

## Rollback

### Staging

```bash
# Rollback Kubernetes
kubectl rollout undo deployment/nodejs-api -n nodejs-app

# Ou via GitHub Actions
gh workflow run cd.yml -f environment=staging
```

### Production

```bash
# Opção 1: Rollback Kubernetes
kubectl rollout undo deployment/nodejs-api -n nodejs-app

# Opção 2: Deploy versão anterior
gh workflow run cd.yml -f environment=production
# Selecionar commit anterior

# Opção 3: Restaurar backup
kubectl apply -f backup-deployment-20240115-143022.yaml

# Verificar
kubectl rollout status deployment/nodejs-api -n nodejs-app
curl https://api.example.com/health
```

---

## Troubleshooting por Ambiente

### Development

```bash
# Ver logs
docker-compose logs -f api

# Reiniciar
docker-compose restart api

# Rebuild
docker-compose up --build
```

### Staging/Production

```bash
# Ver pods
kubectl get pods -n nodejs-app

# Ver logs
kubectl logs -n nodejs-app -l app=nodejs-api -f

# Descrever pod
kubectl describe pod <pod-name> -n nodejs-app

# Ver eventos
kubectl get events -n nodejs-app --sort-by='.lastTimestamp'

# Port-forward para debug
kubectl port-forward -n nodejs-app svc/nodejs-api-service 3000:3000

# Exec em pod
kubectl exec -it -n nodejs-app <pod-name> -- /bin/sh

# Ver métricas
kubectl top pods -n nodejs-app
```

---

## Custos Estimados

### Staging (mensal)

```
EKS Cluster:        $73
EC2 (1x t3.medium): $30
RDS (db.t3.small):  $25
ALB:                $20
CloudWatch:         $5
Total:              ~$150/mês
```

### Production (mensal)

```
EKS Cluster:        $73
EC2 (2x t3.large):  $120
RDS (db.t3.medium): $100 (Multi-AZ)
ALB:                $20
CloudFront:         $10
WAF:                $5
CloudWatch:         $20
Datadog:            $15
Total:              ~$360/mês
```

---

## Referências

- [AWS EKS Best Practices](https://aws.github.io/aws-eks-best-practices/)
- [The Twelve-Factor App](https://12factor.net/)
- [GitOps Principles](https://opengitops.dev/)
- [Environment Strategies](https://martinfowler.com/articles/continuousIntegration.html)
