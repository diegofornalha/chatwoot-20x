# Integração KanbanWoot no Chatwoot

Documentação completa de como foi integrado o KanbanWoot nativamente no menu lateral do Chatwoot e melhores práticas para adicionar novas funcionalidades no futuro.

## 📋 Sumário

1. [Visão Geral](#visão-geral)
2. [Arquitetura da Solução](#arquitetura-da-solução)
3. [Passo a Passo da Integração](#passo-a-passo-da-integração)
4. [Problemas Encontrados e Soluções](#problemas-encontrados-e-soluções)
5. [Melhores Práticas](#melhores-práticas)
6. [Como Adicionar Novas Funcionalidades](#como-adicionar-novas-funcionalidades)

---

## 🎯 Visão Geral

### O que foi feito:
- Adicionado **KanbanWoot** como item dedicado no menu lateral do Chatwoot
- Integrado via **iframe** com proxy reverso HTTPS
- Compilação completa de assets JavaScript/Vue
- Deploy em produção via Kubernetes

### URLs Finais:
- **Página**: `https://agentesintegrados.com/app/accounts/1/kanban`
- **Iframe**: `https://agentesintegrados.com/kanbanwoot/` (proxy)
- **KanbanWoot**: `http://195.35.19.73:30305` (NodePort K8s)

---

## 🏗️ Arquitetura da Solução

```
┌─────────────────────────────────────────────────────────┐
│  Chatwoot (https://agentesintegrados.com)              │
│                                                         │
│  ┌─────────┬──────────────────────────────────┐       │
│  │ Sidebar │  /app/accounts/1/kanban          │       │
│  │         │                                   │       │
│  │ • Inbox │  ┌──────────────────────────┐    │       │
│  │ • Conv. │  │ <iframe>                 │    │       │
│  │ • Cont. │  │   src="/kanbanwoot/"     │    │       │
│  │ • Kanban│  │                          │    │       │
│  │ • Repor.│  └──────────────────────────┘    │       │
│  └─────────┴──────────────────────────────────┘       │
└─────────────────────────────────────────────────────────┘
                          │
                          │ Proxy Reverso (Traefik)
                          ▼
┌─────────────────────────────────────────────────────────┐
│  KanbanWoot (NodePort 30305)                           │
│  Namespace: kanbanwoot                                  │
│  http://195.35.19.73:30305                             │
└─────────────────────────────────────────────────────────┘
```

---

## 📝 Passo a Passo da Integração

### 1. Criar Componente Vue

**Arquivo**: `/app/javascript/dashboard/routes/dashboard/kanban/KanbanView.vue`

```vue
<script setup>
import { computed, ref, onMounted } from 'vue';
import { useRoute } from 'vue-router';

const route = useRoute();
const kanbanFrame = ref(null);
const isLoading = ref(true);
const hasError = ref(false);

// URL do KanbanWoot via proxy HTTPS
const kanbanUrl = computed(() => {
  const baseUrl = `${window.location.protocol}//${window.location.host}/kanbanwoot`;
  const attribute = route.query.attribute || route.query.kbw || 'status';
  return `${baseUrl}/?kbw=${attribute}`;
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
  <!-- Iframe ocupando área de conteúdo (respeitando sidebar) -->
  <iframe
    ref="kanbanFrame"
    :src="kanbanUrl"
    class="w-full h-full border-0"
    allow="fullscreen"
    sandbox="allow-same-origin allow-scripts allow-popups allow-forms"
    @load="handleLoad"
    @error="handleError"
  />
</template>
```

**Conceitos Importantes:**
- `computed()`: Reatividade para construir URL dinamicamente
- `ref()`: Referências reativas para estado do componente
- `onMounted()`: Lifecycle hook para executar código após montagem
- `sandbox`: Atributo de segurança do iframe

---

### 2. Criar Rotas Vue Router

**Arquivo**: `/app/javascript/dashboard/routes/dashboard/kanban/kanban.routes.js`

```javascript
import { frontendURL } from '../../../helper/URLHelper';
import KanbanView from './KanbanView.vue';

export const routes = [
  {
    path: frontendURL('accounts/:accountId/kanban'),
    name: 'kanban_contacts',
    meta: {
      permissions: ['administrator', 'agent', 'custom_role'],
    },
    component: KanbanView,
  },
  {
    path: frontendURL('accounts/:accountId/kanban/conversations'),
    name: 'kanban_conversations',
    meta: {
      permissions: ['administrator', 'agent', 'custom_role'],
    },
    component: KanbanView,
  },
];

export default { routes };
```

**Conceitos:**
- `frontendURL()`: Helper para construir URLs com prefixo correto
- `meta.permissions`: Controle de acesso baseado em roles
- Named routes: Facilita navegação programática

---

### 3. Registrar Rotas no Dashboard

**Arquivo**: `/app/javascript/dashboard/routes/dashboard/dashboard.routes.js`

```javascript
// Adicionar import
import { routes as kanbanRoutes } from './kanban/kanban.routes';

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
        ...kanbanRoutes,  // ← ADICIONAR AQUI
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
  name: 'KanbanWoot',
  label: 'Kanban Board',
  icon: 'i-lucide-columns',  // Ícone Lucide
  to: accountScopedRoute('kanban_contacts'),
  activeOn: ['kanban_contacts', 'kanban_conversations'],
},
```

**Posição**: Adicionar entre "Contacts" e "Reports" (linha ~305)

**Conceitos:**
- `accountScopedRoute()`: Helper para rotas com account ID
- `activeOn`: Define quais rotas marcam o item como ativo
- `i-lucide-*`: Ícones da biblioteca Lucide

---

### 5. Configurar Proxy Reverso (Kubernetes)

#### Service apontando para KanbanWoot externo

**Arquivo**: `/home/agents/chatwoot-k8s/kanbanwoot-endpoints.yaml`

```yaml
---
apiVersion: v1
kind: Service
metadata:
  name: kanbanwoot-external
  namespace: chatwoot
spec:
  type: ClusterIP
  ports:
  - port: 80
    targetPort: 30305
    protocol: TCP
---
apiVersion: v1
kind: Endpoints
metadata:
  name: kanbanwoot-external
  namespace: chatwoot
subsets:
- addresses:
  - ip: 195.35.19.73
  ports:
  - port: 30305
    protocol: TCP
```

#### Adicionar Path no Ingress Principal

```bash
kubectl patch ingress agentesintegrados -n chatwoot --type='json' -p='[
  {
    "op": "add",
    "path": "/spec/rules/0/http/paths/-",
    "value": {
      "path": "/kanbanwoot",
      "pathType": "Prefix",
      "backend": {
        "service": {
          "name": "kanbanwoot-external",
          "port": {"number": 80}
        }
      }
    }
  },
  {
    "op": "add",
    "path": "/spec/rules/0/http/paths/-",
    "value": {
      "path": "/static",
      "pathType": "Prefix",
      "backend": {
        "service": {
          "name": "kanbanwoot-external",
          "port": {"number": 80}
        }
      }
    }
  }
]'
```

**Por que isso é necessário?**
- Evita **Mixed Content** (HTTPS não pode carregar HTTP)
- Todo o conteúdo fica no mesmo domínio HTTPS
- Certificado SSL compartilhado

---

### 6. Compilação de Assets

#### Dockerfile Multi-Stage

**Arquivo**: `/home/agents/chatwoot-20x/Dockerfile.build`

```dockerfile
# Estágio 1: Builder com ferramentas de compilação
FROM chatwoot/chatwoot:v4.7.0 as builder

USER root

# Instalar Node.js e pnpm
RUN apk add --no-cache \
    nodejs npm python3 make g++ git && \
    npm install -g pnpm@10.2.0

WORKDIR /app

# Copiar código fonte
COPY . /app/

# Instalar dependências
RUN pnpm install --frozen-lockfile

# Configurar ambiente para build
ENV RAILS_ENV=production \
    NODE_ENV=production \
    SECRET_KEY_BASE=dummy_key_for_compilation

# Compilar assets Vite
RUN pnpm vite build

# Compilar assets Rails
RUN bundle exec rails assets:precompile

# Estágio 2: Imagem final limpa
FROM chatwoot/chatwoot:v4.7.0

# Copiar assets compilados
COPY --from=builder /app/public/vite /app/public/vite
COPY --from=builder /app/public/assets /app/public/assets
COPY --from=builder /app/public/packs /app/public/packs

# Copiar código fonte modificado
COPY --from=builder /app/app/javascript/dashboard/routes/dashboard/kanban /app/app/javascript/dashboard/routes/dashboard/kanban
COPY --from=builder /app/app/javascript/dashboard/routes/dashboard/dashboard.routes.js /app/app/javascript/dashboard/routes/dashboard/dashboard.routes.js
COPY --from=builder /app/app/javascript/dashboard/components-next/sidebar/Sidebar.vue /app/app/javascript/dashboard/components-next/sidebar/Sidebar.vue

# Limpar cache
RUN rm -rf /app/tmp/cache

WORKDIR /app
EXPOSE 3000
```

**Conceitos:**
- **Multi-stage build**: Reduz tamanho da imagem final
- **Builder stage**: Inclui ferramentas de build (Node, pnpm)
- **Final stage**: Apenas runtime, sem ferramentas de desenvolvimento
- **SECRET_KEY_BASE dummy**: Necessário para compilação, substituído em runtime

---

### 7. Script de Deploy

**Arquivo**: `/home/agents/chatwoot-20x/deploy-complete.sh`

```bash
#!/bin/bash

IMAGE_NAME="chatwoot-kanban-complete"
IMAGE_TAG="v1.0.8"
NAMESPACE="chatwoot"

# 1. Build da imagem
docker build -f Dockerfile.build -t $IMAGE_NAME:$IMAGE_TAG .

# 2. Importar para K3s
docker save $IMAGE_NAME:$IMAGE_TAG | sudo k3s ctr images import -

# 3. Atualizar deployment
kubectl set image deployment/chatwoot-web \
  chatwoot=$IMAGE_NAME:$IMAGE_TAG -n $NAMESPACE

# 4. Aguardar rollout
kubectl rollout status deployment/chatwoot-web -n $NAMESPACE --timeout=300s
```

---

## 🐛 Problemas Encontrados e Soluções

### Problema 1: Mixed Content (HTTPS x HTTP)

**Erro**: Navegador bloqueia iframe HTTP em página HTTPS

**Solução**: Proxy reverso no mesmo domínio
```yaml
Ingress path: /kanbanwoot → http://195.35.19.73:30305
Resultado: https://agentesintegrados.com/kanbanwoot/
```

---

### Problema 2: Assets não compilam

**Erro**: Imagem de produção não tem Node.js/pnpm

**Solução**: Multi-stage Dockerfile
- Stage 1: Instala ferramentas e compila
- Stage 2: Copia apenas assets compilados

---

### Problema 3: Paths absolutos no KanbanWoot

**Erro**: `/static/js/main.js` não carrega via proxy `/kanbanwoot/`

**Solução**: Adicionar paths adicionais no Ingress
```yaml
- path: /static
- path: /.env.js
```

---

### Problema 4: Sidebar ocupa espaço

**Erro**: Iframe fica limitado à área de conteúdo

**Solução**:
- ❌ `position: fixed` → cobre tudo (incluindo sidebar)
- ✅ `width: 100%; height: 100%` → respeita layout do Chatwoot

---

## ✅ Melhores Práticas

### 1. Estrutura de Arquivos Vue

```
app/javascript/dashboard/routes/dashboard/
└── sua-funcionalidade/
    ├── SuaView.vue          # Componente principal
    ├── sua.routes.js        # Definição de rotas
    └── components/          # Componentes internos (opcional)
        └── ...
```

### 2. Padrão de Componentes Vue 3

**SEMPRE use Composition API com `<script setup>`:**

```vue
<script setup>
import { ref, computed, onMounted } from 'vue';
import { useRoute } from 'vue-router';

// Props (se necessário)
const props = defineProps({
  userId: String,
});

// State reativo
const isLoading = ref(false);
const data = ref([]);

// Computed properties
const filteredData = computed(() => {
  return data.value.filter(item => item.active);
});

// Methods
const fetchData = async () => {
  isLoading.value = true;
  // ...
  isLoading.value = false;
};

// Lifecycle
onMounted(() => {
  fetchData();
});
</script>

<template>
  <div class="w-full h-full">
    <!-- Conteúdo -->
  </div>
</template>
```

**❌ NÃO use:** Options API (`export default { data(), methods: {} }`)

---

### 3. Estilização com Tailwind

**SEMPRE use apenas classes Tailwind:**

```vue
<!-- ✅ CORRETO -->
<div class="flex items-center gap-2 p-4 bg-white dark:bg-slate-900">

<!-- ❌ ERRADO - Não use CSS customizado -->
<div style="display: flex; padding: 16px;">
<style scoped>
  .meu-estilo { ... }
</style>
```

**Classes Comuns do Chatwoot:**
- Cores: `text-n-slate-11`, `bg-n-alpha-2`, `text-n-blue-text`
- Layout: `flex`, `grid`, `gap-2`, `p-4`
- Responsivo: `md:hidden`, `lg:flex`
- Dark mode: `dark:bg-slate-900`, `dark:text-white`

---

### 4. Adicionar Item ao Menu Lateral

**Locação**: `/app/javascript/dashboard/components-next/sidebar/Sidebar.vue`

**Estrutura do menuItems:**

```javascript
const menuItems = computed(() => {
  return [
    // Item simples (sem submenu)
    {
      name: 'MinhaFuncionalidade',
      label: 'Minha Funcionalidade',
      icon: 'i-lucide-nome-do-icone',
      to: accountScopedRoute('minha_rota'),
      activeOn: ['minha_rota', 'minha_rota_edit'],
    },

    // Item com submenu
    {
      name: 'MinhaSecao',
      label: 'Minha Seção',
      icon: 'i-lucide-folder',
      children: [
        {
          name: 'Subitem 1',
          label: 'Primeiro Subitem',
          to: accountScopedRoute('subitem_1'),
        },
        {
          name: 'Subitem 2',
          label: 'Segundo Subitem',
          to: accountScopedRoute('subitem_2'),
        },
      ],
    },
  ];
});
```

**Ícones Disponíveis:**
- Busque em: https://icones.js.org/collection/lucide
- Formato: `i-lucide-nome-do-icone`
- Exemplos: `i-lucide-columns`, `i-lucide-chart-spline`, `i-lucide-inbox`

---

### 5. Compilação e Deploy

#### Comando de Build Local (para testar):

```bash
cd /home/agents/chatwoot-20x

# Instalar dependências
pnpm install

# Compilar assets
RAILS_ENV=production NODE_ENV=production pnpm vite build
```

#### Build Docker Completo:

```bash
cd /home/agents/chatwoot-20x

# Build da imagem
docker build -f Dockerfile.build -t chatwoot-custom:v1.0.0 .

# Importar para K3s
docker save chatwoot-custom:v1.0.0 | sudo k3s ctr images import -

# Deploy no Kubernetes
kubectl set image deployment/chatwoot-web \
  chatwoot=chatwoot-custom:v1.0.0 -n chatwoot

# Aguardar rollout
kubectl rollout status deployment/chatwoot-web -n chatwoot
```

---

## 🎓 Como Adicionar Novas Funcionalidades

### Exemplo: Adicionar "Dashboard de Métricas"

#### Passo 1: Criar o componente

```bash
mkdir -p app/javascript/dashboard/routes/dashboard/metricas
```

**Arquivo**: `app/javascript/dashboard/routes/dashboard/metricas/MetricasView.vue`

```vue
<script setup>
import { ref, onMounted } from 'vue';
import axios from 'axios';

const metrics = ref([]);
const isLoading = ref(true);

const fetchMetrics = async () => {
  try {
    const response = await axios.get('/api/v1/accounts/1/metrics');
    metrics.value = response.data;
  } finally {
    isLoading.value = false;
  }
};

onMounted(() => {
  fetchMetrics();
});
</script>

<template>
  <div class="p-6 w-full h-full">
    <h1 class="text-2xl font-bold mb-4">Dashboard de Métricas</h1>

    <div v-if="isLoading" class="flex justify-center">
      <span>Carregando...</span>
    </div>

    <div v-else class="grid grid-cols-3 gap-4">
      <div
        v-for="metric in metrics"
        :key="metric.id"
        class="p-4 bg-white dark:bg-slate-800 rounded-lg shadow"
      >
        <h3 class="text-lg font-medium">{{ metric.title }}</h3>
        <p class="text-3xl font-bold">{{ metric.value }}</p>
      </div>
    </div>
  </div>
</template>
```

#### Passo 2: Criar rotas

**Arquivo**: `app/javascript/dashboard/routes/dashboard/metricas/metricas.routes.js`

```javascript
import { frontendURL } from '../../../helper/URLHelper';
import MetricasView from './MetricasView.vue';

export const routes = [
  {
    path: frontendURL('accounts/:accountId/metricas'),
    name: 'metricas_dashboard',
    meta: {
      permissions: ['administrator', 'agent'],
    },
    component: MetricasView,
  },
];

export default { routes };
```

#### Passo 3: Registrar rotas

**Em**: `app/javascript/dashboard/routes/dashboard/dashboard.routes.js`

```javascript
import { routes as metricasRoutes } from './metricas/metricas.routes';

// Adicionar ao children:
children: [
  ...metricasRoutes,  // ← ADICIONAR
  // ... outras rotas
]
```

#### Passo 4: Adicionar ao menu

**Em**: `app/javascript/dashboard/components-next/sidebar/Sidebar.vue`

```javascript
{
  name: 'Metricas',
  label: 'Métricas',
  icon: 'i-lucide-bar-chart',
  to: accountScopedRoute('metricas_dashboard'),
  activeOn: ['metricas_dashboard'],
},
```

#### Passo 5: Build e Deploy

```bash
cd /home/agents/chatwoot-20x

# Build
docker build -f Dockerfile.build -t chatwoot-custom:v1.0.1 .

# Deploy
docker save chatwoot-custom:v1.0.1 | sudo k3s ctr images import -
kubectl set image deployment/chatwoot-web chatwoot=chatwoot-custom:v1.0.1 -n chatwoot
kubectl rollout status deployment/chatwoot-web -n chatwoot
```

---

## 🔒 Segurança

### Atributo sandbox no iframe

```html
<iframe
  sandbox="allow-same-origin allow-scripts allow-popups allow-forms"
/>
```

**Permissões:**
- `allow-same-origin`: Permite comunicação com origem
- `allow-scripts`: Permite JavaScript
- `allow-popups`: Permite abrir janelas
- `allow-forms`: Permite envio de formulários

**NÃO adicione** `allow-top-navigation` sem necessidade!

---

## 📦 Estrutura de Pastas do Chatwoot

```
app/javascript/dashboard/
├── routes/
│   └── dashboard/
│       ├── Dashboard.vue              # Componente principal
│       ├── dashboard.routes.js        # Rotas principais
│       ├── conversation/              # Módulo de conversas
│       ├── contacts/                  # Módulo de contatos
│       ├── settings/                  # Módulo de configurações
│       └── kanban/                    # ← NOVO: Módulo KanbanWoot
│           ├── KanbanView.vue
│           └── kanban.routes.js
├── components-next/
│   └── sidebar/
│       └── Sidebar.vue                # ← MODIFICADO: Menu lateral
├── composables/                       # Hooks reutilizáveis
├── store/                            # Vuex store modules
└── i18n/                             # Traduções
```

---

## 🎨 Padrões de UI do Chatwoot

### Cores (Tailwind Config)

```javascript
// Cores principais
'n-slate-11'     // Texto secundário
'n-slate-12'     // Texto primário
'n-blue-text'    // Texto azul (active)
'n-alpha-2'      // Background hover
'n-solid-3'      // Background sólido
'woot-500'       // Cor primária Chatwoot
```

### Componentes Comuns

```vue
<!-- Botão -->
<button class="px-4 py-2 bg-woot-500 text-white rounded-md hover:bg-woot-600">
  Texto
</button>

<!-- Card -->
<div class="p-4 bg-white dark:bg-slate-800 rounded-lg shadow">
  Conteúdo
</div>

<!-- Input -->
<input class="px-3 py-2 border rounded-md focus:ring-2 focus:ring-woot-500" />
```

---

## 🔄 Fluxo de Desenvolvimento

### 1. Desenvolvimento Local

```bash
cd /home/agents/chatwoot-20x

# Instalar dependências
bundle install
pnpm install

# Rodar em desenvolvimento
make run
# ou
overmind start -f Procfile.dev
```

### 2. Testar Mudanças

```bash
# Testes JavaScript
pnpm test

# Lint
pnpm eslint:fix

# Verificar build
pnpm vite build
```

### 3. Build para Produção

```bash
# Build Docker
docker build -f Dockerfile.build -t chatwoot-custom:v1.0.x .

# Deploy K8s
./deploy-complete.sh
```

---

## 📚 Recursos Úteis

### Documentação

- **Vue 3**: https://vuejs.org/guide/
- **Vue Router**: https://router.vuejs.org/
- **Tailwind CSS**: https://tailwindcss.com/docs
- **Lucide Icons**: https://lucide.dev/icons/
- **Chatwoot Docs**: https://www.chatwoot.com/docs/

### Ferramentas

- **Vue DevTools**: Extensão do navegador para debug
- **Vite**: Build tool (mais rápido que Webpack)
- **pnpm**: Gerenciador de pacotes (mais rápido que npm)

---

## 🎯 Checklist para Nova Funcionalidade

- [ ] Criar componente Vue em `routes/dashboard/sua-funcionalidade/`
- [ ] Criar arquivo de rotas `sua.routes.js`
- [ ] Registrar rotas em `dashboard.routes.js`
- [ ] Adicionar item ao menu em `Sidebar.vue`
- [ ] Testar localmente com `make run`
- [ ] Fazer lint com `pnpm eslint:fix`
- [ ] Build com `Dockerfile.build`
- [ ] Deploy no Kubernetes
- [ ] Testar em produção
- [ ] Limpar cache do navegador (Ctrl+Shift+R)

---

## 🔧 Comandos Úteis

### Kubernetes

```bash
# Ver logs
kubectl logs -n chatwoot -l app=chatwoot-web --tail=50

# Verificar pods
kubectl get pods -n chatwoot

# Rollback
kubectl rollout undo deployment/chatwoot-web -n chatwoot

# Ver imagem atual
kubectl get deployment chatwoot-web -n chatwoot -o jsonpath='{.spec.template.spec.containers[0].image}'
```

### Docker

```bash
# Listar imagens
docker images | grep chatwoot

# Remover imagens antigas
docker image prune -a

# Ver logs de build
tail -f /tmp/docker-build.log
```

---

## 📊 Resumo da Integração KanbanWoot

### Arquivos Criados:
1. `/app/javascript/dashboard/routes/dashboard/kanban/KanbanView.vue`
2. `/app/javascript/dashboard/routes/dashboard/kanban/kanban.routes.js`

### Arquivos Modificados:
1. `/app/javascript/dashboard/routes/dashboard/dashboard.routes.js` (+ import)
2. `/app/javascript/dashboard/components-next/sidebar/Sidebar.vue` (+ item menu)

### Configuração Kubernetes:
1. Service: `kanbanwoot-external`
2. Endpoints: Aponta para `195.35.19.73:30305`
3. Ingress: Paths `/kanbanwoot`, `/static`, `/.env.js`

### Versão Final:
- **Imagem**: `chatwoot-kanban-final:v1.0.8`
- **Assets**: Compilados com Vite
- **Layout**: Respeitando sidebar de 200px
- **HTTPS**: Funcionando via proxy reverso

---

## 🚀 Próximos Passos Sugeridos

### Melhorias Possíveis:

1. **Criar API Backend**
   - Endpoint Rails para servir dados do Kanban
   - Evitar dependência de serviço externo

2. **Componente Nativo Vue**
   - Substituir iframe por componente Vue nativo
   - Melhor performance e integração

3. **Autenticação Compartilhada**
   - Usar sessão do Chatwoot no KanbanWoot
   - Evitar login duplicado

4. **Sincronização em Tempo Real**
   - ActionCable para updates em tempo real
   - Notificações quando contato muda de estágio

---

## 📖 Referências Rápidas

### Helpers Úteis

```javascript
// Rotas
accountScopedRoute('nome_rota', { id: 1 }, { page: 1 })

// Store
useMapGetter('module/getter')
store.dispatch('module/action')

// i18n
t('SIDEBAR.MINHA_CHAVE')

// Composables
const { accountId } = useAccount();
const { uiSettings } = useUISettings();
```

### Estrutura de Rotas

```javascript
{
  path: '/caminho',           // URL da rota
  name: 'nome_unico',         // Nome único para navegação
  component: MeuComponente,   // Componente a renderizar
  meta: {                     // Metadados
    permissions: ['admin'],   // Controle de acesso
  },
  children: [],              // Rotas aninhadas (opcional)
}
```

---

## ✨ Conclusão

A integração do KanbanWoot demonstra como adicionar funcionalidades externas ao Chatwoot de forma nativa e profissional. Os mesmos princípios aplicam-se a qualquer nova funcionalidade que você queira adicionar.

**Pontos-chave:**
- ✅ Composition API (Vue 3)
- ✅ Tailwind CSS (sem CSS customizado)
- ✅ Multi-stage Docker build
- ✅ Proxy reverso para HTTPS
- ✅ Compilação completa de assets

**Dúvidas?** Consulte este documento e os arquivos de exemplo criados!

---

**Criado em**: 28/10/2025
**Versão do Chatwoot**: v4.7.0
**Versão Final**: chatwoot-kanban-final:v1.0.8