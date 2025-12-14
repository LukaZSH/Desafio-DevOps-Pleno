# Teste 2 - Kubernetes

## Objetivo

Criar manifestos Kubernetes para deploy de uma aplicação Node.js com banco de dados MySQL, demonstrando conhecimento em:
- Deployments e ReplicaSets
- Services e descoberta de serviços
- ConfigMaps e Secrets
- Persistent Volumes
- Health checks (liveness e readiness probes)
- Resource limits e requests
- Horizontal Pod Autoscaler (HPA)

---

## Arquitetura

A aplicação é composta por dois componentes principais:

**API Node.js**
- Deployment com 3 réplicas
- Service tipo LoadBalancer (porta 3000)
- HPA configurado (2-10 pods baseado em CPU)
- Liveness e readiness probes
- Resources: 100m-500m CPU, 128Mi-512Mi RAM

**MySQL Database**
- StatefulSet com 1 réplica
- Service tipo ClusterIP (porta 3306)
- PersistentVolumeClaim de 10Gi
- Credenciais em Secret
- Resources: 250m-1000m CPU, 512Mi-2Gi RAM

---

## Conceitos Aplicados

### 1. Deployments

**O que é:**
- Gerencia ReplicaSets e Pods
- Garante que N réplicas estejam sempre rodando
- Facilita rollouts e rollbacks

**Benefícios:**
- Alta disponibilidade (múltiplas réplicas)
- Rolling updates sem downtime
- Self-healing (recria pods que falham)

### 2. Services

**Tipos utilizados:**

**ClusterIP (MySQL)**
- IP interno do cluster
- Acessível apenas dentro do Kubernetes
- Usado para serviços backend

**LoadBalancer (API)**
- Expõe serviço externamente
- Cloud providers provisionam Load Balancer automaticamente
- IP público para acesso externo

### 3. ConfigMaps e Secrets

**ConfigMap:**
- Armazena configurações não-sensíveis
- Variáveis de ambiente da aplicação
- Pode ser modificado sem rebuild da imagem

**Secret:**
- Armazena dados sensíveis (credenciais)
- Valores em base64 (encoding, não encryption)
- Deve ser protegido com RBAC

### 4. Persistent Volumes

**PVC (PersistentVolumeClaim):**
- Requisita armazenamento persistente
- Dados sobrevivem a restarts de pods
- Essencial para bancos de dados

**Storage Class:**
- Define tipo de armazenamento (SSD, HDD, etc)
- Provisionamento dinâmico
- Varia por cloud provider (gp3 na AWS, pd-ssd no GCP)

### 5. Health Checks

**Liveness Probe:**
- Verifica se o container está vivo
- Se falhar, Kubernetes reinicia o pod
- Endpoint: /health

**Readiness Probe:**
- Verifica se o pod está pronto para receber tráfego
- Se falhar, remove pod do Service
- Endpoint: /ready (verifica conexão com banco)

**Startup Probe:**
- Para aplicações com inicialização lenta
- Desabilita outras probes até app iniciar
- Evita reinícios prematuros

### 6. Resource Management

**Requests:**
- Recursos mínimos garantidos
- Usado pelo scheduler para decidir onde agendar o pod
- Exemplo: 100m CPU, 128Mi RAM

**Limits:**
- Recursos máximos que o pod pode usar
- Pod é throttled (CPU) ou killed (RAM) se exceder
- Exemplo: 500m CPU, 512Mi RAM

**Boas práticas:**
- Sempre definir requests e limits
- Evitar OOMKilled (out of memory)
- Monitorar uso real com Prometheus/Grafana

### 7. Horizontal Pod Autoscaler (HPA)

**Funcionalidade:**
- Escala automaticamente número de pods
- Baseado em métricas (CPU, RAM, custom)
- Integra com Metrics Server

**Configuração:**
```yaml
minReplicas: 2
maxReplicas: 10
targetCPUUtilizationPercentage: 70
```

**Como funciona:**
- HPA monitora métricas a cada 15s (padrão)
- Se CPU média > 70%, adiciona pods
- Se CPU média < 70%, remove pods
- Cooldown: 3min scale-up, 5min scale-down

---

## Como Usar

### Pré-requisitos

```bash
# Cluster Kubernetes (local ou cloud)
# - Minikube (local)
# - Kind (local)
# - EKS (AWS)
# - GKE (Google Cloud)
# - AKS (Azure)

# kubectl instalado e configurado
kubectl version --client

# Metrics Server (para HPA funcionar)
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml
```

### Deploy Completo

```bash
# Opção 1: Deploy manual (ordem correta)
kubectl apply -f 02-kubernetes/namespace.yaml
kubectl apply -f 02-kubernetes/secret.yaml
kubectl apply -f 02-kubernetes/configmap.yaml
kubectl apply -f 02-kubernetes/mysql-pvc.yaml
kubectl apply -f 02-kubernetes/mysql-deployment.yaml
kubectl apply -f 02-kubernetes/mysql-service.yaml
kubectl apply -f 02-kubernetes/api-deployment.yaml
kubectl apply -f 02-kubernetes/api-service.yaml
kubectl apply -f 02-kubernetes/api-hpa.yaml

# Opção 2: Deploy com Kustomize
kubectl apply -k 02-kubernetes/

# Opção 3: Deploy todos os arquivos
kubectl apply -f 02-kubernetes/ --recursive
```

### Verificar Recursos

```bash
# Ver todos os recursos no namespace
kubectl get all -n nodejs-app

# Ver pods e seus status
kubectl get pods -n nodejs-app -w

# Ver logs da API
kubectl logs -n nodejs-app -l app=nodejs-api -f

# Ver logs do MySQL
kubectl logs -n nodejs-app -l app=mysql -f

# Descrever pod (troubleshooting)
kubectl describe pod <pod-name> -n nodejs-app

# Ver eventos
kubectl get events -n nodejs-app --sort-by='.lastTimestamp'
```

### Testar Aplicação

```bash
# Obter IP externo do LoadBalancer
kubectl get svc -n nodejs-app nodejs-api-service

# Aguardar IP ser provisionado (pode demorar 1-2min)
# Quando EXTERNAL-IP mudar de <pending> para um IP

# Testar endpoints
export API_URL=<EXTERNAL-IP>:3000

curl http://$API_URL/
curl http://$API_URL/health
curl http://$API_URL/ready
curl http://$API_URL/info
curl http://$API_URL/users

# Testar health checks
kubectl get pods -n nodejs-app
# Status deve ser Running e Ready 1/1
```

### Testar HPA (Autoscaling)

```bash
# Ver status do HPA
kubectl get hpa -n nodejs-app -w

# Gerar carga (stress test)
kubectl run -n nodejs-app -it --rm load-generator --image=busybox --restart=Never -- /bin/sh -c "while true; do wget -q -O- http://nodejs-api-service:3000/info; done"

# Em outro terminal, observar HPA escalando
kubectl get hpa -n nodejs-app -w
kubectl get pods -n nodejs-app -w

# Deve escalar de 3 para até 10 pods conforme CPU sobe
```

### Atualizar Aplicação (Rolling Update)

```bash
# Editar deployment (exemplo: mudar imagem)
kubectl set image deployment/nodejs-api -n nodejs-app \
  nodejs-api=nodejs-api:v2.0.0

# Acompanhar rollout
kubectl rollout status deployment/nodejs-api -n nodejs-app

# Ver histórico de rollouts
kubectl rollout history deployment/nodejs-api -n nodejs-app

# Rollback se necessário
kubectl rollout undo deployment/nodejs-api -n nodejs-app
```

### Port-Forward (Teste Local)

```bash
# Se não tiver LoadBalancer (minikube, kind)
kubectl port-forward -n nodejs-app svc/nodejs-api-service 3000:3000

# Acessar em http://localhost:3000
curl http://localhost:3000/health
```

### Limpar Recursos

```bash
# Deletar tudo do namespace
kubectl delete namespace nodejs-app

# Ou deletar arquivos individualmente
kubectl delete -f 02-kubernetes/
```

---

## Boas Práticas Implementadas

### Segurança

- Secrets para credenciais sensíveis
- Namespace para isolamento de recursos
- Resource limits para evitar DoS
- Readiness probe evita tráfego para pods não prontos
- Não expor MySQL externamente (ClusterIP)

### Alta Disponibilidade

- Múltiplas réplicas da API (3 iniciais)
- HPA para escalar sob demanda
- Liveness probe para auto-healing
- Anti-affinity (opcional) para distribuir pods

### Performance

- Resource requests garantem recursos mínimos
- HPA escala baseado em métricas reais
- Rolling updates sem downtime
- PVC para dados persistentes

### Observabilidade

- Health checks bem definidos
- Labels consistentes para monitoramento
- Logs estruturados
- Métricas expostas para HPA

---

## Troubleshooting

### Pod em CrashLoopBackOff

```bash
# Ver logs do pod
kubectl logs -n nodejs-app <pod-name>

# Ver eventos
kubectl describe pod -n nodejs-app <pod-name>

# Causas comuns:
# - Aplicação falha ao iniciar
# - Liveness probe muito agressivo
# - Falta de recursos
```

### Pod em Pending

```bash
# Verificar eventos
kubectl describe pod -n nodejs-app <pod-name>

# Causas comuns:
# - Recursos insuficientes no cluster
# - PVC não provisionado
# - Node selector incompatível
```

### Service sem EXTERNAL-IP

```bash
# Verificar service
kubectl get svc -n nodejs-app nodejs-api-service

# Se ficar em <pending>:
# - Cluster não suporta LoadBalancer (use NodePort ou Ingress)
# - Usar port-forward para teste local
```

### HPA não escala

```bash
# Verificar Metrics Server
kubectl get deployment metrics-server -n kube-system

# Ver métricas
kubectl top pods -n nodejs-app
kubectl top nodes

# Se não houver métricas, instalar Metrics Server
```

---

## Diferenças: Local vs Cloud

### Minikube/Kind (Local)

- Service LoadBalancer não funciona (usar NodePort)
- PVC usa hostPath ou local-path
- Recursos limitados
- Bom para desenvolvimento e testes

```bash
# Acessar service no minikube
minikube service -n nodejs-app nodejs-api-service

# Habilitar métricas
minikube addons enable metrics-server
```

### EKS/GKE/AKS (Cloud)

- LoadBalancer provisiona ELB/ALB automaticamente
- PVC provisiona EBS/Persistent Disk
- Auto-scaling de nodes (Cluster Autoscaler)
- Produção-ready

---

## Melhorias Futuras

### Segurança Avançada

- Network Policies para isolar tráfego
- Pod Security Policies/Standards
- RBAC para controle de acesso
- Secrets encriptados com KMS

### Observabilidade

- Prometheus para métricas
- Grafana para dashboards
- Jaeger para tracing
- Loki para logs centralizados

### CI/CD

- GitOps com ArgoCD/FluxCD
- Helm charts para templating
- Canary deployments
- Blue/Green deployments

### Infraestrutura

- Ingress Controller (Traefik)
- Cert-Manager para SSL/TLS
- External DNS para automação de DNS
- Service Mesh (Istio/Linkerd)

---

## Comparação: Antes vs Depois

| Aspecto | Docker Compose | Kubernetes | Benefício |
|---------|---------------|------------|-----------|
| Escala | Manual | Automática (HPA) | Auto-scaling |
| Alta disponibilidade | 1 réplica | N réplicas | Resiliência |
| Load balancing | Não | Sim (Service) | Distribuição |
| Self-healing | Não | Sim | Confiabilidade |
| Rolling updates | Não | Sim | Zero downtime |
| Resource limits | Não | Sim | Estabilidade |
| Observabilidade | Limitada | Completa | Monitoramento |

---

## Referências

- [Kubernetes Documentation](https://kubernetes.io/docs/)
- [Best Practices](https://kubernetes.io/docs/concepts/configuration/overview/)
- [Production Best Practices](https://learnk8s.io/production-best-practices)
- [Horizontal Pod Autoscaler](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)
