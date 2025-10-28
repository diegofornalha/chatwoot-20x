#!/bin/bash

# Script para build e deploy do Chatwoot com KanbanWoot integrado

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

IMAGE_NAME="chatwoot-kanban"
IMAGE_TAG="latest"

echo -e "${YELLOW}1. Fazendo build da imagem Docker...${NC}"
docker build -f Dockerfile.kanban -t $IMAGE_NAME:$IMAGE_TAG .

if [ $? -ne 0 ]; then
    echo "❌ Erro no build. Verifique o Dockerfile."
    exit 1
fi

echo -e "${GREEN}✅ Build concluído${NC}"

echo -e "${YELLOW}2. Importando imagem para K3s...${NC}"
docker save $IMAGE_NAME:$IMAGE_TAG | sudo k3s ctr images import -

echo -e "${YELLOW}3. Atualizando deployment no Kubernetes...${NC}"
kubectl set image deployment/chatwoot-web chatwoot=$IMAGE_NAME:$IMAGE_TAG -n chatwoot

echo -e "${YELLOW}4. Aguardando rollout...${NC}"
kubectl rollout status deployment/chatwoot-web -n chatwoot --timeout=300s

echo -e "${GREEN}✅ Deploy concluído!${NC}"
echo ""
echo "📍 Acesse o KanbanWoot em:"
echo "   https://agentesintegrados.com → Contacts → Kanban Board"
echo ""
echo "⚠️  Certifique-se que o KanbanWoot está rodando em http://195.35.19.73:3005"