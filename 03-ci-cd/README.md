# Teste 3 - CI/CD

## Objetivo

Implementar pipelines de CI/CD completos usando GitHub Actions para automatizar:
- Testes automatizados
- Build e publicação de imagens Docker
- Análise de código e segurança
- Deploy automatizado para Kubernetes
- Validação de infraestrutura

---

## Arquitetura da Pipeline

### CI - Continuous Integration

Pipeline executada em todo push/PR para main e develop:

**Jobs executados:**

1. **Test** - Testes e qualidade de código
2. **Build** - Build Docker e scan de vulnerabilidades
3. **Validate K8s** - Validação de manifestos Kubernetes
4. **Security** - Análise de segurança (SAST)
5. **Dependency Check** - Auditoria de dependências
6. **Notify** - Notificação de status

### CD - Continuous Deployment

Pipeline executado após CI bem-sucedido ou manualmente:

**Ambientes:**

1. **Staging** - Deploy automático após CI
2. **Production** - Deploy manual com aprovação
3. **Rollback** - Rollback automático em caso de falha

### Security Scanning

Pipeline executado diariamente fora do horário comercial e em PRs:

**Análises:**

1. **Container Scan** - Vulnerabilidades em imagens
2. **Secrets Scan** - Detecção de secrets
3. **SAST** - Análise estática de código
4. **Dependency Scan** - Vulnerabilidades em dependências
5. **K8s Scan** - Segurança em manifestos Kubernetes

---

## Workflows Implementados

### 1. CI Pipeline (.github/workflows/ci.yml)

**Triggers:**
- Push em main/develop
- Pull requests
- Execução manual (workflow_dispatch)

**Etapas principais:**

**Test Job:**
- Setup Node.js 20 com cache
- Instalação de dependências (npm ci)
- Lint de código (ESLint)
- Execução de testes
- Upload de coverage

**Build Job:**
- Setup Docker Buildx
- Login no Docker Hub
- Extração de metadata (tags, labels)
- Build multi-stage
- Teste da imagem (health check)
- Scan com Trivy
- Push para Docker Hub (apenas em main)

**Validate K8s Job:**
- Validação de sintaxe YAML
- Dry-run com kubectl
- Validação com kustomize
- Lint com kube-linter

**Security Job:**
- Gitleaks (detecção de secrets)
- Semgrep (SAST)

**Dependency Check Job:**
- NPM audit
- Upload de relatório

### 2. CD Pipeline (.github/workflows/cd.yml)

**Triggers:**
- Após CI bem-sucedido (workflow_run)
- Execução manual com escolha de ambiente

**Deploy Staging:**
- Configuração de credenciais AWS
- Update kubeconfig (EKS)
- Criação de namespace
- Criação de secrets
- Deploy com kustomize
- Aguardar rollout
- Health checks
- Smoke tests

**Deploy Production:**
- Requer aprovação manual (GitHub Environments)
- Backup da configuração atual
- Deploy Blue/Green
- Smoke tests críticos
- Notificação

**Rollback:**
- Executado automaticamente em caso de falha
- kubectl rollout undo
- Notificação

### 3. Security Pipeline (.github/workflows/security.yml)

**Triggers:**
- Agendado (cron diário às 3h)
- Push em main
- Pull requests
- Execução manual

**Container Security:**
- Trivy scan (vulnerabilidades)
- Trivy scan (configurações)
- Grype scan

**Secrets Detection:**
- Gitleaks
- TruffleHog

**SAST:**
- Semgrep (múltiplas regras)
- SonarCloud

**Dependency Security:**
- NPM Audit
- Snyk
- OWASP Dependency Check

**IaC Security:**
- Checkov (Kubernetes)
- Kube-linter
- KICS

---

## Configuração

### Secrets Necessários

Adicionar no GitHub (Settings > Secrets and variables > Actions):

**Docker Hub:**
```
DOCKER_USERNAME=seu-usuario
DOCKER_PASSWORD=seu-token
```

**AWS (para deploy):**
```
AWS_ACCESS_KEY_ID=AKIA...
AWS_SECRET_ACCESS_KEY=...
```

**MySQL (para deploy):**
```
MYSQL_ROOT_PASSWORD=...
MYSQL_USER=appuser
MYSQL_PASSWORD=...
MYSQL_DATABASE=myapp
```

**Ferramentas de segurança (opcional):**
```
SNYK_TOKEN=...
SONAR_TOKEN=...
GITLEAKS_LICENSE=...
SLACK_WEBHOOK_URL=https://hooks.slack.com/...
```

### Environments

Criar environments no GitHub (Settings > Environments):

**staging:**
- URL: https://staging-api.example.com
- Sem proteção (deploy automático)

**production:**
- URL: https://api.example.com
- Required reviewers: 1-2 pessoas
- Wait timer: 5 minutos (opcional)
- Deployment branches: apenas main

---

## Como Usar

### Desenvolvimento Local

1. **Criar feature branch:**
```bash
git checkout -b feature/nova-funcionalidade
```

2. **Fazer alterações e commit:**
```bash
git add .
git commit -m "Adiciona nova funcionalidade"
```

3. **Push e criar PR:**
```bash
git push origin feature/nova-funcionalidade
```

4. **CI executa automaticamente:**
- Testes
- Build
- Security scan
- Validação

### Deploy para Staging

1. **Merge para main:**
```bash
git checkout main
git merge feature/nova-funcionalidade
git push origin main
```

2. **CI executa novamente**

3. **CD executa automaticamente:**
- Deploy para staging
- Smoke tests
- Aguarda aprovação para produção

### Deploy para Production

**Opção 1: Via GitHub UI**
- Ir em Actions > CD Pipeline
- Run workflow
- Selecionar environment: production
- Aprovar deployment

**Opção 2: Via GitHub CLI**
```bash
gh workflow run cd.yml -f environment=production
```

**Aguardar aprovação:**
- Reviewer recebe notificação
- Aprovar em Actions > CD Pipeline > Review deployments

### Rollback Manual

```bash
# Via kubectl
kubectl rollout undo deployment/nodejs-api -n nodejs-app

# Via GitHub Actions
gh workflow run cd.yml -f environment=staging
# (deploy versão anterior)
```

---

## Monitoramento

### Ver Status dos Workflows

```bash
# Listar workflows
gh workflow list

# Ver runs de um workflow
gh run list --workflow=ci.yml

# Ver detalhes de um run
gh run view <run-id>

# Ver logs
gh run view <run-id> --log
```
---

## Boas Práticas Implementadas

### CI/CD

- Pipeline as Code (YAML versionado)
- Build cache para performance
- Testes automatizados em cada commit
- Validação antes de merge
- Deploy automático para staging
- Aprovação manual para produção
- Rollback automático em falhas

### Segurança

- Múltiplas ferramentas de scan (defesa em profundidade)
- Scan diário de vulnerabilidades
- Detecção de secrets
- SAST e dependency checking
- Fail fast em vulnerabilidades críticas
- SARIF upload para GitHub Security

### Docker

- Multi-stage build
- Cache de layers
- Scan de vulnerabilidades
- Tag semântica (SHA, branch, version)
- Health check antes de push
- Registry seguro (Docker Hub privado)

### Kubernetes

- Validação de sintaxe (dry-run)
- Lint de manifestos
- Health checks pós-deploy
- Smoke tests
- Zero-downtime deployment
- Backup antes de produção

### Observabilidade

- Logs detalhados
- Artifacts de relatórios
- Notificações em Slack
- GitHub Status Checks
- Métricas de deploy (tempo, sucesso)

---

## Troubleshooting

### CI Pipeline Falha

**Test job falha:**
```bash
# Localmente
cd 01-docker
npm ci
npm test

# Ver logs no GitHub Actions
gh run view <run-id> --log-failed
```

**Build job falha:**
```bash
# Build local
docker build -t nodejs-api:test 01-docker/

# Scan local
docker run aquasec/trivy image nodejs-api:test
```

**Security scan falha:**
```bash
# Verificar secrets
git secrets --scan

# Audit dependencies
cd 01-docker && npm audit
```

### CD Pipeline Falha

**Deploy falha:**
```bash
# Ver pods
kubectl get pods -n nodejs-app

# Ver logs
kubectl logs -n nodejs-app -l app=nodejs-api

# Ver eventos
kubectl get events -n nodejs-app --sort-by='.lastTimestamp'

# Rollback
kubectl rollout undo deployment/nodejs-api -n nodejs-app
```

**Health check falha:**
```bash
# Port-forward para testar localmente
kubectl port-forward -n nodejs-app svc/nodejs-api-service 3000:3000

# Testar
curl http://localhost:3000/health
curl http://localhost:3000/ready
```

### Secrets Não Configurados

```bash
# Listar secrets
gh secret list

# Adicionar secret
gh secret set DOCKER_USERNAME

# Remover secret
gh secret remove DOCKER_USERNAME
```
---

## Referências

- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [GitHub Actions Best Practices](https://docs.github.com/en/actions/security-guides/security-hardening-for-github-actions)
- [Trivy Documentation](https://aquasecurity.github.io/trivy/)
- [Semgrep Rules](https://semgrep.dev/explore)
- [OWASP DevSecOps](https://owasp.org/www-project-devsecops-guideline/)
