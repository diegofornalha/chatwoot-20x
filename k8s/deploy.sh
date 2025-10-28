#!/bin/bash

echo "🚀 Iniciando deploy do Chatwoot no Kubernetes..."

# Cores para output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Função para verificar se comando foi executado com sucesso
check_status() {
    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ $1 concluído com sucesso${NC}"
    else
        echo -e "${RED}✗ Erro ao executar $1${NC}"
        exit 1
    fi
}

# 1. Gerar SECRET_KEY_BASE se necessário
echo -e "${YELLOW}Gerando SECRET_KEY_BASE...${NC}"
SECRET_KEY=$(openssl rand -hex 64)
sed -i "s/replace_with_secure_hex_from_rake_secret_command/${SECRET_KEY}/" 02-secrets.yaml
check_status "Geração de SECRET_KEY_BASE"

# 2. Aplicar namespace (se não existir)
echo -e "${YELLOW}Criando namespace...${NC}"
kubectl apply -f 01-namespace.yaml
check_status "Criação de namespace"

# 3. Aplicar secrets
echo -e "${YELLOW}Aplicando secrets...${NC}"
kubectl apply -f 02-secrets.yaml
check_status "Aplicação de secrets"

# 4. Aplicar configmap
echo -e "${YELLOW}Aplicando configmap...${NC}"
kubectl apply -f 03-configmap.yaml
check_status "Aplicação de configmap"

# 5. Deploy PostgreSQL
echo -e "${YELLOW}Fazendo deploy do PostgreSQL...${NC}"
kubectl apply -f 04-postgres.yaml
check_status "Deploy do PostgreSQL"

# Aguardar PostgreSQL ficar pronto
echo -e "${YELLOW}Aguardando PostgreSQL ficar pronto...${NC}"
kubectl wait --for=condition=ready pod -l app=postgres -n chatwoot --timeout=300s
check_status "PostgreSQL pronto"

# 6. Deploy Redis
echo -e "${YELLOW}Fazendo deploy do Redis...${NC}"
kubectl apply -f 05-redis.yaml
check_status "Deploy do Redis"

# Aguardar Redis ficar pronto
echo -e "${YELLOW}Aguardando Redis ficar pronto...${NC}"
kubectl wait --for=condition=ready pod -l app=redis -n chatwoot --timeout=300s
check_status "Redis pronto"

# 7. Deploy Chatwoot
echo -e "${YELLOW}Fazendo deploy do Chatwoot...${NC}"
kubectl apply -f 06-chatwoot.yaml
check_status "Deploy do Chatwoot"

# Aguardar Chatwoot ficar pronto
echo -e "${YELLOW}Aguardando Chatwoot ficar pronto (pode levar alguns minutos)...${NC}"
kubectl wait --for=condition=ready pod -l app=chatwoot-web -n chatwoot --timeout=600s
check_status "Chatwoot pronto"

# 8. Mostrar status
echo ""
echo -e "${GREEN}✨ Deploy concluído com sucesso!${NC}"
echo ""
echo -e "${YELLOW}Status dos pods:${NC}"
kubectl get pods -n chatwoot

echo ""
echo -e "${YELLOW}Serviços:${NC}"
kubectl get svc -n chatwoot

echo ""
echo -e "${GREEN}🎉 Chatwoot está disponível em: http://195.35.19.73:30080${NC}"
echo ""
echo -e "${YELLOW}Comandos úteis:${NC}"
echo "  Ver logs do Chatwoot: kubectl logs -n chatwoot -l app=chatwoot-web"
echo "  Ver logs do Sidekiq: kubectl logs -n chatwoot -l app=chatwoot-sidekiq"
echo "  Ver logs do PostgreSQL: kubectl logs -n chatwoot -l app=postgres"
echo "  Ver logs do Redis: kubectl logs -n chatwoot -l app=redis"
echo ""
echo -e "${YELLOW}Para acessar o console Rails:${NC}"
echo "  kubectl exec -it -n chatwoot \$(kubectl get pods -n chatwoot -l app=chatwoot-web -o jsonpath='{.items[0].metadata.name}') -- bundle exec rails console"