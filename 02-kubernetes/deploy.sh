#!/bin/bash

# Script de deploy para Kubernetes
# Facilita o deploy dos manifestos na ordem correta

set -e  # Exit on error

# Cores para output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Função para printar mensagens
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Verificar se kubectl está instalado
if ! command -v kubectl &> /dev/null; then
    print_error "kubectl não está instalado. Instale primeiro: https://kubernetes.io/docs/tasks/tools/"
    exit 1
fi

# Verificar se cluster está acessível
if ! kubectl cluster-info &> /dev/null; then
    print_error "Não foi possível conectar ao cluster Kubernetes"
    print_info "Verifique seu kubeconfig: kubectl config view"
    exit 1
fi

print_info "Conectado ao cluster: $(kubectl config current-context)"

# Opções
ACTION=${1:-apply}  # apply ou delete
USE_KUSTOMIZE=${2:-false}

if [ "$ACTION" != "apply" ] && [ "$ACTION" != "delete" ]; then
    print_error "Ação inválida: $ACTION (use 'apply' ou 'delete')"
    exit 1
fi

# Deploy com Kustomize
if [ "$USE_KUSTOMIZE" == "kustomize" ]; then
    print_info "Deploy usando Kustomize..."
    kubectl $ACTION -k .
    exit 0
fi

# Deploy manual (ordem correta)
print_info "Deploy manual dos manifestos..."

FILES=(
    "namespace.yaml"
    "secret.yaml"
    "configmap.yaml"
    "mysql-pvc.yaml"
    "mysql-deployment.yaml"
    "mysql-service.yaml"
    "api-deployment.yaml"
    "api-service.yaml"
    "api-hpa.yaml"
)

for file in "${FILES[@]}"; do
    if [ ! -f "$file" ]; then
        print_warning "Arquivo não encontrado: $file (pulando)"
        continue
    fi

    print_info "$ACTION $file"
    kubectl $ACTION -f "$file"
done

# Se for apply, mostrar status
if [ "$ACTION" == "apply" ]; then
    echo ""
    print_info "Aguardando pods ficarem prontos..."
    sleep 5

    echo ""
    print_info "Status dos recursos:"
    kubectl get all -n nodejs-app

    echo ""
    print_info "Para ver logs:"
    echo "  kubectl logs -n nodejs-app -l app=nodejs-api -f"
    echo "  kubectl logs -n nodejs-app -l app=mysql -f"

    echo ""
    print_info "Para obter IP do LoadBalancer:"
    echo "  kubectl get svc -n nodejs-app nodejs-api-service"

    echo ""
    print_info "Para testar a API:"
    echo "  export API_URL=\$(kubectl get svc -n nodejs-app nodejs-api-service -o jsonpath='{.status.loadBalancer.ingress[0].ip}')"
    echo "  curl http://\$API_URL:3000/health"

    # Verificar se Metrics Server está instalado (necessário para HPA)
    if ! kubectl get deployment metrics-server -n kube-system &> /dev/null; then
        echo ""
        print_warning "Metrics Server não encontrado - HPA não vai funcionar"
        print_info "Para instalar: kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/latest/download/components.yaml"
    fi

else
    echo ""
    print_info "Recursos deletados com sucesso"
fi

# Uso:
# ./deploy.sh apply           # Deploy manual
# ./deploy.sh apply kustomize # Deploy com kustomize
# ./deploy.sh delete          # Deletar recursos
# ./deploy.sh delete kustomize # Deletar com kustomize
