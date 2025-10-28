# Chatwoot no Kubernetes

Este diretório contém os manifestos Kubernetes para fazer o deploy do Chatwoot em seu cluster K3s.

## Pré-requisitos

- Kubernetes/K3s instalado e funcionando
- kubectl configurado
- Pelo menos 4GB de RAM disponível no cluster
- 30GB de espaço em disco disponível

## Estrutura dos Arquivos

```
k8s/
├── 01-namespace.yaml        # Namespace chatwoot
├── 02-secrets.yaml         # Secrets (senhas, chaves)
├── 03-configmap.yaml       # Configurações do ambiente
├── 04-postgres.yaml        # PostgreSQL com pgvector
├── 05-redis.yaml          # Redis para cache e Sidekiq
├── 06-chatwoot.yaml       # App principal + Sidekiq
├── deploy.sh              # Script de deploy automatizado
├── cleanup.sh             # Script para remover o deploy
└── README.md              # Este arquivo
```

## Deploy Rápido

```bash
cd /home/agents/chatwoot-20x/k8s
./deploy.sh
```

O script irá:
1. Gerar automaticamente as chaves de segurança necessárias
2. Criar o namespace chatwoot
3. Fazer deploy do PostgreSQL e Redis
4. Aguardar os bancos de dados ficarem prontos
5. Fazer deploy do Chatwoot (Rails app + Sidekiq)
6. Executar as migrações do banco de dados
7. Disponibilizar o Chatwoot em http://195.35.19.73:30080

## Deploy Manual Passo a Passo

### 1. Gerar SECRET_KEY_BASE

```bash
# Gerar uma chave segura
SECRET_KEY=$(openssl rand -hex 64)

# Atualizar o arquivo de secrets
sed -i "s/replace_with_secure_hex_from_rake_secret_command/${SECRET_KEY}/" 02-secrets.yaml
```

### 2. Aplicar os manifestos em ordem

```bash
# Criar namespace
kubectl apply -f 01-namespace.yaml

# Aplicar secrets e configmap
kubectl apply -f 02-secrets.yaml
kubectl apply -f 03-configmap.yaml

# Deploy do PostgreSQL
kubectl apply -f 04-postgres.yaml
kubectl wait --for=condition=ready pod -l app=postgres -n chatwoot --timeout=300s

# Deploy do Redis
kubectl apply -f 05-redis.yaml
kubectl wait --for=condition=ready pod -l app=redis -n chatwoot --timeout=300s

# Deploy do Chatwoot
kubectl apply -f 06-chatwoot.yaml
kubectl wait --for=condition=ready pod -l app=chatwoot-web -n chatwoot --timeout=600s
```

## Acesso ao Chatwoot

Após o deploy, o Chatwoot estará disponível em:
- **URL**: http://195.35.19.73:30080
- **Porta**: 30080 (NodePort)

### Criar o primeiro usuário administrador

1. Acesse http://195.35.19.73:30080
2. Clique em "Sign up" para criar uma nova conta
3. Preencha os dados e crie sua organização
4. O primeiro usuário criado será automaticamente administrador

### Acessar o console Rails (para tarefas administrativas)

```bash
# Obter o nome do pod
POD=$(kubectl get pods -n chatwoot -l app=chatwoot-web -o jsonpath='{.items[0].metadata.name}')

# Acessar o console
kubectl exec -it -n chatwoot $POD -- bundle exec rails console
```

## Monitoramento

### Ver status dos pods

```bash
kubectl get pods -n chatwoot
```

### Ver logs

```bash
# Logs do Chatwoot
kubectl logs -n chatwoot -l app=chatwoot-web -f

# Logs do Sidekiq (processamento em background)
kubectl logs -n chatwoot -l app=chatwoot-sidekiq -f

# Logs do PostgreSQL
kubectl logs -n chatwoot -l app=postgres -f

# Logs do Redis
kubectl logs -n chatwoot -l app=redis -f
```

### Verificar recursos

```bash
# Ver uso de CPU e memória
kubectl top pods -n chatwoot

# Ver PVCs (volumes)
kubectl get pvc -n chatwoot

# Ver serviços
kubectl get svc -n chatwoot
```

## Configurações

### Variáveis de Ambiente

As principais configurações estão em `03-configmap.yaml`:

- `FRONTEND_URL`: URL de acesso ao Chatwoot
- `ENABLE_ACCOUNT_SIGNUP`: Permitir criação de novas contas
- `RAILS_MAX_THREADS`: Número de threads do Puma

### Secrets

Senhas e chaves sensíveis estão em `02-secrets.yaml`:

- `SECRET_KEY_BASE`: Chave para cookies seguros (gerada automaticamente)
- `POSTGRES_PASSWORD`: Senha do PostgreSQL
- `REDIS_PASSWORD`: Senha do Redis
- `ACTIVE_RECORD_ENCRYPTION_*`: Chaves para criptografia (para 2FA)

### Recursos

Os limites de recursos estão definidos em cada deployment:

- **Chatwoot Web**: 1-2GB RAM, 0.5-1 CPU
- **Sidekiq**: 512MB-1GB RAM, 0.25-0.5 CPU
- **PostgreSQL**: 512MB-1GB RAM, 0.25-0.5 CPU
- **Redis**: 256-512MB RAM, 0.1-0.2 CPU

Ajuste conforme necessário para seu ambiente.

## Backup

### Backup do PostgreSQL

```bash
# Fazer backup
POD=$(kubectl get pods -n chatwoot -l app=postgres -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n chatwoot $POD -- pg_dump -U postgres chatwoot_production > backup.sql

# Restaurar backup
kubectl exec -i -n chatwoot $POD -- psql -U postgres chatwoot_production < backup.sql
```

### Backup dos uploads

```bash
# Fazer backup dos arquivos
POD=$(kubectl get pods -n chatwoot -l app=chatwoot-web -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n chatwoot $POD -- tar czf - /app/storage /app/public/uploads > uploads_backup.tar.gz
```

## Atualização

Para atualizar o Chatwoot para uma nova versão:

1. Edite `06-chatwoot.yaml` e altere a tag da imagem
2. Aplique as mudanças:

```bash
kubectl apply -f 06-chatwoot.yaml
```

O Kubernetes fará um rolling update automaticamente.

## Limpeza

Para remover completamente o Chatwoot do cluster:

```bash
./cleanup.sh
```

Ou manualmente:

```bash
kubectl delete -f 06-chatwoot.yaml
kubectl delete -f 05-redis.yaml
kubectl delete -f 04-postgres.yaml
kubectl delete -f 03-configmap.yaml
kubectl delete -f 02-secrets.yaml
kubectl delete namespace chatwoot  # Remove tudo, incluindo dados
```

⚠️ **ATENÇÃO**: Isso removerá todos os dados! Faça backup antes.

## Troubleshooting

### Pod não inicia

```bash
# Ver detalhes do pod
kubectl describe pod <pod-name> -n chatwoot

# Ver eventos
kubectl get events -n chatwoot --sort-by='.lastTimestamp'
```

### Erro de migração do banco

```bash
# Executar migrações manualmente
POD=$(kubectl get pods -n chatwoot -l app=chatwoot-web -o jsonpath='{.items[0].metadata.name}')
kubectl exec -it -n chatwoot $POD -- bundle exec rails db:chatwoot_prepare
```

### Problemas de conectividade

```bash
# Verificar se o serviço está respondendo
curl http://195.35.19.73:30080/health_check

# Verificar conectividade do pod
kubectl exec -it -n chatwoot <pod-name> -- curl localhost:3000/health_check
```

### Limpar e reiniciar

Se houver problemas persistentes:

```bash
# Limpar tudo
./cleanup.sh

# Aguardar alguns segundos
sleep 10

# Fazer deploy novamente
./deploy.sh
```

## Suporte

Para mais informações sobre o Chatwoot:
- Documentação: https://www.chatwoot.com/docs
- GitHub: https://github.com/chatwoot/chatwoot
- Community: https://www.chatwoot.com/community

## Notas

- Este setup usa NodePort para simplicidade. Para produção, considere usar um Ingress Controller
- Os dados são persistidos em PVCs usando o storage class `local-path` do K3s
- As senhas padrão devem ser alteradas para ambientes de produção
- Configure SMTP adequadamente para envio de emails