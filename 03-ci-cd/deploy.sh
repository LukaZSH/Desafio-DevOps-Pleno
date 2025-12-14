#!/bin/bash

# Script auxiliar para deploy manual
# Simula o que o GitHub Actions CD faz

set -e

# Cores para output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Verificar argumentos
ENVIRONMENT=${1:-staging}
IMAGE_TAG=${2:-latest}

if [ "$ENVIRONMENT" != "staging" ] && [ "$ENVIRONMENT" != "production" ]; then
    print_error "Ambiente inválido: $ENVIRONMENT (use 'staging' ou 'production')"
    exit 1
fi

print_info "Iniciando deploy para ambiente: $ENVIRONMENT"
print_info "Tag da imagem: $IMAGE_TAG"

# Verificar kubectl
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl não está instalado"
    exit 1
fi

# Verificar AWS CLI (se for AWS)
if ! command -v aws &> /dev/null; then
    print_warning "AWS CLI não está instalado (ignorando atualização de kubeconfig)"
else
    print_info "Atualizando kubeconfig do EKS..."
    aws eks update-kubeconfig --name ${ENVIRONMENT}-cluster --region us-east-1
fi

# Verificar conexão com cluster
if ! kubectl cluster-info &> /dev/null; then
    print_error "Não foi possível conectar ao cluster Kubernetes"
    exit 1
fi

print_info "Conectado ao cluster: $(kubectl config current-context)"

# Criar namespace se não existir
print_info "Criando namespace nodejs-app..."
kubectl create namespace nodejs-app --dry-run=client -o yaml | kubectl apply -f -

# Criar secrets (ler de variáveis de ambiente ou .env)
if [ -f ".env.${ENVIRONMENT}" ]; then
    print_info "Carregando secrets de .env.${ENVIRONMENT}..."
    source ".env.${ENVIRONMENT}"
else
    print_warning "Arquivo .env.${ENVIRONMENT} não encontrado, usando valores padrão"
fi

MYSQL_ROOT_PASSWORD=${MYSQL_ROOT_PASSWORD:-rootpassword123}
MYSQL_USER=${MYSQL_USER:-appuser}
MYSQL_PASSWORD=${MYSQL_PASSWORD:-apppassword456}
MYSQL_DATABASE=${MYSQL_DATABASE:-myapp}

print_info "Criando secrets..."
kubectl create secret generic mysql-secret \
    --from-literal=mysql-root-password=$MYSQL_ROOT_PASSWORD \
    --from-literal=mysql-user=$MYSQL_USER \
    --from-literal=mysql-password=$MYSQL_PASSWORD \
    --from-literal=mysql-database=$MYSQL_DATABASE \
    -n nodejs-app \
    --dry-run=client -o yaml | kubectl apply -f -

# Backup deployment atual (apenas production)
if [ "$ENVIRONMENT" == "production" ]; then
    print_info "Fazendo backup do deployment atual..."
    kubectl get deployment nodejs-api -n nodejs-app -o yaml > "backup-deployment-$(date +%Y%m%d-%H%M%S).yaml" 2>/dev/null || true
fi

# Atualizar imagem no kustomization
print_info "Atualizando imagem para: nodejs-api:$IMAGE_TAG"
cd ../02-kubernetes
cp kustomization.yaml kustomization.yaml.bak

# Atualizar tag da imagem
sed -i.tmp "s/newTag: .*/newTag: $IMAGE_TAG/" kustomization.yaml
rm -f kustomization.yaml.tmp

# Deploy
print_info "Aplicando manifestos Kubernetes..."
kubectl apply -k . -n nodejs-app

# Aguardar rollout
print_info "Aguardando rollout do deployment..."
kubectl rollout status deployment/nodejs-api -n nodejs-app --timeout=5m

# Verificar pods
print_info "Verificando pods..."
kubectl get pods -n nodejs-app -l app=nodejs-api

# Health checks
print_info "Executando health checks..."
sleep 10

# Tentar obter IP do LoadBalancer
LB_IP=$(kubectl get svc nodejs-api-service -n nodejs-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")

if [ -z "$LB_IP" ]; then
    print_warning "LoadBalancer IP não disponível ainda"
    print_info "Usando port-forward para teste..."

    # Iniciar port-forward em background
    kubectl port-forward -n nodejs-app svc/nodejs-api-service 3000:3000 &
    PF_PID=$!
    sleep 5

    # Testar endpoints
    if curl -f http://localhost:3000/health > /dev/null 2>&1; then
        print_info "Health check: OK"
    else
        print_error "Health check: FAILED"
        kill $PF_PID 2>/dev/null || true
        exit 1
    fi

    if curl -f http://localhost:3000/ready > /dev/null 2>&1; then
        print_info "Readiness check: OK"
    else
        print_error "Readiness check: FAILED"
        kill $PF_PID 2>/dev/null || true
        exit 1
    fi

    # Matar port-forward
    kill $PF_PID 2>/dev/null || true
else
    print_info "LoadBalancer IP: $LB_IP"

    # Testar health endpoint
    if curl -f http://$LB_IP:3000/health > /dev/null 2>&1; then
        print_info "Health check: OK"
    else
        print_error "Health check: FAILED"
        exit 1
    fi

    # Testar readiness endpoint
    if curl -f http://$LB_IP:3000/ready > /dev/null 2>&1; then
        print_info "Readiness check: OK"
    else
        print_error "Readiness check: FAILED"
        exit 1
    fi
fi

# Smoke tests
print_info "Executando smoke tests..."

if [ -n "$LB_IP" ]; then
    curl -f http://$LB_IP:3000/ > /dev/null 2>&1 && print_info "Smoke test /: OK"
    curl -f http://$LB_IP:3000/info > /dev/null 2>&1 && print_info "Smoke test /info: OK"
fi

# Restaurar kustomization.yaml
mv kustomization.yaml.bak kustomization.yaml 2>/dev/null || true

echo ""
print_info "Deploy concluído com sucesso!"
echo ""
print_info "Comandos úteis:"
echo "  kubectl get all -n nodejs-app"
echo "  kubectl logs -n nodejs-app -l app=nodejs-api -f"
echo "  kubectl describe deployment nodejs-api -n nodejs-app"

if [ "$ENVIRONMENT" == "production" ]; then
    echo ""
    print_warning "Para rollback:"
    echo "  kubectl rollout undo deployment/nodejs-api -n nodejs-app"
    echo "  ou restaurar backup: kubectl apply -f backup-deployment-*.yaml"
fi

# Uso:
# ./deploy.sh staging latest
# ./deploy.sh production v1.0.0
# ./deploy.sh production $(git rev-parse --short HEAD)
