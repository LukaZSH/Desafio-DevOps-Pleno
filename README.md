# Desafio DevOps Pleno

> Solução completa demonstrando boas práticas de containerização, orquestração Kubernetes, CI/CD, cloud infrastructure e troubleshooting.

## Índice dos Testes

| # | Teste | Descrição | Status | Documentação |
|---|-------|-----------|--------|--------------|
| 1 | **Docker** | Dockerfile otimizado para Node.js | Completo | [01-docker/](./01-docker/) |
| 2 | **Kubernetes** | Manifests YAML completos | Completo | [02-kubernetes/](./02-kubernetes/) |
| 3 | **CI/CD** | Pipeline GitHub Actions | Completo | [03-ci-cd/](./03-ci-cd/) |
| 4 | **Database** | AWS RDS MySQL com segurança | Completo | [04-database/](./04-database/) |
| 5 | **Troubleshooting** | Resolução de problemas em produção | Completo | [05-troubleshooting/](./05-troubleshooting/) |
| 6 | **Arquitetura** | Arquitetura AWS escalável | Completo | [06-arquitetura/](./06-arquitetura/) |

---

## Visão Geral da Solução

Este repositório contém a solução completa para o desafio técnico DevOps Pleno, demonstrando:

- **Containerização**: Dockerfile multi-stage otimizado (~65% redução de tamanho)
- **Orquestração**: Kubernetes manifests com rolling updates, health checks e auto-scaling
- **CI/CD**: Pipeline completo com testes, build, segurança e deploy automatizado
- **Cloud Infrastructure**: Arquitetura AWS com Terraform (IaC)
- **Observabilidade**: Monitoramento completo com Prometheus, Grafana e CloudWatch
- **Segurança**: Boas práticas de secrets management, network policies e encryption

---

## Highlights

### Teste 1 - Docker
- Multi-stage build (deps → build → production)
- Alpine Linux (~120MB vs ~350MB)
- Security: execução como usuário não-root
- Layer caching otimizado
- .dockerignore configurado

### Teste 2 - Kubernetes
- Deployment com rolling updates (zero downtime)
- Liveness e Readiness probes
- Resource limits e requests definidos
- ConfigMaps e Secrets para configuração
- PersistentVolumes para logs
- HPA (Horizontal Pod Autoscaler)

### Teste 3 - CI/CD
- Pipeline com 4 stages (test → build → deploy → notify)
- Versionamento semântico automático
- Build cache para otimização
- Multi-platform images (amd64/arm64)
- Secrets management via GitHub Secrets
- Ambientes separados (staging/production)

### Teste 4 - Database
- Terraform para provisionamento RDS
- Multi-AZ para alta disponibilidade
- Encryption at rest (KMS) e in transit (SSL/TLS)
- Backup automático (30 dias)
- Security Groups restritivos
- IAM Database Authentication
- Performance Insights habilitado

### Teste 5 - Troubleshooting
- Runbook completo de incident response
- Scripts de diagnóstico automatizados
- Estratégia de rollback documentada
- Melhorias de médio/longo prazo
- Implementação de observabilidade

### Teste 6 - Arquitetura
- Diagrama de arquitetura AWS completo
- Load Balancing (ALB) multi-AZ
- Auto Scaling (EKS Node Groups + HPA)
- Monitoramento (CloudWatch + Prometheus)
- Estimativa de custos (~$600/mês)
- IaC completo com Terraform

---

## Tecnologias Utilizadas

### Containers & Orquestração
- **Docker** - Containerização com multi-stage builds
- **Kubernetes** - Orquestração de containers
- **Helm** - Package manager para Kubernetes

### CI/CD
- **GitHub Actions** - Pipelines de CI/CD
- **Docker Hub** - Registry de imagens

### Cloud & Infrastructure
- **AWS** (EKS, RDS, VPC, ALB, CloudWatch)
- **Terraform** - Infrastructure as Code

### Monitoramento & Logs
- **Prometheus** - Métricas
- **Grafana** - Dashboards
- **CloudWatch** - Logs e métricas AWS
- **Fluentd** - Log aggregation

### Segurança
- **Trivy** - Vulnerability scanning
- **AWS KMS** - Encryption at rest
- **AWS Secrets Manager** - Secrets management

---

## Estrutura do Repositório

```
desafio-devops-pleno/
│
├── 01-docker/              # Teste 1 - Dockerfile otimizado
├── 02-kubernetes/          # Teste 2 - Manifests K8s
├── 03-ci-cd/               # Teste 3 - GitHub Actions
├── 04-database/            # Teste 4 - AWS RDS
├── 05-troubleshooting/     # Teste 5 - Resolução de problemas
├── 06-arquitetura/         # Teste 6 - Arquitetura AWS
└── .github/workflows/      # Workflows CI/CD
```

Cada diretório contém seu próprio `README.md` com detalhes específicos da implementação.

---

## Como Usar Este Repositório

### Pré-requisitos

- Docker 24+
- Kubernetes 1.28+ (minikube, kind ou cluster real)
- kubectl
- Terraform 1.6+
- AWS CLI (configurado)
- Node.js 20+ (opcional, para testes locais)

### Validar Configurações

```bash
# Validar Dockerfile
docker build -t test-build ./01-docker

# Validar manifests Kubernetes
kubectl apply --dry-run=client -f 02-kubernetes/

# Validar Terraform
cd 06-architecture/terraform
terraform init
terraform validate
```

### Executar Testes Locais

```bash
# Subir ambiente local com docker-compose
cd 01-docker
docker-compose up -d

# Testar deployment no Kubernetes local
kubectl apply -f 02-kubernetes/
kubectl get pods -w
```

---

## Estimativa de Custos AWS

| Componente | Especificação | Custo Mensal (us-east-1) |
|------------|---------------|--------------------------|
| EKS Control Plane | 1 cluster | $73 |
| EC2 Node Group | 3x t3.large | ~$190 |
| RDS MySQL | db.t3.medium Multi-AZ | ~$140 |
| Application Load Balancer | 1 ALB | ~$25 |
| RDS Proxy | 2 vCPU | ~$30 |
| CloudWatch | Logs + Metrics | ~$50 |
| S3 | Backups 100GB | ~$2 |
| Data Transfer | 1TB out | ~$90 |
| **TOTAL** | | **~$600/mês** |

> **Nota**: Custos aproximados para ambiente de produção. Pode ser otimizado com Reserved Instances e Savings Plans.

---

## Decisões Técnicas e Trade-offs

### Por que Alpine Linux?
- **Prós**: Imagem minimalista (~5MB), menos vulnerabilidades, startup rápido
- **Contras**: Algumas dependências nativas podem ter incompatibilidade (usa musl libc)
- **Decisão**: Uso em produção para reduzir superfície de ataque e custos de transferência

### Por que Multi-stage Build?
- Separa dependências de build das de runtime
- Reduz tamanho da imagem final em até 70%
- Melhora segurança (não inclui ferramentas de desenvolvimento)

### Por que Terraform ao invés de CloudFormation?
- Multi-cloud (portabilidade)
- Comunidade maior e módulos prontos
- Sintaxe mais limpa (HCL vs JSON/YAML)
- State management mais robusto

### Por que EKS ao invés de ECS?
- Kubernetes é cloud-agnostic
- Ecossistema mais rico (Helm, operators)
- Mais oportunidades de carreira
- Facilita migração futura

---

## Documentação Adicional

Cada pasta de teste contém seu próprio README.md com documentação detalhada:

- [01-docker/README.md](./01-docker/README.md) - Boas práticas Docker e otimizações
- [02-kubernetes/README.md](./02-kubernetes/README.md) - Conceitos Kubernetes e configurações
- [03-ci-cd/README.md](./03-ci-cd/README.md) - Estratégias de CI/CD e versionamento
- [04-database/README.md](./04-database/README.md) - Configuração RDS e segurança
- [05-troubleshooting/README.md](./05-troubleshooting/README.md) - Incident response e troubleshooting
- [06-arquitetura/Solução-Arquitetura.md](./06-arquitetura/Solução-Arquitetura.md) - Decisões de arquitetura AWS

---

## Segurança

Este repositório segue as seguintes práticas de segurança:

- Nenhum secret ou credencial commitado
- Secrets de exemplo usam placeholders
- .gitignore configurado para prevenir vazamentos
- Imagens Docker escaneadas com Trivy
- Least privilege em IAM roles
- Encryption at rest e in transit
- Network policies configuradas
- Security groups restritivos

---

## Licença

Este projeto foi desenvolvido para fins de avaliação técnica.

---

## Autor

**Luka**
- GitHub: [@LukaZSH](https://github.com/LukaZSH/)

---

## Agradecimentos

Documentação consultada:
- [Docker Best Practices](https://docs.docker.com/develop/dev-best-practices/)
- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [AWS Well-Architected Framework](https://aws.amazon.com/architecture/well-architected/)
- [Terraform Best Practices](https://www.terraform-best-practices.com/)
