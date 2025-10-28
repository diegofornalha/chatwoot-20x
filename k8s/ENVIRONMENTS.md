# Chatwoot Multi-Environment Kubernetes Setup

## 📋 Visão Geral

Este documento descreve o setup completo para gerenciar múltiplos ambientes do Chatwoot no Kubernetes, permitindo desenvolvimento seguro com ambientes isolados de Preview e Production.

## 🏗️ Arquitetura Multi-Environment

```
Kubernetes Cluster (195.35.19.73)
├── Namespace: chatwoot-preview
│   ├── PostgreSQL (dedicado)
│   ├── Redis (dedicado)
│   ├── Chatwoot Web (1 réplica)
│   ├── Chatwoot Worker (1 réplica)
│   └── Ingress: preview-chatwoot.195.35.19.73.nip.io
│
└── Namespace: chatwoot-prod
    ├── PostgreSQL (dedicado, HA)
    ├── Redis (dedicado, HA)
    ├── Chatwoot Web (3 réplicas, HPA)
    ├── Chatwoot Worker (2 réplicas, HPA)
    └── Ingress: chatwoot.yourdomain.com
```

## 🚀 Quick Start

### 1. Setup Inicial

```bash
# Criar namespaces e quotas
kubectl apply -f k8s/environments/namespaces.yaml

# Verificar namespaces criados
kubectl get namespaces | grep chatwoot
```

### 2. Deploy para Preview/Development

```bash
# Usando o script de deploy
cd /home/agents/chatwoot-20x
./scripts/deploy.sh preview deploy --tag feature-xyz

# Ou manualmente com kustomize
cd k8s/environments/preview
kubectl kustomize . | kubectl apply -f -

# Verificar status
kubectl get pods -n chatwoot-preview
kubectl get ingress -n chatwoot-preview
```

**Acesso Preview**:
- URL: https://preview-chatwoot.195.35.19.73.nip.io
- Basic Auth: preview / chatwoot123

### 3. Deploy para Production

```bash
# Usando o script de deploy
./scripts/deploy.sh production deploy --tag v4.7.0

# Ou manualmente com kustomize
cd k8s/environments/production
kubectl kustomize . | kubectl apply -f -

# Verificar status
kubectl get pods -n chatwoot-prod
kubectl get hpa -n chatwoot-prod
```

## 📁 Estrutura de Arquivos

```
k8s/
├── base/                          # Configurações base compartilhadas
│   ├── kustomization.yaml
│   ├── postgres-deployment.yaml
│   ├── redis-deployment.yaml
│   ├── chatwoot-deployment.yaml
│   ├── services.yaml
│   └── pvcs.yaml
│
├── environments/
│   ├── namespaces.yaml           # Namespaces e ResourceQuotas
│   │
│   ├── preview/                  # Ambiente Preview/Staging
│   │   ├── kustomization.yaml   # Configuração Kustomize
│   │   ├── configmap.yaml       # Variáveis de ambiente
│   │   ├── deployment-patch.yaml # Ajustes de recursos
│   │   └── ingress.yaml         # Roteamento com basic auth
│   │
│   └── production/               # Ambiente Production
│       ├── kustomization.yaml   # Configuração Kustomize
│       ├── configmap.yaml       # Variáveis de ambiente
│       ├── deployment-patch.yaml # Recursos aumentados
│       ├── ingress.yaml         # Roteamento com SSL
│       ├── hpa.yaml             # Auto-scaling
│       └── secrets.env          # Secrets (não commitado)
│
├── scripts/
│   └── deploy.sh                # Script de automação
│
└── .github/
    └── workflows/
        └── deploy.yaml          # CI/CD com GitHub Actions
```

## 🔧 Comandos do Script de Deploy

### Sintaxe Básica

```bash
./scripts/deploy.sh [ENVIRONMENT] [ACTION] [OPTIONS]
```

### Exemplos de Uso

```bash
# Deploy com tag específica
./scripts/deploy.sh preview deploy --tag feature-123
./scripts/deploy.sh production deploy --tag v4.7.0

# Deploy sem build (usa imagem existente)
./scripts/deploy.sh preview deploy --no-build

# Dry-run (mostra o que seria aplicado)
./scripts/deploy.sh production deploy --dry-run

# Ver status dos ambientes
./scripts/deploy.sh preview status
./scripts/deploy.sh production status

# Ver logs em tempo real
./scripts/deploy.sh preview logs
./scripts/deploy.sh production logs

# Fazer rollback
./scripts/deploy.sh production rollback

# Abrir shell em pod
./scripts/deploy.sh preview shell
```

## 🔐 Gerenciamento de Secrets

### Preview Environment

Secrets são gerados automaticamente (desenvolvimento):

```yaml
# k8s/environments/preview/kustomization.yaml
secretGenerator:
  - name: chatwoot-secrets
    literals:
      - SECRET_KEY_BASE=preview-secret-key-change-this
      - POSTGRES_PASSWORD=preview-password-change-this
```

### Production Environment

Criar arquivo `secrets.env` (NÃO COMMITAR):

```bash
# k8s/environments/production/secrets.env
SECRET_KEY_BASE=$(openssl rand -hex 64)
POSTGRES_PASSWORD=$(openssl rand -base64 32)
REDIS_PASSWORD=$(openssl rand -base64 32)
OPENAI_API_KEY=sk-...
ANTHROPIC_API_KEY=sk-ant-...
SENTRY_DSN=https://...@sentry.io/...
SMTP_PASSWORD=your-smtp-password
AWS_ACCESS_KEY_ID=AKIA...
AWS_SECRET_ACCESS_KEY=...
```

Aplicar secrets:

```bash
kubectl create secret generic chatwoot-secrets \
  --from-env-file=k8s/environments/production/secrets.env \
  -n chatwoot-prod --dry-run=client -o yaml | kubectl apply -f -
```

## 🔄 Fluxo de Desenvolvimento

### 1. Desenvolvimento Local

```bash
# Branch feature
git checkout -b feature/new-feature

# Fazer mudanças
vim app/controllers/...

# Testar localmente
make run

# Commit
git add .
git commit -m "feat: add new feature"
git push origin feature/new-feature
```

### 2. Deploy para Preview

```bash
# Build e deploy automático
./scripts/deploy.sh preview deploy --tag feature-new-feature

# Ou via PR (GitHub Actions faz automaticamente)
# Criar PR → Deploy automático para preview
```

### 3. Testes em Preview

```bash
# Acessar preview
open https://preview-chatwoot.195.35.19.73.nip.io

# Monitorar logs
./scripts/deploy.sh preview logs

# Verificar métricas
kubectl top pods -n chatwoot-preview
```

### 4. Deploy para Production

```bash
# Após aprovação, criar tag
git tag v4.7.1
git push origin v4.7.1

# GitHub Actions faz deploy automático
# Ou manual:
./scripts/deploy.sh production deploy --tag v4.7.1
```

## 📊 Monitoramento e Observabilidade

### Health Checks

```bash
# Preview
curl -u preview:chatwoot123 \
  https://preview-chatwoot.195.35.19.73.nip.io/health_check

# Production
curl https://chatwoot.yourdomain.com/health_check
```

### Métricas de Recursos

```bash
# Ver uso de CPU e memória
kubectl top pods -n chatwoot-preview
kubectl top pods -n chatwoot-prod

# Ver status do HPA (auto-scaling)
kubectl get hpa -n chatwoot-prod -w
```

### Logs Centralizados

```bash
# Logs de todos os pods em um namespace
kubectl logs -n chatwoot-preview -l app=chatwoot --tail=100 -f

# Logs específicos
kubectl logs -n chatwoot-prod deployment/chatwoot-web -f
kubectl logs -n chatwoot-prod deployment/chatwoot-worker -f
```

### Eventos do Kubernetes

```bash
# Ver eventos recentes
kubectl get events -n chatwoot-preview --sort-by='.lastTimestamp'
kubectl get events -n chatwoot-prod --sort-by='.lastTimestamp'
```

## 📈 Scaling

### Manual Scaling

```bash
# Scale up preview (temporário para testes)
kubectl scale deployment/chatwoot-web --replicas=3 -n chatwoot-preview

# Scale production
kubectl scale deployment/chatwoot-web --replicas=5 -n chatwoot-prod
kubectl scale deployment/chatwoot-worker --replicas=4 -n chatwoot-prod
```

### Auto Scaling (Production)

O HPA está configurado para:
- **Web**: 3-10 réplicas (CPU 70%, Memory 80%)
- **Worker**: 2-6 réplicas (CPU 75%, Memory 85%)

```bash
# Ver status do auto-scaling
kubectl get hpa -n chatwoot-prod

# Editar políticas
kubectl edit hpa chatwoot-web-hpa -n chatwoot-prod
```

## 🔄 Rollback e Recovery

### Rollback Rápido

```bash
# Rollback imediato
./scripts/deploy.sh production rollback

# Ou manualmente
kubectl rollout undo deployment/chatwoot-web -n chatwoot-prod
kubectl rollout undo deployment/chatwoot-worker -n chatwoot-prod
```

### Rollback para Versão Específica

```bash
# Ver histórico
kubectl rollout history deployment/chatwoot-web -n chatwoot-prod

# Rollback para revisão específica
kubectl rollout undo deployment/chatwoot-web --to-revision=5 -n chatwoot-prod
```

### Disaster Recovery

```bash
# Backup do banco
POD=$(kubectl get pods -n chatwoot-prod -l app=postgres -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n chatwoot-prod $POD -- \
  pg_dump -U postgres chatwoot_production > backup_$(date +%Y%m%d).sql

# Restaurar banco
kubectl exec -i -n chatwoot-prod $POD -- \
  psql -U postgres chatwoot_production < backup_20240101.sql
```

## 🎯 CI/CD com GitHub Actions

### Setup GitHub Secrets

```bash
# Obter kubeconfig
kubectl config view --raw > kubeconfig.yaml

# Codificar para base64
cat kubeconfig.yaml | base64 -w0 > kubeconfig.b64

# Adicionar no GitHub:
# Settings → Secrets → Actions
# KUBECONFIG_PREVIEW (conteúdo de kubeconfig.b64)
# KUBECONFIG_PROD (conteúdo de kubeconfig.b64)
```

### Fluxo Automático

1. **Pull Request** → Deploy para Preview
2. **Merge em develop** → Update Preview
3. **Tag v*** → Deploy para Production

### Verificar Pipelines

```bash
# GitHub CLI
gh workflow view deploy

# Ver runs
gh run list --workflow=deploy.yaml
```

## 🐛 Troubleshooting

### Pod não Inicia

```bash
# Describe pod
kubectl describe pod <pod-name> -n chatwoot-preview

# Ver logs de init containers
kubectl logs <pod-name> -c init-migrate -n chatwoot-preview

# Verificar recursos
kubectl top nodes
kubectl describe node
```

### Problemas de Conectividade

```bash
# Testar DNS interno
kubectl run -it --rm debug --image=busybox --restart=Never -n chatwoot-preview -- sh
> nslookup chatwoot-postgres
> nc -zv chatwoot-redis 6379
> wget -O- http://chatwoot-web:3000/health_check
```

### Problemas de Migração

```bash
# Executar migração manual
POD=$(kubectl get pods -n chatwoot-preview -l app=chatwoot-web -o jsonpath='{.items[0].metadata.name}')
kubectl exec -it -n chatwoot-preview $POD -- bundle exec rails db:migrate
```

### Reset Completo

```bash
# Remover ambiente
kubectl delete namespace chatwoot-preview

# Recriar
kubectl apply -f k8s/environments/namespaces.yaml
./scripts/deploy.sh preview deploy
```

## 📝 Checklist de Deploy

### Preview/Development
- [ ] Código testado localmente
- [ ] Testes unitários passando
- [ ] Linters sem erros
- [ ] PR criado e revisado
- [ ] Deploy para preview successful
- [ ] Smoke tests em preview
- [ ] Logs sem erros por 30min

### Production
- [ ] Preview estável por 24h+
- [ ] Aprovação do time
- [ ] Backup do banco realizado
- [ ] Tag semântica criada (vX.Y.Z)
- [ ] Changelog atualizado
- [ ] Deploy para production
- [ ] Health checks OK
- [ ] Monitoramento por 2h
- [ ] Comunicação ao time

## 🔗 URLs e Acessos

### Preview Environment
- **URL**: https://preview-chatwoot.195.35.19.73.nip.io
- **Basic Auth**: preview / chatwoot123
- **Purpose**: Testes, QA, demos

### Production Environment
- **URL**: https://chatwoot.yourdomain.com
- **SSL**: Let's Encrypt (automático)
- **Purpose**: Ambiente de produção

### Kubernetes Dashboard
- **URL**: https://195.35.19.73:8443
- **Token**: `cat /home/agents/dashboard-token.txt`

## 📚 Documentação Adicional

- **Chatwoot Docs**: https://www.chatwoot.com/docs
- **Kubernetes**: https://kubernetes.io/docs
- **Kustomize**: https://kustomize.io
- **GitHub Actions**: https://docs.github.com/actions

## 💡 Dicas e Boas Práticas

1. **Sempre teste em Preview primeiro** - Nunca faça deploy direto em produção
2. **Use tags semânticas** - v1.2.3 para produção, feature-* para preview
3. **Monitore após deploy** - Fique atento aos logs por pelo menos 1h
4. **Documente mudanças** - Mantenha o CHANGELOG atualizado
5. **Backup antes de updates grandes** - Especialmente migrações de banco
6. **Use secrets externos** - Nunca commite secrets no Git
7. **Configure alertas** - Use Prometheus/Grafana para produção
8. **Teste performance** - Use ferramentas como k6 ou Apache Bench