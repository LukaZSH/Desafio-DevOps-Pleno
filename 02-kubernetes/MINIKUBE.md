# Guia de Teste Local com Minikube

Este guia mostra como testar os manifestos Kubernetes localmente usando Minikube.

---

## Instalação do Minikube

### Linux

```bash
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube
```

### macOS

```bash
brew install minikube
```

### Windows

```powershell
choco install minikube
```

---

## Iniciando o Cluster

```bash
# Iniciar Minikube com recursos adequados
minikube start --cpus=4 --memory=8192 --driver=docker

# Verificar status
minikube status

# Ver informações do cluster
kubectl cluster-info
```

---

## Habilitar Addons Necessários

```bash
# Metrics Server (necessário para HPA)
minikube addons enable metrics-server

# Ingress (opcional, para testar ingress)
minikube addons enable ingress

# Dashboard (interface web)
minikube addons enable dashboard

# Ver addons habilitados
minikube addons list
```

---

## Ajustes para Ambiente Local

### 1. StorageClass

Minikube usa `standard` ao invés de `gp3` (AWS).

Editar mysql-pvc.yaml:
```yaml
storageClassName: standard  # trocar de gp3 para standard
```

### 2. Service Type

LoadBalancer não funciona nativamente no Minikube. Opções:

**Opção A: Usar minikube tunnel**
```bash
# Em um terminal separado (manter rodando)
minikube tunnel

# Isso cria um túnel e atribui IP externo ao LoadBalancer
```

**Opção B: Trocar para NodePort**

Editar api-service.yaml:
```yaml
spec:
  type: NodePort  # trocar de LoadBalancer para NodePort
  ports:
  - name: http
    port: 3000
    targetPort: 3000
    nodePort: 30080  # adicionar esta linha (porta entre 30000-32767)
```

**Opção C: Usar port-forward**
```bash
kubectl port-forward -n nodejs-app svc/nodejs-api-service 3000:3000
```

### 3. Imagem Docker

Usar Docker do Minikube para não precisar registry:

```bash
# Configurar shell para usar Docker do Minikube
eval $(minikube docker-env)

# Build da imagem (ela ficará disponível no Minikube)
cd ../01-docker
docker build -t nodejs-api:latest .

# Verificar imagem
docker images | grep nodejs-api

# IMPORTANTE: No deployment, usar imagePullPolicy: Never
```

Editar api-deployment.yaml:
```yaml
spec:
  template:
    spec:
      containers:
      - name: nodejs-api
        image: nodejs-api:latest
        imagePullPolicy: Never  # trocar de Always para Never
```

---

## Deploy Completo

```bash
# 1. Configurar Docker do Minikube
eval $(minikube docker-env)

# 2. Build da imagem
cd ../01-docker
docker build -t nodejs-api:latest .
cd ../02-kubernetes

# 3. Fazer ajustes mencionados acima (storageClassName, imagePullPolicy)

# 4. Deploy
kubectl apply -f namespace.yaml
kubectl apply -f secret.yaml
kubectl apply -f configmap.yaml
kubectl apply -f mysql-pvc.yaml
kubectl apply -f mysql-deployment.yaml
kubectl apply -f mysql-service.yaml
kubectl apply -f api-deployment.yaml
kubectl apply -f api-service.yaml
kubectl apply -f api-hpa.yaml

# 5. Verificar status
kubectl get all -n nodejs-app
kubectl get pvc -n nodejs-app
kubectl get hpa -n nodejs-app
```

---

## Acessar a Aplicação

### Opção 1: Minikube Service

```bash
# Minikube abre automaticamente no browser
minikube service -n nodejs-app nodejs-api-service

# Ou pegar URL
minikube service -n nodejs-app nodejs-api-service --url
```

### Opção 2: Port-forward

```bash
kubectl port-forward -n nodejs-app svc/nodejs-api-service 3000:3000

# Acessar em http://localhost:3000
curl http://localhost:3000/health
```

### Opção 3: NodePort

```bash
# Se configurou NodePort na porta 30080
export NODE_IP=$(minikube ip)
curl http://$NODE_IP:30080/health
```

---

## Testar HPA

```bash
# Ver status do HPA
kubectl get hpa -n nodejs-app -w

# Gerar carga
kubectl run -n nodejs-app -it --rm load-generator --image=busybox --restart=Never -- /bin/sh

# Dentro do container
while true; do wget -q -O- http://nodejs-api-service:3000/info; done

# Em outro terminal, observar
kubectl top pods -n nodejs-app
kubectl get hpa -n nodejs-app -w
kubectl get pods -n nodejs-app -w
```

---

## Dashboard

```bash
# Iniciar dashboard
minikube dashboard

# Ou pegar URL
minikube dashboard --url
```

---

## Troubleshooting

### Pods em Pending

```bash
# Ver eventos
kubectl get events -n nodejs-app --sort-by='.lastTimestamp'

# Descrever pod
kubectl describe pod -n nodejs-app <pod-name>

# Causa comum: recursos insuficientes
minikube stop
minikube start --cpus=4 --memory=8192
```

### Imagem não encontrada

```bash
# Verificar se está usando Docker do Minikube
eval $(minikube docker-env)
docker images | grep nodejs-api

# Verificar imagePullPolicy
kubectl get deployment -n nodejs-app nodejs-api -o yaml | grep imagePullPolicy
```

### HPA não funciona

```bash
# Verificar Metrics Server
kubectl get deployment metrics-server -n kube-system

# Ver métricas
kubectl top nodes
kubectl top pods -n nodejs-app

# Se não aparecer métricas, reiniciar Metrics Server
minikube addons disable metrics-server
minikube addons enable metrics-server
```

### PVC em Pending

```bash
# Ver StorageClass disponível
kubectl get storageclass

# Minikube usa 'standard'
# Editar mysql-pvc.yaml para usar storageClassName: standard
```

---

## Limpar Recursos

```bash
# Deletar namespace (deleta tudo)
kubectl delete namespace nodejs-app

# Ou deletar arquivos individualmente
kubectl delete -f .

# Parar Minikube
minikube stop

# Deletar cluster
minikube delete
```

---

## Comandos Úteis

```bash
# Ver logs
kubectl logs -n nodejs-app -l app=nodejs-api -f
kubectl logs -n nodejs-app -l app=mysql -f

# Executar comando em pod
kubectl exec -n nodejs-app -it <pod-name> -- /bin/sh

# Ver configuração atual
kubectl config current-context
kubectl config view

# IP do Minikube
minikube ip

# SSH no node
minikube ssh

# Ver recursos do cluster
kubectl top nodes
kubectl describe nodes

# Listar todos os recursos
kubectl get all -A
```

---

## Comparação: Minikube vs Cloud

| Recurso | Minikube | AWS EKS | GCP GKE |
|---------|----------|---------|---------|
| LoadBalancer | Requer tunnel ou NodePort | ELB/ALB automático | Automático |
| StorageClass | standard (hostPath) | gp3 (EBS) | pd-ssd |
| Ingress | Addon nginx | AWS LB Controller | GCE Ingress |
| Metrics | Addon | CloudWatch | Cloud Monitoring |
| Cost | Grátis | ~$73/mês cluster | ~$73/mês cluster |
| Setup | 2 minutos | 15-20 minutos | 10-15 minutos |
| Produção | Não | Sim | Sim |

---

## Dicas

1. **Sempre usar Docker do Minikube** para imagens locais
2. **Alocar recursos suficientes** (min 4 CPUs, 8GB RAM)
3. **Usar port-forward** para desenvolvimento
4. **Habilitar Metrics Server** antes de testar HPA
5. **Verificar addons** com `minikube addons list`
6. **Pausar Minikube** quando não usar: `minikube pause`
7. **Dashboard** é útil para visualizar recursos
8. **Logs** são seus amigos: `kubectl logs -f`

---

## Referências

- [Minikube Documentation](https://minikube.sigs.k8s.io/docs/)
- [Minikube Addons](https://minikube.sigs.k8s.io/docs/commands/addons/)
- [Kubernetes Local Development](https://kubernetes.io/docs/tasks/tools/)
