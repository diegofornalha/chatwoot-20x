# 🚀 Guia de Desenvolvimento do Chatwoot

Este documento explica como trabalhar com desenvolvimento e preview de mudanças antes de enviar para produção.

## 📋 Ambientes Disponíveis

### 1. **Ambiente de Desenvolvimento** (Preview com Hot Reload)
- **Porta**: 3334
- **URL**: http://195.35.19.73:3334
- **Características**:
  - ✅ Hot reload automático (mudanças aparecem sem reiniciar)
  - ✅ Logs verbosos para debug
  - ✅ MailHog para capturar emails
  - ✅ Vite DevServer para frontend
  - ✅ Banco de dados separado

### 2. **Ambiente de Produção**
- **Porta**: 3333
- **URL**: http://195.35.19.73:3333
- **Características**:
  - ✅ Otimizado para performance
  - ✅ Assets compilados
  - ✅ Banco de dados de produção

## 🔄 Fluxo de Desenvolvimento Recomendado

### 1️⃣ Iniciar Ambiente de Desenvolvimento

```bash
cd /home/agents/chatwoot-20x
./dev.sh
# Escolha opção 1
```

### 2️⃣ Fazer Suas Modificações

#### Backend (Ruby/Rails):
```ruby
# Edite arquivos em:
app/controllers/   # Controladores
app/models/        # Modelos
app/services/      # Serviços
app/jobs/          # Background jobs

# As mudanças aparecem automaticamente!
```

#### Frontend (Vue.js):
```javascript
// Edite arquivos em:
app/javascript/dashboard/    // Dashboard principal
app/javascript/widget/       // Chat widget
app/javascript/shared/       // Componentes compartilhados

// Vite recompila automaticamente!
```

#### Estilos (Tailwind CSS):
```css
// Edite em:
app/javascript/dashboard/assets/scss/
// Use apenas classes Tailwind!
```

### 3️⃣ Ver Preview das Mudanças

1. **Acesse o ambiente de dev**: http://195.35.19.73:3334
2. **Faça uma mudança** no código
3. **Salve o arquivo**
4. **Veja a mudança instantaneamente** no browser!

### 4️⃣ Testar Emails

Todos os emails enviados em dev vão para o MailHog:
- **URL**: http://195.35.19.73:8025
- Você pode ver todos os emails sem enviar de verdade

### 5️⃣ Deploy para Produção (quando estiver pronto)

```bash
./dev.sh
# Escolha opção 8
```

## 🛠️ Comandos Úteis

### Usando o Script Interativo

```bash
./dev.sh
```

Oferece menu com todas as opções:
- Iniciar/Parar desenvolvimento
- Ver logs em tempo real
- Acessar console Rails
- Fazer backup
- Deploy para produção

### Comandos Diretos

```bash
# Iniciar desenvolvimento
docker compose -f docker-compose.dev.yaml up -d

# Ver logs do Rails (backend)
docker compose -f docker-compose.dev.yaml logs -f rails

# Ver logs do Vite (frontend)
docker compose -f docker-compose.dev.yaml logs -f vite

# Acessar console Rails
docker compose -f docker-compose.dev.yaml exec rails bundle exec rails console

# Executar testes
docker compose -f docker-compose.dev.yaml exec rails bundle exec rspec
docker compose -f docker-compose.dev.yaml exec rails pnpm test

# Parar desenvolvimento
docker compose -f docker-compose.dev.yaml down
```

## 📝 Exemplos Práticos

### Exemplo 1: Mudar Texto na Homepage

1. Inicie o dev: `./dev.sh` → opção 1
2. Edite: `app/javascript/dashboard/routes/dashboard/home/Index.vue`
3. Mude qualquer texto
4. Salve o arquivo
5. Veja instantaneamente em: http://195.35.19.73:3334

### Exemplo 2: Adicionar Novo Campo no Model

1. Crie migration:
```bash
docker compose -f docker-compose.dev.yaml exec rails \
  bundle exec rails generate migration AddFieldToModel field:string
```

2. Execute migration:
```bash
docker compose -f docker-compose.dev.yaml exec rails \
  bundle exec rails db:migrate
```

3. Edite o modelo em `app/models/`
4. Mudança já está ativa!

### Exemplo 3: Mudar Cor do Tema

1. Edite: `tailwind.config.js`
2. Mude as cores em `theme.extend.colors`
3. Vite recompila automaticamente
4. Veja as mudanças no browser

## 🔍 Debug e Troubleshooting

### Ver o que está mudando em tempo real

```bash
# Backend logs
docker compose -f docker-compose.dev.yaml logs -f rails

# Frontend compilation
docker compose -f docker-compose.dev.yaml logs -f vite

# Background jobs
docker compose -f docker-compose.dev.yaml logs -f sidekiq
```

### Problemas Comuns

**Mudanças não aparecem?**
```bash
# Reinicie o ambiente
./dev.sh → opção 3
```

**Erro de permissão?**
```bash
# Ajuste permissões
sudo chown -R $USER:$USER /home/agents/chatwoot-20x
```

**Banco corrompido?**
```bash
# Reset banco de dev (não afeta produção!)
./dev.sh → opção 11
```

## 🚢 Quando Enviar para Produção?

Só faça deploy para produção quando:
- ✅ Testou todas as funcionalidades em dev
- ✅ Verificou que não há erros nos logs
- ✅ Testou em diferentes navegadores
- ✅ Fez backup do ambiente atual

## 🔐 Segurança

- **Dev** usa senhas simples (DevPassword123!)
- **Prod** usa senhas fortes (ChatwootPg2025!)
- **Nunca** commite .env com senhas reais
- **Sempre** teste em dev primeiro

## 📊 Monitoramento

### Development
- Rails logs: tempo real no terminal
- Vite: mostra compilação em tempo real
- MailHog: captura todos os emails

### Production
- Logs mais limpos
- Performance otimizada
- Emails reais (configure SMTP)

## 💡 Dicas Pro

1. **Use dois browsers**: Um para dev, outro para prod
2. **Abra logs em abas separadas**: Rails, Vite, Sidekiq
3. **Commit frequente**: Faça commits pequenos e frequentes
4. **Teste mobile**: Use DevTools para testar responsividade
5. **Use o console Rails**: Para testar queries e lógica

## 🆘 Ajuda Rápida

```bash
# Status de tudo
docker ps

# Limpar tudo e recomeçar
docker compose -f docker-compose.dev.yaml down -v
docker compose -f docker-compose.dev.yaml up -d

# Ver uso de recursos
docker stats

# Entrar no container
docker exec -it chatwoot-20x-rails-1 bash
```

---

## Resumo do Fluxo

```
1. Desenvolva em :3334 (dev)
   ↓
2. Teste com hot reload
   ↓
3. Valide no MailHog
   ↓
4. Quando pronto, deploy para :3333 (prod)
```

**Desenvolvimento**: http://195.35.19.73:3334 🔧
**Produção**: http://195.35.19.73:3333 🚀
**MailHog**: http://195.35.19.73:8025 📧