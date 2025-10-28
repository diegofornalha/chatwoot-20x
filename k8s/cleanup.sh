#!/bin/bash

echo "🧹 Removendo deploy do Chatwoot do Kubernetes..."

# Cores para output
YELLOW='\033[1;33m'
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

echo -e "${YELLOW}Removendo recursos do Chatwoot...${NC}"

# Remover deployments e services
kubectl delete -f 06-chatwoot.yaml --ignore-not-found=true
kubectl delete -f 05-redis.yaml --ignore-not-found=true
kubectl delete -f 04-postgres.yaml --ignore-not-found=true
kubectl delete -f 03-configmap.yaml --ignore-not-found=true
kubectl delete -f 02-secrets.yaml --ignore-not-found=true

# Opcional: remover namespace (comentado por padrão)
# echo -e "${RED}Removendo namespace chatwoot...${NC}"
# kubectl delete namespace chatwoot --ignore-not-found=true

echo -e "${GREEN}✓ Limpeza concluída${NC}"
echo ""
echo -e "${YELLOW}Status atual:${NC}"
kubectl get all -n chatwoot