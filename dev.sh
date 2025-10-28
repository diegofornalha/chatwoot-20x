#!/bin/bash

# Script para gerenciar ambiente de desenvolvimento do Chatwoot
# Com hot reload e preview de mudanças

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Função para mostrar o menu
show_menu() {
    echo ""
    echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
    echo -e "${BLUE}║     Chatwoot Development Environment      ║${NC}"
    echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${GREEN}Produção (K8s):${NC} http://195.35.19.73:30080"
    echo -e "${YELLOW}Staging (Docker):${NC} http://195.35.19.73:3333"
    echo -e "${BLUE}Dev (Docker):${NC} http://195.35.19.73:3334"
    echo ""
    echo -e "${YELLOW}1.${NC} 🚀 Iniciar Ambiente de Desenvolvimento"
    echo -e "${YELLOW}2.${NC} 🛑 Parar Ambiente de Desenvolvimento"
    echo -e "${YELLOW}3.${NC} 🔄 Reiniciar Ambiente de Desenvolvimento"
    echo -e "${YELLOW}4.${NC} 📊 Ver Status dos Containers"
    echo -e "${YELLOW}5.${NC} 📝 Ver Logs do Rails (com hot reload)"
    echo -e "${YELLOW}6.${NC} 🎨 Ver Logs do Vite (frontend)"
    echo -e "${YELLOW}7.${NC} 💾 Criar Backup do Dev"
    echo -e "${YELLOW}8.${NC} 🚢 Deploy para Produção"
    echo -e "${YELLOW}9.${NC} 📧 Ver Emails (MailHog)"
    echo -e "${YELLOW}10.${NC} 🔧 Acessar Console Rails"
    echo -e "${YELLOW}11.${NC} 🗄️ Reset Banco de Dados Dev"
    echo -e "${YELLOW}0.${NC} ❌ Sair"
    echo ""
}

# Iniciar ambiente dev
start_dev() {
    echo -e "${YELLOW}Iniciando ambiente de desenvolvimento...${NC}"

    # Parar produção se estiver rodando
    docker compose -f docker-compose.production.yaml down 2>/dev/null

    # Iniciar desenvolvimento
    docker compose -f docker-compose.dev.yaml up -d

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Ambiente de desenvolvimento iniciado!${NC}"
        echo ""
        echo -e "${BLUE}URLs de Acesso:${NC}"
        echo -e "  📱 Aplicação: ${GREEN}http://195.35.19.73:3334${NC}"
        echo -e "  📧 MailHog: ${GREEN}http://195.35.19.73:8025${NC}"
        echo -e "  🔥 Vite DevServer: ${GREEN}http://195.35.19.73:3036${NC}"
        echo ""
        echo -e "${YELLOW}Hot Reload está ativo! Suas mudanças aparecerão automaticamente.${NC}"
    else
        echo -e "${RED}✗ Erro ao iniciar ambiente de desenvolvimento${NC}"
    fi
}

# Parar ambiente dev
stop_dev() {
    echo -e "${YELLOW}Parando ambiente de desenvolvimento...${NC}"
    docker compose -f docker-compose.dev.yaml down
    echo -e "${GREEN}✓ Ambiente de desenvolvimento parado${NC}"
}

# Reiniciar ambiente dev
restart_dev() {
    stop_dev
    sleep 2
    start_dev
}

# Ver status
status_dev() {
    echo -e "${BLUE}Status dos containers de desenvolvimento:${NC}"
    docker compose -f docker-compose.dev.yaml ps
}

# Ver logs do Rails
logs_rails() {
    echo -e "${YELLOW}Mostrando logs do Rails (Ctrl+C para sair)...${NC}"
    docker compose -f docker-compose.dev.yaml logs -f rails
}

# Ver logs do Vite
logs_vite() {
    echo -e "${YELLOW}Mostrando logs do Vite (Ctrl+C para sair)...${NC}"
    docker compose -f docker-compose.dev.yaml logs -f vite
}

# Backup do dev
backup_dev() {
    TIMESTAMP=$(date +%Y%m%d_%H%M%S)
    BACKUP_DIR="backups/dev_${TIMESTAMP}"

    echo -e "${YELLOW}Criando backup do ambiente de desenvolvimento...${NC}"
    mkdir -p $BACKUP_DIR

    # Backup do banco
    docker exec chatwoot-20x-postgres-1 pg_dump -U postgres chatwoot_dev > $BACKUP_DIR/database.sql

    # Backup de uploads
    docker cp chatwoot-20x-rails-1:/app/storage $BACKUP_DIR/storage 2>/dev/null

    echo -e "${GREEN}✓ Backup criado em: $BACKUP_DIR${NC}"
}

# Deploy para produção
deploy_prod() {
    echo -e "${RED}⚠️  ATENÇÃO: Isso substituirá o ambiente de produção!${NC}"
    read -p "Tem certeza que deseja fazer deploy? (y/n): " confirm

    if [ "$confirm" = "y" ]; then
        echo -e "${YELLOW}1. Fazendo build da imagem de produção...${NC}"
        docker build -t chatwoot:production -f docker/Dockerfile .

        echo -e "${YELLOW}2. Parando ambiente de desenvolvimento...${NC}"
        docker compose -f docker-compose.dev.yaml down

        echo -e "${YELLOW}3. Iniciando produção...${NC}"
        docker compose -f docker-compose.production.yaml up -d

        echo -e "${GREEN}✓ Deploy para produção concluído!${NC}"
        echo -e "  Produção em: ${GREEN}http://195.35.19.73:3333${NC}"
    else
        echo -e "${YELLOW}Deploy cancelado${NC}"
    fi
}

# Acessar MailHog
open_mailhog() {
    echo -e "${BLUE}MailHog - Visualizador de Emails${NC}"
    echo -e "Acesse: ${GREEN}http://195.35.19.73:8025${NC}"
    echo ""
    echo -e "${YELLOW}Todos os emails enviados pelo Chatwoot Dev aparecerão aqui${NC}"
}

# Console Rails
rails_console() {
    echo -e "${YELLOW}Abrindo console Rails...${NC}"
    docker compose -f docker-compose.dev.yaml exec rails bundle exec rails console
}

# Reset banco dev
reset_db() {
    echo -e "${RED}⚠️  Isso apagará todos os dados do banco de desenvolvimento!${NC}"
    read -p "Tem certeza? (y/n): " confirm

    if [ "$confirm" = "y" ]; then
        echo -e "${YELLOW}Resetando banco de dados...${NC}"
        docker compose -f docker-compose.dev.yaml exec rails bundle exec rails db:drop db:create db:migrate db:seed
        echo -e "${GREEN}✓ Banco de dados resetado${NC}"
    fi
}

# Loop principal
while true; do
    show_menu
    read -p "Escolha uma opção: " choice

    case $choice in
        1) start_dev ;;
        2) stop_dev ;;
        3) restart_dev ;;
        4) status_dev ;;
        5) logs_rails ;;
        6) logs_vite ;;
        7) backup_dev ;;
        8) deploy_prod ;;
        9) open_mailhog ;;
        10) rails_console ;;
        11) reset_db ;;
        0) echo -e "${GREEN}Saindo...${NC}"; exit 0 ;;
        *) echo -e "${RED}Opção inválida${NC}" ;;
    esac

    echo ""
    read -p "Pressione Enter para continuar..."
done