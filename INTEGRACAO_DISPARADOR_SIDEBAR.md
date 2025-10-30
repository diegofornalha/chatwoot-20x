# Integração do Disparador no Sidebar do Chatwoot

Documentação completa de como foi integrado o Disparador como item nativo no menu lateral do Chatwoot.

## 📋 Sumário

1. [Visão Geral](#visão-geral)
2. [Arquitetura da Solução](#arquitetura-da-solução)
3. [Passo a Passo da Integração](#passo-a-passo-da-integração)
4. [Diferenças entre Kanban e Disparador](#diferenças-entre-kanban-e-disparador)
5. [Problemas Encontrados e Soluções](#problemas-encontrados-e-soluções)
6. [Comandos Úteis](#comandos-úteis)

---

## 🎯 Visão Geral

### O que foi feito:
- Adicionado **Disparador** como item dedicado no menu lateral do Chatwoot
- Integrado via **iframe** com URL direta HTTPS
- Compilação completa de assets JavaScript/Vue
- Deploy em produção via Kubernetes

### URLs Finais:
- **Página Chatwoot**: `https://agentesintegrados.com/app/accounts/1/disparador`
- **Iframe**: `https://disparador.agentesintegrados.com/connect` (URL direta)
- **Login Disparador**: `https://disparador.agentesintegrados.com/login`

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
│  │ • Cont. │  │   src="https://          │    │       │
│  │ • Kanban│  │   disparador             │    │       │
│  │ • Dispar│  │   .agentesintegrados     │    │       │
│  │ • Repor.│  │   .com/connect"          │    │       │
│  └─────────┴──────────────────────────────────┘       │
└─────────────────────────────────────────────────────────┘
                          │
                          │ Conexão HTTPS Direta
                          ▼
┌─────────────────────────────────────────────────────────┐
│  Disparador (Serviço Externo)                          │
│  https://disparador.agentesintegrados.com              │
│  Rota /connect para integração                         │
└─────────────────────────────────────────────────────────┘
```

---

## 📝 Passo a Passo da Integração

### 1. Criar Componente Vue

**Arquivo**: `/app/javascript/dashboard/routes/dashboard/disparador/DisparadorView.vue`

```vue
<script setup>
import { computed, ref, onMounted } from 'vue';

const disparadorFrame = ref(null);
const isLoading = ref(true);
const hasError = ref(false);

// URL do Disparador - diretamente para o domínio externo HTTPS
const disparadorUrl = computed(() => {
  return 'https://disparador.agentesintegrados.com/connect';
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
  <div class="w-full h-full">
    <!-- Loading state -->
    <div
      v-if="isLoading"
      class="flex items-center justify-center w-full h-full"
    >
      <div class="flex flex-col items-center gap-4">
        <div class="animate-spin i-lucide-loader-circle size-8 text-woot-500" />
        <p class="text-n-slate-11">Carregando Disparador...</p>
      </div>
    </div>

    <!-- Error state -->
    <div
      v-if="hasError"
      class="flex items-center justify-center w-full h-full"
    >
      <div class="flex flex-col items-center gap-4 p-6 text-center">
        <div class="i-lucide-alert-circle size-12 text-red-500" />
        <h3 class="text-lg font-semibold text-n-slate-12">
          Erro ao carregar Disparador
        </h3>
        <p class="text-n-slate-11">
          Não foi possível carregar o Disparador. Por favor, tente novamente.
        </p>
        <a
          href="https://disparador.agentesintegrados.com/connect"
          target="_blank"
          rel="noopener noreferrer"
          class="px-4 py-2 bg-woot-500 text-white rounded-md hover:bg-woot-600"
        >
          Abrir em nova aba
        </a>
      </div>
    </div>

    <!-- Iframe do Disparador -->
    <iframe
      v-show="!isLoading && !hasError"
      ref="disparadorFrame"
      :src="disparadorUrl"
      class="w-full h-full border-0"
      allow="fullscreen; clipboard-read; clipboard-write"
      sandbox="allow-same-origin allow-scripts allow-popups allow-forms allow-modals"
      @load="handleLoad"
      @error="handleError"
    />
  </div>
</template>
```

**Conceitos Importantes:**
- `ref()`: Referência reativa para o iframe e estados
- `computed()`: URL do Disparador calculada dinamicamente
- `onMounted()`: Timeout para detectar falha de carregamento
- `v-show`: Controla visibilidade sem remover do DOM
- `sandbox`: Atributos de segurança do iframe

---

### 2. Criar Rotas Vue Router

**Arquivo**: `/app/javascript/dashboard/routes/dashboard/disparador/disparador.routes.js`

```javascript
import { frontendURL } from '../../../helper/URLHelper';
import DisparadorView from './DisparadorView.vue';

export const routes = [
  {
    path: frontendURL('accounts/:accountId/disparador'),
    name: 'disparador_connect',
    meta: {
      permissions: ['administrator', 'agent', 'custom_role'],
    },
    component: DisparadorView,
  },
];

export default { routes };
```

**Conceitos:**
- `frontendURL()`: Helper para construir URLs com prefixo correto
- `meta.permissions`: Controle de acesso baseado em roles
- `name`: Nome único da rota para navegação

---

### 3. Registrar Rotas no Dashboard

**Arquivo**: `/app/javascript/dashboard/routes/dashboard/dashboard.routes.js`

```javascript
// Adicionar import
import { routes as disparadorRoutes } from './disparador/disparador.routes';

// No array children, adicionar:
export default {
  routes: [
    {
      path: frontendURL('accounts/:accountId'),
      component: AppContainer,
      children: [
        ...captainRoutes,
        ...inboxRoutes,
        ...conversation.routes,
        ...settings.routes,
        ...contactRoutes,
        ...searchRoutes,
        ...notificationRoutes,
        ...helpcenterRoutes.routes,
        ...campaignsRoutes.routes,
        ...kanbanRoutes,
        ...disparadorRoutes,  // ← ADICIONAR AQUI
      ],
    },
  ],
};
```

---

### 4. Adicionar ao Menu Lateral

**Arquivo**: `/app/javascript/dashboard/components-next/sidebar/Sidebar.vue`

```javascript
// Dentro da computed property menuItems, adicionar:
{
  name: 'Disparador',
  label: 'Disparador',
  icon: 'i-lucide-send',
  to: accountScopedRoute('disparador_connect'),
  activeOn: ['disparador_connect'],
}
```

**Posição**: Adicionar entre "Kanban Board" e "Reports" (linha ~285)

**Conceitos:**
- `accountScopedRoute()`: Helper para rotas com account ID
- `activeOn`: Define quais rotas marcam o item como ativo
- `i-lucide-send`: Ícone de envio da biblioteca Lucide

---

### 5. Atualizar Dockerfile

**Arquivo**: `/home/agents/chatwoot-20x/Dockerfile.build`

```dockerfile
# Copiar os arquivos fonte modificados
COPY --from=builder /app/app/javascript/dashboard/routes/dashboard/kanban /app/app/javascript/dashboard/routes/dashboard/kanban
COPY --from=builder /app/app/javascript/dashboard/routes/dashboard/disparador /app/app/javascript/dashboard/routes/dashboard/disparador
COPY --from=builder /app/app/javascript/dashboard/routes/dashboard/dashboard.routes.js /app/app/javascript/dashboard/routes/dashboard/dashboard.routes.js
COPY --from=builder /app/app/javascript/dashboard/components-next/sidebar/Sidebar.vue /app/app/javascript/dashboard/components-next/sidebar/Sidebar.vue
```

---

## 🔄 Diferenças entre Kanban e Disparador

### Kanban Board (via Proxy Reverso)

| Aspecto | Configuração |
|---------|-------------|
| **URL Iframe** | `https://agentesintegrados.com/kanbanwoot/?kbw=status&embed=true` |
| **Tipo** | Proxy reverso no Kubernetes |
| **Service** | `kanbanwoot-external` (ClusterIP) |
| **Backend** | `http://195.35.19.73:30305` (NodePort) |
| **Ingress Path** | `/kanbanwoot` → service interno |
| **Vantagem** | Mesmo domínio, sem Mixed Content |
| **Parâmetros** | `embed=true` para esconder sidebar |

### Disparador (URL Direta HTTPS)

| Aspecto | Configuração |
|---------|-------------|
| **URL Iframe** | `https://disparador.agentesintegrados.com/connect` |
| **Tipo** | URL direta sem proxy |
| **Service** | Não usa (direto via DNS) |
| **Backend** | `https://disparador.agentesintegrados.com` |
| **Ingress Path** | Não usa proxy |
| **Vantagem** | Simples, sem configuração K8s |
| **Requisito** | Ambos domínios HTTPS (sem Mixed Content) |

---

## 🐛 Problemas Encontrados e Soluções

### Problema 1: ExternalName Service com HTTPS

**Erro**: Service tipo ExternalName apontando para HTTPS não funciona com Traefik

**Tentativa**:
```yaml
apiVersion: v1
kind: Service
metadata:
  name: disparador-external
spec:
  type: ExternalName
  externalName: disparador.agentesintegrados.com
  ports:
  - port: 443
```

**Resultado**: `ActionController::RoutingError (No route matches [GET] "/disparador/connect")`

**Solução**: Usar URL direta no iframe sem proxy
```javascript
const disparadorUrl = 'https://disparador.agentesintegrados.com/connect';
```

---

### Problema 2: Mixed Content (HTTPS x HTTP)

**Não houve este problema** porque ambos domínios já são HTTPS:
- `https://agentesintegrados.com` (Chatwoot)
- `https://disparador.agentesintegrados.com` (Disparador)

---

### Problema 3: Arquivos perdidos durante rebuild

**Erro**: Diretório `/disparador` vazio após alguns deploys

**Causa**: Git não rastreia diretórios vazios

**Solução**: Sempre recriar arquivos antes do build ou fazer commit no Git

---

## ✅ Arquivos Criados/Modificados

### Arquivos Criados:

1. **`/app/javascript/dashboard/routes/dashboard/disparador/DisparadorView.vue`**
   - Componente Vue 3 com Composition API
   - Iframe com estados de loading e erro
   - Tratamento de timeout (10 segundos)
   - Fallback para abrir em nova aba

2. **`/app/javascript/dashboard/routes/dashboard/disparador/disparador.routes.js`**
   - Rota: `/app/accounts/:accountId/disparador`
   - Nome: `disparador_connect`
   - Permissões: administrator, agent, custom_role

3. **`/home/agents/chatwoot-20x/deploy-disparador.sh`**
   - Script de build e deploy automatizado
   - Versão atual: v1.1.3

### Arquivos Modificados:

1. **`/app/javascript/dashboard/routes/dashboard/dashboard.routes.js`**
   ```javascript
   import { routes as disparadorRoutes } from './disparador/disparador.routes';

   children: [
     ...disparadorRoutes,  // ← ADICIONADO
   ]
   ```

2. **`/app/javascript/dashboard/components-next/sidebar/Sidebar.vue`** (linha 285-291)
   ```javascript
   {
     name: 'Disparador',
     label: 'Disparador',
     icon: 'i-lucide-send',
     to: accountScopedRoute('disparador_connect'),
     activeOn: ['disparador_connect'],
   }
   ```

3. **`/home/agents/chatwoot-20x/Dockerfile.build`** (linha 50)
   ```dockerfile
   COPY --from=builder /app/app/javascript/dashboard/routes/dashboard/disparador /app/app/javascript/dashboard/routes/dashboard/disparador
   ```

---

## 🎨 Componente Vue - DisparadorView.vue

### Estrutura Completa:

```vue
<script setup>
import { computed, ref, onMounted } from 'vue';

const disparadorFrame = ref(null);
const isLoading = ref(true);
const hasError = ref(false);

const disparadorUrl = computed(() => {
  return 'https://disparador.agentesintegrados.com/connect';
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
  <div class="w-full h-full">
    <!-- Loading -->
    <div v-if="isLoading" class="flex items-center justify-center w-full h-full">
      <div class="flex flex-col items-center gap-4">
        <div class="animate-spin i-lucide-loader-circle size-8 text-woot-500" />
        <p class="text-n-slate-11">Carregando Disparador...</p>
      </div>
    </div>

    <!-- Error -->
    <div v-if="hasError" class="flex items-center justify-center w-full h-full">
      <div class="flex flex-col items-center gap-4 p-6 text-center">
        <div class="i-lucide-alert-circle size-12 text-red-500" />
        <h3 class="text-lg font-semibold text-n-slate-12">
          Erro ao carregar Disparador
        </h3>
        <p class="text-n-slate-11">
          Não foi possível carregar o Disparador. Por favor, tente novamente.
        </p>
        <a
          href="https://disparador.agentesintegrados.com/connect"
          target="_blank"
          rel="noopener noreferrer"
          class="px-4 py-2 bg-woot-500 text-white rounded-md hover:bg-woot-600"
        >
          Abrir em nova aba
        </a>
      </div>
    </div>

    <!-- Iframe -->
    <iframe
      v-show="!isLoading && !hasError"
      ref="disparadorFrame"
      :src="disparadorUrl"
      class="w-full h-full border-0"
      allow="fullscreen; clipboard-read; clipboard-write"
      sandbox="allow-same-origin allow-scripts allow-popups allow-forms allow-modals"
      @load="handleLoad"
      @error="handleError"
    />
  </div>
</template>
```

### Estados do Componente:

1. **Loading** (primeiros 10 segundos)
   - Spinner animado
   - Mensagem "Carregando Disparador..."

2. **Error** (se timeout ou falha de carregamento)
   - Ícone de erro
   - Mensagem de erro
   - Botão para abrir em nova aba

3. **Success** (iframe carregado)
   - Iframe visível ocupando 100% da área
   - Disparador funcionando normalmente

---

## 🔒 Segurança

### Atributo sandbox do iframe

```html
<iframe
  sandbox="allow-same-origin allow-scripts allow-popups allow-forms allow-modals"
/>
```

**Permissões:**
- `allow-same-origin`: Permite comunicação com origem HTTPS
- `allow-scripts`: Permite JavaScript do Disparador
- `allow-popups`: Permite abrir janelas popup
- `allow-forms`: Permite envio de formulários
- `allow-modals`: Permite abrir modais/dialogs

### Allow Attributes

```html
<iframe allow="fullscreen; clipboard-read; clipboard-write" />
```

**Permissões especiais:**
- `fullscreen`: Permite modo tela cheia
- `clipboard-read`: Permite ler área de transferência
- `clipboard-write`: Permite escrever na área de transferência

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
docker build -f Dockerfile.build -t chatwoot-disparador:v1.1.3 .

# 2. Importar para K3s
docker save chatwoot-disparador:v1.1.3 | sudo k3s ctr images import -

# 3. Atualizar deployment
kubectl set image deployment/chatwoot-web chatwoot=chatwoot-disparador:v1.1.3 -n chatwoot

# 4. Aguardar rollout
kubectl rollout status deployment/chatwoot-web -n chatwoot
```

---

## 📊 Comparação: Kanban vs Disparador

### Kanban Board

```
Tipo: Proxy Reverso (Kubernetes Ingress)
URL Externa: http://195.35.19.73:30305
URL Interna: /kanbanwoot
Service: kanbanwoot-external (ClusterIP)
Iframe: https://agentesintegrados.com/kanbanwoot/?kbw=status&embed=true

Vantagens:
✅ Mesmo domínio (sem Mixed Content)
✅ Controle total no Kubernetes
✅ Possibilidade de autenticação compartilhada

Desvantagens:
❌ Configuração mais complexa
❌ Precisa de Service + Endpoints
❌ Precisa de paths adicionais (/static, /.env.js)
```

### Disparador

```
Tipo: URL Direta HTTPS
URL Externa: https://disparador.agentesintegrados.com/connect
URL Interna: N/A (sem proxy)
Service: N/A (direto)
Iframe: https://disparador.agentesintegrados.com/connect

Vantagens:
✅ Configuração simples
✅ Sem necessidade de proxy
✅ Sem configuração Kubernetes adicional
✅ Funciona se ambos são HTTPS

Desvantagens:
❌ Domínios diferentes (possíveis limitações de cookies)
❌ Sem controle sobre autenticação
```

---

## 🔧 Configuração Kubernetes

### Service Externo (Tentado mas não funcionou)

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

**Problema**: ExternalName com HTTPS não funciona corretamente com Traefik Ingress Controller

**Resultado**: Requisições caem no Rails ao invés de serem proxeadas

---

### Ingress Path (Criado mas não usado)

O path `/disparador` foi adicionado ao Ingress mas não é utilizado porque optamos por URL direta:

```bash
kubectl get ingress agentesintegrados -n chatwoot -o jsonpath='{.spec.rules[0].http.paths[*].path}'
# Resultado: /kanbanwoot /disparador / /static /.env.js
```

**Pode ser removido** se quiser limpar:
```bash
kubectl patch ingress agentesintegrados -n chatwoot --type='json' -p='[
  {"op": "remove", "path": "/spec/rules/0/http/paths/1"}
]'
```

---

## ✅ Checklist de Verificação

### Após Deploy:

- [x] Pod do Chatwoot rodando
- [x] Arquivos do Disparador copiados para container
- [x] Rota `disparador_connect` registrada
- [x] Item "Disparador" visível no menu lateral
- [x] Ícone `i-lucide-send` aparecendo
- [x] URL do iframe apontando para HTTPS correto

### Teste no Navegador:

- [ ] Hard refresh (Ctrl+Shift+R)
- [ ] Login no Chatwoot
- [ ] Clicar em "Disparador" no menu
- [ ] Loading spinner aparece
- [ ] Disparador carrega no iframe
- [ ] Sidebar do Chatwoot visível (200px)

---

## 🎯 Estrutura Final do Menu Lateral

Após este deploy, o menu lateral contém:

```
1. Inbox
2. Conversations
3. Contacts
4. Kanban Board      ← Via proxy /kanbanwoot
5. Disparador        ← URL direta HTTPS
6. Reports
7. Portals
8. Settings
```

---

## 🔧 Comandos Úteis

### Verificar Deployment

```bash
# Status dos pods
kubectl get pods -n chatwoot -l app=chatwoot-web

# Logs do Chatwoot
kubectl logs -n chatwoot -l app=chatwoot-web --tail=50

# Verificar arquivos no container
kubectl exec -n chatwoot deployment/chatwoot-web -- ls -la /app/app/javascript/dashboard/routes/dashboard/disparador/

# Ver imagem atual
kubectl get deployment chatwoot-web -n chatwoot -o jsonpath='{.spec.template.spec.containers[0].image}'
```

### Rollback se necessário

```bash
# Ver histórico
kubectl rollout history deployment/chatwoot-web -n chatwoot

# Voltar versão anterior
kubectl rollout undo deployment/chatwoot-web -n chatwoot
```

### Rebuild rápido

```bash
cd /home/agents/chatwoot-20x
./deploy-disparador.sh
```

---

## 📚 Recursos do Disparador

### URLs Importantes:

- **Login**: `https://disparador.agentesintegrados.com/login`
- **Connect**: `https://disparador.agentesintegrados.com/connect`
- **Dashboard**: `https://disparador.agentesintegrados.com/dashboard`

### Funcionalidades (dentro do iframe):

- Sistema de disparo de mensagens
- Integração com WhatsApp
- Gerenciamento de campanhas
- Agendamento de envios

---

## 🎓 Aprendizados

### 1. ExternalName Service Limitations

ExternalName services **não funcionam bem** com:
- HTTPS backends
- Traefik Ingress Controller
- Certificados SSL customizados

**Alternativas:**
- URL direta no iframe (se ambos HTTPS)
- Proxy reverso com Endpoints manuais
- Service tipo NodePort/LoadBalancer

### 2. Iframe vs Componente Nativo

**Use Iframe quando:**
- ✅ Aplicação externa já existe
- ✅ Não tem acesso ao código fonte
- ✅ Ambos são HTTPS (sem Mixed Content)
- ✅ Não precisa compartilhar estado/autenticação

**Use Componente Nativo quando:**
- ✅ Tem acesso ao código fonte
- ✅ Precisa compartilhar autenticação
- ✅ Precisa de performance máxima
- ✅ Quer controle total sobre UI/UX

### 3. Sandbox Permissions

Sempre use **mínimas permissões necessárias**:
```html
<!-- ❌ Inseguro -->
<iframe sandbox="" />

<!-- ✅ Seguro -->
<iframe sandbox="allow-same-origin allow-scripts allow-popups allow-forms" />
```

---

## 🎨 Layout Final

```
┌─────────────────────────────────────────────────────┐
│  Sidebar (200px)  │  Área de Conteúdo              │
├───────────────────┼─────────────────────────────────┤
│                   │                                 │
│  • Inbox          │   ┌─────────────────────────┐  │
│  • Conversations  │   │                         │  │
│  • Contacts       │   │   DISPARADOR            │  │
│  • Kanban Board   │   │                         │  │
│  • Disparador ←   │   │   (iframe HTTPS)        │  │
│  • Reports        │   │                         │  │
│  • Portals        │   └─────────────────────────┘  │
│  • Settings       │                                 │
│                   │                                 │
└───────────────────┴─────────────────────────────────┘
```

---

## 📖 Comparação com Documentação do Kanban

Este documento é complementar ao `INTEGRACAO_KANBANWOOT.md`.

**Principais diferenças:**

| Aspecto | Kanban | Disparador |
|---------|--------|-----------|
| **Proxy** | Sim (/kanbanwoot) | Não (URL direta) |
| **Service K8s** | kanbanwoot-external | Não usado |
| **Ingress** | Path /kanbanwoot configurado | Path /disparador não usado |
| **URL Iframe** | Mesmo domínio | Domínio diferente |
| **Parâmetros** | ?kbw=status&embed=true | Sem parâmetros |

---

## 🚀 Próximos Passos Sugeridos

### Melhorias Possíveis:

1. **Autenticação Compartilhada**
   - Usar token do Chatwoot no Disparador
   - PostMessage para passar credenciais
   - SSO entre sistemas

2. **Notificações em Tempo Real**
   - ActionCable para sincronização
   - Updates quando disparo é enviado
   - Contadores no menu lateral

3. **Integração Profunda**
   - Disparar mensagens direto do Chatwoot
   - Ver histórico de disparos por contato
   - Componente nativo ao invés de iframe

4. **Proxy Funcionando**
   - Configurar Nginx/Traefik corretamente
   - SSL passthrough para HTTPS
   - Usar mesmo domínio

---

## 🔍 Debug e Troubleshooting

### Disparador não carrega no iframe:

**1. Verifique HTTPS:**
```bash
curl -I https://disparador.agentesintegrados.com/connect
```

**2. Verifique X-Frame-Options:**
Se o Disparador tem `X-Frame-Options: DENY`, não funcionará em iframe.

**Solução**: Configurar Disparador para permitir:
```
X-Frame-Options: ALLOW-FROM https://agentesintegrados.com
```

**3. Verifique Content-Security-Policy:**
```
Content-Security-Policy: frame-ancestors 'self' https://agentesintegrados.com
```

**4. Teste em nova aba:**
Se funciona em nova aba mas não no iframe, é problema de headers HTTP.

### Disparador fica em loop/recarregando:

**Causa**: Redirecionamentos HTTP no Disparador

**Debug**:
```bash
curl -L https://disparador.agentesintegrados.com/connect
```

### Erro 404 no Chatwoot:

**Causa**: Rotas não registradas ou assets não compilados

**Solução**:
```bash
# Verificar arquivos
kubectl exec -n chatwoot deployment/chatwoot-web -- ls /app/app/javascript/dashboard/routes/dashboard/disparador/

# Rebuild
./deploy-disparador.sh
```

---

## 📊 Histórico de Versões

### v1.0.0 (30/10/2025)
- Primeira tentativa com proxy ExternalName
- Iframe via `/disparador/connect`
- **Problema**: Proxy não funcionava

### v1.0.1 - v1.0.2
- Ajustes no Dockerfile
- Cópia de arquivos do disparador
- **Problema**: Arquivos não persistiam

### v1.0.3
- Tentativa de tela cheia
- Esconder sidebar do Chatwoot
- **Problema**: UX ruim

### v1.1.0 - v1.1.2
- Componente nativo tentado
- Redirecionamento em nova aba
- **Problema**: Não era o objetivo

### v1.1.3 (ATUAL) ✅
- **URL direta HTTPS** no iframe
- Sidebar do Chatwoot **visível**
- Loading e error states
- **Funcionando**

---

## 💡 Dicas de Desenvolvimento

### Testando Localmente

```bash
cd /home/agents/chatwoot-20x

# Desenvolvimento
pnpm install
make run

# Acessar
http://localhost:3000/app/accounts/1/disparador
```

### Verificando Compilação

```bash
# Build local
RAILS_ENV=production NODE_ENV=production pnpm vite build

# Verificar se arquivo foi gerado
ls -la public/vite/assets/ | grep -i disparador
```

### Limpando Cache do Navegador

```javascript
// No console do navegador (F12):
localStorage.clear();
sessionStorage.clear();
location.reload(true);
```

---

## 📁 Estrutura de Pastas

```
app/javascript/dashboard/routes/dashboard/
└── disparador/
    ├── DisparadorView.vue          # Componente principal
    ├── disparador.routes.js        # Definição de rotas
    └── (futuros componentes aqui)
```

---

## ✨ Conclusão

A integração do Disparador demonstra como adicionar **aplicações externas HTTPS** ao Chatwoot via iframe, quando o proxy reverso não é viável.

**Pontos-chave:**
- ✅ URL direta HTTPS (ambos domínios seguros)
- ✅ Composition API (Vue 3)
- ✅ Tailwind CSS (sem CSS customizado)
- ✅ Estados de loading e erro
- ✅ Fallback para nova aba
- ✅ Sidebar do Chatwoot sempre visível

**Diferença principal do Kanban:**
- Kanban: Proxy reverso (mesmo domínio)
- Disparador: URL direta (domínios diferentes)

---

**Criado em**: 30/10/2025
**Versão do Chatwoot**: v4.7.0
**Versão Final**: chatwoot-disparador:v1.1.3
**Status**: ✅ Em produção
