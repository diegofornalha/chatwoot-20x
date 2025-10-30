# Integração do Disparador no Chatwoot

Documentação da integração do sistema Disparador como item nativo no menu lateral do Chatwoot.

## 📋 Resumo

### O que foi feito:
- Adicionado **Disparador** como item dedicado no menu lateral do Chatwoot
- Integrado via **iframe** com proxy reverso HTTPS
- URL do Disparador: `https://disparador.agentesintegrados.com/connect`
- Compilação completa de assets JavaScript/Vue

### URLs Finais:
- **Página Chatwoot**: `https://agentesintegrados.com/app/accounts/1/disparador`
- **Iframe (proxy)**: `https://agentesintegrados.com/disparador/connect`
- **Disparador externo**: `https://disparador.agentesintegrados.com/connect`

---

## 🏗️ Arquitetura da Solução

```
┌─────────────────────────────────────────────────────────┐
│  Chatwoot (https://agentesintegrados.com)              │
│                                                         │
│  ┌─────────┬──────────────────────────────────┐       │
│  │ Sidebar │  /app/accounts/1/disparador      │       │
│  │         │                                   │       │
│  │ • Inbox │  ┌──────────────────────────┐    │       │
│  │ • Conv. │  │ <iframe>                 │    │       │
│  │ • Cont. │  │   src="/disparador/      │    │       │
│  │ • Kanban│  │         connect"         │    │       │
│  │ • Dispar│  │                          │    │       │
│  │ • Repor.│  └──────────────────────────┘    │       │
│  └─────────┴──────────────────────────────────┘       │
└─────────────────────────────────────────────────────────┘
                          │
                          │ Proxy Reverso (Traefik)
                          ▼
┌─────────────────────────────────────────────────────────┐
│  Disparador (ExternalName Service)                     │
│  https://disparador.agentesintegrados.com              │
└─────────────────────────────────────────────────────────┘
```

---

## 📝 Arquivos Criados/Modificados

### Arquivos Criados:

1. **`/app/javascript/dashboard/routes/dashboard/disparador/DisparadorView.vue`**
   - Componente Vue 3 com Composition API
   - Iframe com estados de loading e erro
   - Tratamento de timeout (10 segundos)

2. **`/app/javascript/dashboard/routes/dashboard/disparador/disparador.routes.js`**
   - Rota: `/app/accounts/:accountId/disparador`
   - Nome: `disparador_connect`
   - Permissões: administrator, agent, custom_role

3. **`/home/agents/chatwoot-k8s/disparador-endpoints.yaml`**
   - Service tipo ExternalName
   - Aponta para: `disparador.agentesintegrados.com:443`

4. **`/home/agents/chatwoot-20x/deploy-disparador.sh`**
   - Script de build e deploy automatizado

### Arquivos Modificados:

1. **`/app/javascript/dashboard/routes/dashboard/dashboard.routes.js`**
   ```javascript
   import { routes as disparadorRoutes } from './disparador/disparador.routes';

   children: [
     ...disparadorRoutes,  // ← ADICIONADO
   ]
   ```

2. **`/app/javascript/dashboard/components-next/sidebar/Sidebar.vue`**
   ```javascript
   {
     name: 'Disparador',
     label: 'Disparador',
     icon: 'i-lucide-send',
     to: accountScopedRoute('disparador_connect'),
     activeOn: ['disparador_connect'],
   }
   ```

---

## 🔧 Configuração Kubernetes

### Service (ExternalName)

```yaml
---
apiVersion: v1
kind: Service
metadata:
  name: disparador-external
  namespace: chatwoot
spec:
  type: ExternalName
  externalName: disparador.agentesintegrados.com
  ports:
  - port: 443
    targetPort: 443
    protocol: TCP
    name: https
```

### Ingress Path

```bash
kubectl patch ingress agentesintegrados -n chatwoot --type='json' -p='[
  {
    "op": "add",
    "path": "/spec/rules/0/http/paths/1",
    "value": {
      "path": "/disparador",
      "pathType": "Prefix",
      "backend": {
        "service": {
          "name": "disparador-external",
          "port": {"number": 443}
        }
      }
    }
  }
]'
```

---

## 🎨 Componente Vue - DisparadorView.vue

```vue
<script setup>
import { computed, ref, onMounted } from 'vue';
import { useRoute } from 'vue-router';

const route = useRoute();
const disparadorFrame = ref(null);
const isLoading = ref(true);
const hasError = ref(false);

// URL do Disparador via proxy HTTPS
const disparadorUrl = computed(() => {
  const baseUrl = `${window.location.protocol}//${window.location.host}/disparador`;
  return `${baseUrl}/connect`;
});

const handleLoad = () => {
  isLoading.value = false;
  hasError.value = false;
};

const handleError = () => {
  isLoading.value = false;
  hasError.value = true;
};

onMounted(() => {
  setTimeout(() => {
    if (isLoading.value) {
      hasError.value = true;
      isLoading.value = false;
    }
  }, 10000);
});
</script>

<template>
  <div class="w-full h-full flex flex-col">
    <!-- Loading state -->
    <div v-if="isLoading" class="flex items-center justify-center w-full h-full">
      <div class="flex flex-col items-center gap-4">
        <div class="animate-spin i-lucide-loader-circle size-8 text-woot-500" />
        <p class="text-n-slate-11">Carregando Disparador...</p>
      </div>
    </div>

    <!-- Error state -->
    <div v-if="hasError" class="flex items-center justify-center w-full h-full">
      <div class="flex flex-col items-center gap-4 p-6 text-center">
        <div class="i-lucide-alert-circle size-12 text-red-500" />
        <h3 class="text-lg font-semibold text-n-slate-12">
          Erro ao carregar Disparador
        </h3>
        <p class="text-n-slate-11">
          Não foi possível carregar o Disparador. Por favor, tente novamente.
        </p>
        <button
          class="px-4 py-2 bg-woot-500 text-white rounded-md hover:bg-woot-600"
          @click="() => { isLoading = true; hasError = false; disparadorFrame.src = disparadorUrl; }"
        >
          Tentar novamente
        </button>
      </div>
    </div>

    <!-- Iframe -->
    <iframe
      v-show="!isLoading && !hasError"
      ref="disparadorFrame"
      :src="disparadorUrl"
      class="w-full h-full border-0"
      allow="fullscreen"
      sandbox="allow-same-origin allow-scripts allow-popups allow-forms allow-modals"
      @load="handleLoad"
      @error="handleError"
    />
  </div>
</template>
```

---

## 🚀 Deploy

### Build e Deploy Automático

```bash
cd /home/agents/chatwoot-20x
./deploy-disparador.sh
```

### Build Manual

```bash
# 1. Build da imagem
docker build -f Dockerfile.build -t chatwoot-disparador:v1.0.0 .

# 2. Importar para K3s
docker save chatwoot-disparador:v1.0.0 | sudo k3s ctr images import -

# 3. Atualizar deployment
kubectl set image deployment/chatwoot-web chatwoot=chatwoot-disparador:v1.0.0 -n chatwoot

# 4. Aguardar rollout
kubectl rollout status deployment/chatwoot-web -n chatwoot
```

---

## ✅ Verificação

### Comandos de Verificação

```bash
# Verificar pods
kubectl get pods -n chatwoot -l app=chatwoot-web

# Verificar service do Disparador
kubectl get svc disparador-external -n chatwoot

# Verificar paths no Ingress
kubectl get ingress agentesintegrados -n chatwoot -o jsonpath='{.spec.rules[0].http.paths[*].path}'

# Ver logs
kubectl logs -n chatwoot -l app=chatwoot-web --tail=50
```

### Checklist de Testes

- [ ] Acessar https://agentesintegrados.com
- [ ] Fazer login no Chatwoot
- [ ] Verificar menu lateral (deve mostrar "Disparador")
- [ ] Clicar em "Disparador"
- [ ] Verificar se o iframe carrega corretamente
- [ ] Testar funcionalidades dentro do Disparador
- [ ] Fazer hard refresh (Ctrl+Shift+R) se necessário

---

## 🎯 Diferenças em relação ao KanbanWoot

### KanbanWoot (Service HTTP interno)
- Service: `ClusterIP` apontando para IP interno
- Porta: 80 (HTTP)
- Path rewrite necessário
- Paths adicionais: `/static`, `/.env.js`

### Disparador (Service HTTPS externo)
- Service: `ExternalName` apontando para domínio externo
- Porta: 443 (HTTPS)
- Sem path rewrite
- Path único: `/disparador`

---

## 🔒 Segurança

### Sandbox do iframe

```html
<iframe
  sandbox="allow-same-origin allow-scripts allow-popups allow-forms allow-modals"
/>
```

**Permissões:**
- `allow-same-origin`: Comunicação com origem
- `allow-scripts`: Execução de JavaScript
- `allow-popups`: Abrir janelas popup
- `allow-forms`: Envio de formulários
- `allow-modals`: Abrir modais

---

## 📊 Versão Final

- **Imagem Docker**: `chatwoot-disparador:v1.0.0`
- **Data do Deploy**: 30/10/2025
- **Versão Chatwoot**: v4.7.0
- **Assets**: Compilados com Vite
- **HTTPS**: Funcionando via proxy reverso
- **Layout**: Respeitando sidebar de 200px

---

## 🔧 Comandos Úteis

### Kubernetes

```bash
# Rollback
kubectl rollout undo deployment/chatwoot-web -n chatwoot

# Ver histórico de deploys
kubectl rollout history deployment/chatwoot-web -n chatwoot

# Editar Ingress
kubectl edit ingress agentesintegrados -n chatwoot

# Descrever service
kubectl describe svc disparador-external -n chatwoot
```

### Docker

```bash
# Listar imagens
docker images | grep chatwoot

# Remover imagens antigas
docker image prune -a

# Ver logs de build
tail -f /tmp/docker-build-disparador.log
```

---

## 📚 Recursos Relacionados

- **Documentação KanbanWoot**: `INTEGRACAO_KANBANWOOT.md`
- **Dockerfile**: `Dockerfile.build`
- **Script de deploy**: `deploy-disparador.sh`
- **Configuração K8s**: `/home/agents/chatwoot-k8s/`

---

## 🎉 Funcionalidades Disponíveis no Menu

Após este deploy, o menu lateral do Chatwoot contém:

1. **Inbox** - Caixa de entrada
2. **Conversations** - Conversas
3. **Contacts** - Contatos
4. **Kanban Board** - Gerenciamento Kanban
5. **Disparador** ← NOVO
6. **Reports** - Relatórios
7. **Portals** - Central de ajuda
8. **Settings** - Configurações

---

**Criado em**: 30/10/2025
**Autor**: Claude Code
**Versão do Chatwoot**: v4.7.0
**Versão da Imagem**: chatwoot-disparador:v1.0.0
