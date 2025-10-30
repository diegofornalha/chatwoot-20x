# 🏗️ Ambientes do Chatwoot

## 📊 Visão Geral Completa

O Chatwoot está configurado seguindo **boas práticas de DevOps** com múltiplos ambientes:

---

## 🎯 **Ambientes Disponíveis:**

```
┌─────────────────────────────────────────────────────────┐
│  1️⃣  STAGING (Docker)                                    │
│  ────────────────                                       │
│  🐳 Porta: 3333                                         │
│  📍 URL: http://195.35.19.73:3333                       │
│  💾 Database: chatwoot_staging (separado)               │
│  🎯 Uso: Desenvolvimento e testes antes de produção     │
│  ✅ Status: Running (200 OK)                            │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  2️⃣  PRODUÇÃO HTTP (Kubernetes)                          │
│  ──────────────────────────                             │
│  ☸️  Porta: 30080 (NodePort)                             │
│  📍 URL: http://195.35.19.73:30080                      │
│  💾 Database: PostgreSQL (StatefulSet)                  │
│  🔧 Image: chatwoot-kanban-final:v1.0.8                 │
│  🎯 Uso: Acesso direto IP (interno)                     │
│  ✅ Status: Running (200 OK)                            │
└─────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────┐
│  3️⃣  PRODUÇÃO HTTPS (Kubernetes + Ingress)               │
│  ─────────────────────────────────────                  │
│  🌐 URL: https://agentesintegrados.com                  │
│  🔐 SSL: ✅ Let's Encrypt (válido)                      │
│  🎯 Uso: Clientes finais (público)                      │
│  ✅ Status: Running (200 OK)                            │
│  📦 Integrado: KanbanWoot no sidebar                    │
└─────────────────────────────────────────────────────────┘
```

---

## 🔄 **Workflow Recomendado:**

```
1. STAGING (Docker 3333)
   ├─ Modificar código em /home/agents/chatwoot-20x
   ├─ Testar mudanças
   ├─ Validação de integrações
   ├─ Testes de QA
   └─ Aprovar mudanças
        ↓
2. BUILD
   ├─ docker build -f Dockerfile.build -t chatwoot-custom:v1.0.X
   ├─ Compilar assets Vite
   └─ docker save | k3s ctr images import
        ↓
3. PRODUÇÃO (Kubernetes 30080 / HTTPS)
   ├─ kubectl set image deployment/chatwoot-web ...
   ├─ Rolling update (zero downtime)
   ├─ Verificar rollout
   └─ Monitorar logs
```

---

## 📦 **Infraestrutura Compartilhada (Docker):**

### **Serviços Base:**
```yaml
PostgreSQL:
  Container: chatwoot-20x-postgres-1
  Image: pgvector/pgvector:pg16
  Port: 5433
  Databases:
    • chatwoot (dev)
    • chatwoot_staging (staging)
  Volume: Persistente

Redis:
  Container: chatwoot-20x-redis-1
  Image: redis:alpine
  Port: 6380
  Volume: Persistente

MailHog (Email Testing):
  Container: chatwoot-20x-mailhog-1
  SMTP: 1025
  Web UI: 8025
  URL: http://195.35.19.73:8025
```

---

## 🚀 **Comandos por Ambiente:**

### **STAGING (3333):**

```bash
cd /home/agents/chatwoot-20x

# Iniciar staging
docker-compose -f docker-compose.staging.yaml up -d

# Ver logs
docker logs -f chatwoot-20x-rails-staging-1

# Parar
docker-compose -f docker-compose.staging.yaml down

# Reset banco staging
docker exec chatwoot-20x-postgres-1 psql -U postgres -c "DROP DATABASE chatwoot_staging;"
docker exec chatwoot-20x-postgres-1 psql -U postgres -c "CREATE DATABASE chatwoot_staging;"
docker-compose -f docker-compose.staging.yaml restart rails-staging
```

### **PRODUÇÃO (K8s 30080 / HTTPS):**

```bash
# Ver status
kubectl get all -n chatwoot

# Ver logs
kubectl logs -f -n chatwoot -l app=chatwoot-web

# Atualizar versão
kubectl set image deployment/chatwoot-web \
  chatwoot=chatwoot-custom:v1.0.X -n chatwoot

# Rollback
kubectl rollout undo deployment/chatwoot-web -n chatwoot

# Escalar
kubectl scale deployment chatwoot-web --replicas=2 -n chatwoot

# Reiniciar
kubectl rollout restart deployment/chatwoot-web -n chatwoot
```

---

## 🔧 **Modificar Código e Promover:**

### **Exemplo: Adicionar Botão no Sidebar**

#### **Passo 1: Desenvolvimento (3334)**
```bash
cd /home/agents/chatwoot-20x

# Editar código
nano app/javascript/dashboard/components-next/sidebar/Sidebar.vue

# Compilar assets
pnpm vite build

# Reiniciar container
docker-compose -f docker-compose.dev.yaml restart rails

# Testar em: http://195.35.19.73:3334
```

#### **Passo 2: Staging (3333)**
```bash
# Não precisa mudar nada, usa mesmos volumes
# Testar em: http://195.35.19.73:3333
```

#### **Passo 3: Build para Produção**
```bash
# Build da imagem customizada
docker build -f Dockerfile.build \
  -t chatwoot-kanban-final:v1.0.9 .

# Importar para K3s
docker save chatwoot-kanban-final:v1.0.9 | \
  sudo k3s ctr images import -
```

#### **Passo 4: Deploy em Produção (K8s)**
```bash
# Atualizar deployment
kubectl set image deployment/chatwoot-web \
  chatwoot=chatwoot-kanban-final:v1.0.9 -n chatwoot

# Aguardar rollout
kubectl rollout status deployment/chatwoot-web -n chatwoot

# Verificar
curl https://agentesintegrados.com
```

---

## 🗄️ **Bancos de Dados:**

| Ambiente | Database | Onde |
|----------|----------|------|
| **Staging (3333)** | `chatwoot_staging` | PostgreSQL Docker (porta 5433) |
| **Prod (K8s)** | `chatwoot` | PostgreSQL K8s StatefulSet (interno) |

**Importante:** Staging (Docker) e Produção (K8s) usam bancos de dados completamente separados!

---

## 📊 **Comparação dos Ambientes:**

| Aspecto | Staging (3333) | Prod (K8s) |
|---------|----------------|------------|
| **Tecnologia** | Docker | Kubernetes |
| **Assets Compilados** | ✅ Sim | ✅ Sim |
| **Database** | Separado (chatwoot_staging) | Separado (chatwoot) |
| **HTTPS** | ❌ | ✅ |
| **Auto-Recovery** | ⚠️ restart:always | ✅ K8s self-healing |
| **Escalabilidade** | ❌ | ✅ Horizontal scaling |
| **Load Balancing** | ❌ | ✅ Service automático |
| **Zero Downtime Updates** | ❌ | ✅ Rolling updates |
| **Uso Recomendado** | Dev/Testes/QA | Clientes |

---

---

## 🌐 **URLs de Acesso:**

| Ambiente | URL | SSL | Status |
|----------|-----|-----|--------|
| **Staging** | http://195.35.19.73:3333 | ❌ | ✅ 200 OK |
| **Prod HTTP** | http://195.35.19.73:30080 | ❌ | ✅ 200 OK |
| **Prod HTTPS** | https://agentesintegrados.com | ✅ | ✅ 200 OK |

---

## 💡 **Recomendação de Uso:**

### **Para Desenvolvimento e Testes:**
```
Use: http://195.35.19.73:3333 (Staging)
✅ Assets compilados
✅ Database separado (chatwoot_staging)
✅ Pode modificar código e testar
✅ Pode resetar banco sem afetar produção
```

### **Para Clientes:**
```
Use: https://agentesintegrados.com (Prod K8s)
✅ SSL válido
✅ Alta disponibilidade
✅ KanbanWoot integrado no sidebar
✅ Auto-recovery em caso de falhas
```

---

## 🎯 **Estratégia Final (LIMPA E EFICIENTE!):**

### **✅ Workflow Atual:**

```
Staging (Docker 3333)
    ↓
Desenvolve e testa mudanças
    ↓
Build imagem customizada
    ↓
Produção (K8s HTTPS)
    ↓
Clientes usam
```

**Perfeito!** 2 ambientes são suficientes e mantêm a infraestrutura mais limpa! ✅

---

## 📈 **Resumo: Arquitetura Enterprise-Grade!**

| Boa Prática | Evolution API | Chatwoot |
|-------------|---------------|----------|
| **Ambiente Dev/Staging** | ✅ Docker (8085) | ✅ Docker (3333) |
| **Ambiente Prod** | ✅ K8s (30085) | ✅ K8s (30080/HTTPS) |
| **Databases separados** | ✅ Sim | ✅ Sim |
| **Código versionado** | ✅ Git | ✅ Git |
| **Deploy automatizado** | ✅ Scripts | ✅ Scripts |
| **Rollback** | ✅ Possível | ✅ Possível |
| **SSL em Prod** | ⚠️ Não configurado | ✅ Let's Encrypt |
| **Total de Ambientes** | **2** | **2** (staging + prod) |

---

## 🚀 **Próximas Melhorias Sugeridas:**

### **Para Evolution API:**
1. ⭐ Configurar HTTPS (domínio ou Ingress)
2. ⭐ Criar script de promoção dev→prod
3. ⭐ Backup automatizado

### **Para Chatwoot:**
1. ⭐ Corrigir ambiente dev (3334) ou desabilitar
2. ⭐ Documentar processo de build customizado
3. ⭐ Backup automatizado do K8s

---

## ✅ **Conclusão:**

**SIM! Você já está seguindo as boas práticas!** 🎉

Ambos os projetos têm:
- ✅ Ambiente de desenvolvimento (Docker)
- ✅ Ambiente de produção (Kubernetes)
- ✅ Separação clara de responsabilidades
- ✅ Alta resiliência em produção

Isso é **arquitetura enterprise-grade**! 🚀

---

**Criado em:** 2025-10-30
**Ambientes ativos:** 4 (Chatwoot) + 2 (Evolution)
