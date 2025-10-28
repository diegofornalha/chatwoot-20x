# 🚀 Workflow de Desenvolvimento do Chatwoot

## 📊 Ambientes Configurados

### 1. **PRODUÇÃO** (Kubernetes) ✅
- **URL**: http://195.35.19.73:30080
- **Status**: FUNCIONANDO
- **Localização**: Kubernetes namespace `chatwoot`
- **Uso**: Ambiente de produção real

### 2. **DESENVOLVIMENTO** (Docker Compose)
- **URL**: http://195.35.19.73:3334
- **Status**: Configurado (não iniciado)
- **Arquivo**: `docker-compose.dev.yaml`
- **Uso**: Desenvolvimento com hot reload

### 3. **STAGING** (Docker Compose)
- **URL**: http://195.35.19.73:3333
- **Status**: Disponível
- **Arquivo**: `docker-compose.production.yaml`
- **Uso**: Testes antes de produção

## 🔄 Fluxo de Trabalho Correto

```
1. DESENVOLVIMENTO (:3334)
   ↓ (modificar e testar com hot reload)
2. STAGING (:3333)
   ↓ (validar em ambiente similar a prod)
3. PRODUÇÃO (:30080)
   (deploy final no Kubernetes)
```

## 📝 Como Trabalhar

### 1️⃣ Para Desenvolver uma Nova Feature

```bash
# Inicie o ambiente de desenvolvimento
cd /home/agents/chatwoot-20x
./dev.sh
# Escolha opção 1

# Faça suas modificações
# Veja em tempo real em: http://195.35.19.73:3334
```

### 2️⃣ Para Testar em Staging

```bash
# Pare o dev se estiver rodando
docker compose -f docker-compose.dev.yaml down

# Inicie staging
docker compose -f docker-compose.production.yaml up -d

# Teste em: http://195.35.19.73:3333
```

### 3️⃣ Para Deploy em Produção (Kubernetes)

Como a produção já está rodando no Kubernetes, você precisa:

1. **Construir nova imagem Docker**:
```bash
# Build da imagem
docker build -t localhost:5000/chatwoot:latest -f docker/Dockerfile .

# Push para registry local
docker push localhost:5000/chatwoot:latest
```

2. **Atualizar Kubernetes**:
```bash
# Atualizar deployment
kubectl set image deployment/chatwoot-web \
  chatwoot-web=localhost:5000/chatwoot:latest \
  -n chatwoot

kubectl set image deployment/chatwoot-sidekiq \
  chatwoot-sidekiq=localhost:5000/chatwoot:latest \
  -n chatwoot

# Verificar rollout
kubectl rollout status deployment/chatwoot-web -n chatwoot
```

## 🛠️ Comandos Úteis

### Desenvolvimento
```bash
# Iniciar
docker compose -f docker-compose.dev.yaml up -d

# Ver logs
docker compose -f docker-compose.dev.yaml logs -f rails

# Console Rails
docker compose -f docker-compose.dev.yaml exec rails bundle exec rails console

# Parar
docker compose -f docker-compose.dev.yaml down
```

### Staging
```bash
# Iniciar
docker compose -f docker-compose.production.yaml up -d

# Ver logs
docker compose -f docker-compose.production.yaml logs -f

# Parar
docker compose -f docker-compose.production.yaml down
```

### Produção (Kubernetes)
```bash
# Ver pods
kubectl get pods -n chatwoot

# Ver logs
kubectl logs -n chatwoot -l app=chatwoot-web -f

# Escalar
kubectl scale deployment chatwoot-web --replicas=2 -n chatwoot

# Console Rails em prod
kubectl exec -it -n chatwoot $(kubectl get pods -n chatwoot -l app=chatwoot-web -o jsonpath='{.items[0].metadata.name}') -- bundle exec rails console
```

## 🔍 Monitoramento

### URLs de Acesso

| Ambiente | URL | Status |
|----------|-----|--------|
| Produção (K8s) | http://195.35.19.73:30080 | ✅ Funcionando |
| Dev (Docker) | http://195.35.19.73:3334 | 🔧 Sob demanda |
| Staging (Docker) | http://195.35.19.73:3333 | 🔧 Sob demanda |
| MailHog (Dev) | http://195.35.19.73:8025 | 📧 Com dev |

## ⚡ Hot Reload no Desenvolvimento

Quando estiver em desenvolvimento (:3334):

### Backend (Rails)
- Mudanças em `app/controllers`, `app/models`, `app/services`
- Recarrega automaticamente

### Frontend (Vue.js)
- Mudanças em `app/javascript`
- Vite recompila instantaneamente

### Estilos (Tailwind)
- Mudanças em classes Tailwind
- Aplicadas imediatamente

## 🚨 Importante

1. **Nunca** modifique diretamente em produção
2. **Sempre** teste em desenvolvimento primeiro
3. **Valide** em staging antes de ir para produção
4. **Faça backup** antes de grandes mudanças

## 📊 Checklist de Deploy

- [ ] Testou em desenvolvimento (:3334)?
- [ ] Funcionou em staging (:3333)?
- [ ] Fez backup da produção?
- [ ] Construiu nova imagem Docker?
- [ ] Atualizou Kubernetes?
- [ ] Verificou logs após deploy?

---

## Resumo Rápido

```bash
# Para desenvolvimento rápido com hot reload
./dev.sh → opção 1
# Acesse: http://195.35.19.73:3334

# Produção está sempre em:
# http://195.35.19.73:30080
```