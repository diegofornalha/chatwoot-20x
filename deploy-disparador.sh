#!/bin/bash

# Deploy completo do Chatwoot com KanbanWoot e Disparador

set -e

# Cores
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

IMAGE_NAME="chatwoot-disparador"
IMAGE_TAG="v1.1.3"
NAMESPACE="chatwoot"

echo -e "${BLUE}=== Deploy do Chatwoot com Disparador ===${NC}"
echo ""

# Verificar se estamos no diretório correto
if [ ! -f "Dockerfile.build" ]; then
    echo -e "${RED}❌ Erro: Dockerfile.build não encontrado!${NC}"
    echo "Execute este script de dentro do diretório /home/agents/chatwoot-20x"
    exit 1
fi

echo -e "${YELLOW}1. Iniciando build da imagem Docker...${NC}"
echo "⚠️ Isto pode demorar 5-10 minutos..."

# Build com output detalhado
docker build -f Dockerfile.build -t $IMAGE_NAME:$IMAGE_TAG . 2>&1 | tee /tmp/docker-build-disparador.log

if [ ${PIPESTATUS[0]} -ne 0 ]; then
    echo -e "${RED}❌ Erro no build. Verifique /tmp/docker-build-disparador.log${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Build concluído com sucesso!${NC}"

echo -e "${YELLOW}2. Importando imagem para K3s...${NC}"
docker save $IMAGE_NAME:$IMAGE_TAG | sudo k3s ctr images import -

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Erro ao importar imagem para K3s${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Imagem importada${NC}"

echo -e "${YELLOW}3. Atualizando deployment no Kubernetes...${NC}"
kubectl set image deployment/chatwoot-web chatwoot=$IMAGE_NAME:$IMAGE_TAG -n $NAMESPACE

echo -e "${YELLOW}4. Aguardando rollout (pode demorar 2-3 minutos)...${NC}"
kubectl rollout status deployment/chatwoot-web -n $NAMESPACE --timeout=300s

if [ $? -ne 0 ]; then
    echo -e "${RED}❌ Rollout falhou. Verificando logs...${NC}"
    kubectl logs -n $NAMESPACE -l app=chatwoot-web --tail=50
    exit 1
fi

echo -e "${YELLOW}5. Verificando pods...${NC}"
READY_PODS=$(kubectl get pods -n $NAMESPACE -l app=chatwoot-web -o jsonpath='{.items[*].status.containerStatuses[0].ready}' | tr ' ' '\n' | grep -c "true" || true)
TOTAL_PODS=$(kubectl get pods -n $NAMESPACE -l app=chatwoot-web --no-headers | wc -l)

if [ "$READY_PODS" -eq "$TOTAL_PODS" ] && [ "$TOTAL_PODS" -gt 0 ]; then
    echo -e "${GREEN}✅ Todos os $TOTAL_PODS pods estão rodando${NC}"
else
    echo -e "${YELLOW}⚠️ $READY_PODS de $TOTAL_PODS pods prontos${NC}"
fi

echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}✅ Deploy Finalizado com Sucesso!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${BLUE}📍 Funcionalidades disponíveis:${NC}"
echo "   1. ${YELLOW}Kanban Board${NC} - Gerenciamento de contatos"
echo "   2. ${YELLOW}Disparador${NC} - Sistema de disparo de mensagens"
echo ""
echo -e "${BLUE}🔗 URLs:${NC}"
echo "   • Chatwoot: https://agentesintegrados.com"
echo "   • KanbanWoot: https://agentesintegrados.com/app/accounts/1/kanban"
echo "   • Disparador: https://agentesintegrados.com/app/accounts/1/disparador"
echo ""
echo -e "${YELLOW}⚡ Dicas:${NC}"
echo "   • Faça um hard refresh (Ctrl+Shift+R) no navegador"
echo "   • Se não aparecer, faça logout e login novamente"
echo "   • O menu deve mostrar: Contatos → Kanban Board → ${GREEN}Disparador${NC} → Relatórios"
echo ""
echo -e "${BLUE}🔧 Comandos úteis:${NC}"
echo "   • Ver logs: kubectl logs -n $NAMESPACE -l app=chatwoot-web --tail=50"
echo "   • Status: kubectl get pods -n $NAMESPACE"
echo "   • Rollback: kubectl rollout undo deployment/chatwoot-web -n $NAMESPACE"
echo ""
