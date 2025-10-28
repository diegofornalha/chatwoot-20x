# Análise Completa da Arquitetura do Chatwoot

## 1. Visão Geral do Projeto

**Chatwoot** é uma plataforma de suporte ao cliente moderna, open-source e self-hosted, desenvolvida como alternativa a Intercom, Zendesk e Salesforce Service Cloud.

- **Versão Atual**: v4.7.0
- **Status**: Ativo em desenvolvimento
- **Modelo de Ramificação**: Git Flow (base: `develop`, estável: `master`)
- **Tipo**: Full-stack (Rails 7.1 + Vue 3)

---

## 2. Stack Tecnológico

### Backend
- **Framework**: Rails 7.1 (Ruby 3.4.4)
- **Banco de Dados**: PostgreSQL (com extensão pgvector)
- **Cache/Session**: Redis
- **Job Queue**: Sidekiq (com cron support)
- **Search**: Elasticsearch/OpenSearch ou SearchKick
- **Autenticação**: Devise + DeviseTokenAuth + JWT
- **Autorização**: Pundit
- **Upload**: AWS S3, Google Cloud Storage, Azure Blob Storage
- **Email**: SMTP, OAuth2 (Gmail)
- **APM/Monitoramento**: Datadog, Elastic APM, New Relic, Scout, Sentry
- **Servidor**: Puma
- **WebSocket**: Action Cable

### Frontend
- **Framework**: Vue 3 (Composition API)
- **Build Tool**: Vite (com vite-plugin-ruby)
- **State Management**: Vuex 4
- **Router**: Vue Router 4
- **Estilização**: Tailwind CSS 3.4
- **Linter**: ESLint (Airbnb base + Vue 3)
- **Testes**: Vitest
- **UI Components**: Custom components + components-next
- **Internacionalização**: Vue i18n 9
- **Icons**: Iconify

### Integração de Canais
- **Email**: Inbound/Outbound (IMAP, SMTP)
- **Social Media**: Facebook, Instagram, Twitter, LinkedIn, WhatsApp, Telegram, LINE
- **SMS**: Twilio, custom SMS
- **API**: Webhook endpoints para integrações customizadas
- **Chatbot**: Dialogflow, Agent Bots

### Dependências Críticas
- Comunicação: `facebook-messenger`, `slack-ruby-client`, `line-bot-api`, `twilio-ruby`
- Processamento: `sidekiq`, `sidekiq-cron`
- Dados: `pg`, `redis`, `activerecord-import`, `neighbor` (vector similarity)
- AI/LLM: `ruby-openai`, `ai-agents`, `ruby_llm-schema`
- Armazenamento: `aws-sdk-s3`, `google-cloud-storage`, `azure-storage-blob`

---

## 3. Estrutura de Diretórios

```
chatwoot-20x/
├── app/                           # Código da aplicação Rails
│   ├── actions/                   # Action classes
│   ├── assets/                    # Assets estáticos (fonts, images)
│   ├── builders/                  # Builder pattern classes
│   ├── channels/                  # ActionCable WebSocket channels
│   │   ├── application_cable/
│   │   └── room_channel.rb        # Canal de salas de conversa
│   ├── controllers/               # Controllers Rails
│   │   ├── api/                   # API v1 endpoints
│   │   ├── api_controller.rb      # Base API controller
│   │   ├── dashboard_controller.rb
│   │   ├── application_controller.rb
│   │   ├── public_controller.rb
│   │   └── [channel-specific]     # Twitter, FB, Instagram, etc
│   ├── dispatchers/               # Event dispatchers
│   ├── drops/                     # Liquid template drops
│   ├── fields/                    # Custom field types
│   ├── finders/                   # Query finders
│   ├── helpers/                   # Rails view/action helpers
│   ├── jobs/                      # Background jobs (Sidekiq)
│   │   ├── auto_assignment_job.rb
│   │   ├── conversation_jobs/
│   │   ├── message_jobs/
│   │   ├── contact_jobs/
│   │   └── [more job types]
│   ├── javascript/                # Frontend (Vue + JavaScript)
│   │   ├── dashboard/             # Dashboard principal
│   │   │   ├── api/               # Chamadas API
│   │   │   ├── components/        # Vue components (deprecated)
│   │   │   ├── components-next/   # Vue components (novos)
│   │   │   ├── composables/       # Vue 3 composables
│   │   │   ├── modules/           # Módulos Vuex
│   │   │   ├── routes/            # Vue Router routes
│   │   │   ├── store/             # Vuex store
│   │   │   ├── helper/            # Helper functions
│   │   │   ├── App.vue            # Component raiz
│   │   │   └── i18n/              # Tradução frontend
│   │   ├── widget/                # Widget embarcável
│   │   ├── portal/                # Help center portal
│   │   ├── sdk/                   # SDK para integração
│   │   ├── survey/                # Survey/CSAT
│   │   ├── v3/                    # Nova estrutura (em construção)
│   │   ├── shared/                # Componentes compartilhados
│   │   ├── design-system/         # Design system
│   │   └── entrypoints/           # Pontos de entrada Vite
│   ├── listeners/                 # Event listeners (PubSub)
│   ├── mailboxes/                 # Action Mailbox handlers
│   ├── mailers/                   # Action Mailer
│   ├── models/                    # ActiveRecord models
│   │   ├── channel/               # Channel models
│   │   │   ├── api.rb
│   │   │   ├── email.rb
│   │   │   ├── facebook_page.rb
│   │   │   ├── instagram.rb
│   │   │   ├── line.rb
│   │   │   ├── sms.rb
│   │   │   ├── telegram.rb
│   │   │   ├── twitter_profile.rb
│   │   │   ├── web_widget.rb
│   │   │   └── whatsapp.rb
│   │   ├── integrations/          # Integration models
│   │   ├── concerns/              # Concerns/Mixins
│   │   ├── account.rb             # Workspace/Account
│   │   ├── user.rb                # User model
│   │   ├── conversation.rb        # Conversation model
│   │   ├── message.rb             # Message model
│   │   ├── contact.rb             # Contact/Customer model
│   │   ├── inbox.rb               # Inbox model
│   │   ├── agent.rb               # Agent model
│   │   └── [other models]
│   ├── policies/                  # Pundit policies (authorization)
│   ├── presenters/                # Presenter/Serializer objects
│   ├── services/                  # Service classes
│   │   ├── account/               # Account services
│   │   ├── contacts/              # Contact services
│   │   ├── conversations/         # Conversation services
│   │   ├── messages/              # Message services
│   │   ├── base/                  # Base services
│   │   ├── email/                 # Email services
│   │   ├── facebook/              # Facebook integration
│   │   ├── instagram/             # Instagram integration
│   │   ├── crm/                   # CRM services
│   │   ├── auto_assignment/       # Auto-assignment logic
│   │   ├── automation_rules/      # Automation rule execution
│   │   └── [other services]
│   └── views/                     # ERB templates (principalmente layout)
│
├── enterprise/                    # Enterprise edition overlay
│   ├── app/                       # Código enterprise específico
│   │   ├── builders/
│   │   ├── controllers/
│   │   ├── dispatchers/
│   │   ├── jobs/
│   │   ├── listeners/
│   │   ├── mailers/
│   │   ├── models/
│   │   ├── policies/
│   │   ├── presenters/
│   │   ├── services/              # Extensões de serviços
│   │   └── views/
│   ├── lib/                       # Lib enterprise
│   │   ├── captain/               # AI Assistant
│   │   ├── enterprise.rb          # Enterprise loader
│   │   └── tasks/
│   ├── config/                    # Configuração enterprise
│   │   └── initializers/
│   └── LICENSE
│
├── lib/                           # Core library code
│   ├── chatwoot_app.rb            # App configurator
│   ├── chatwoot_exception_tracker.rb
│   ├── action_view/               # Action View customizations
│   ├── custom_exceptions/         # Custom exception classes
│   ├── events/                    # Event definitions
│   ├── filters/                   # Query filters
│   ├── integrations/              # Integration handlers
│   │   └── openai/
│   ├── redis/                     # Redis utilities
│   ├── tasks/                     # Rake tasks
│   └── [other utilities]
│
├── config/                        # Rails configuration
│   ├── application.rb             # App config (loads enterprise)
│   ├── boot.rb
│   ├── environment.rb
│   ├── routes.rb                  # API routes (REST, GraphQL)
│   ├── sidekiq.yml                # Sidekiq configuration
│   ├── storage.yml                # Active Storage config
│   ├── features.yml               # Feature flags
│   ├── installation_config.yml    # Install-time config
│   ├── markdown_embeds.yml
│   ├── schedule.yml               # Sidekiq cron jobs
│   ├── environments/              # Environment-specific
│   │   ├── development.rb
│   │   ├── test.rb
│   │   └── production.rb
│   ├── initializers/              # Initialization code
│   ├── locales/                   # Backend i18n (en.yml)
│   └── languages/
│
├── db/
│   ├── migrate/                   # Database migrations
│   └── seeds.rb
│
├── spec/                          # RSpec test suite
│   ├── controllers/
│   ├── models/
│   ├── services/
│   ├── factories/                 # FactoryBot factories
│   ├── fixtures/
│   ├── jobs/
│   ├── policies/
│   ├── requests/                  # Request/integration specs
│   ├── rails_helper.rb            # RSpec setup
│   └── spec_helper.rb
│
├── docker/                        # Docker configuration
│   ├── Dockerfile                 # Main build
│   ├── dockerfiles/
│   │   ├── rails.Dockerfile
│   │   └── vite.Dockerfile
│   └── entrypoints/
│
├── .circleci/                     # CircleCI CI/CD
│   └── config.yml
│
├── .github/                       # GitHub workflows
│
├── Gemfile                        # Ruby dependencies
├── package.json                   # Node dependencies
├── pnpm-lock.yaml                 # pnpm lock file
├── tailwind.config.js             # Tailwind CSS config
├── vite.config.ts                 # Vite build config
├── .eslintrc.js                   # ESLint config
├── vitest.setup.js                # Vitest setup
├── Procfile                       # Production process types
├── Procfile.dev                   # Development process types
├── Procfile.test                  # Test process types
├── Makefile                       # Development tasks
├── .env.example                   # Environment variables template
├── AGENTS.md                      # Claude guidelines
└── README.md
```

---

## 4. Modelos de Dados Principais

### Account (Workspace)
```ruby
class Account < ApplicationRecord
  has_many :users, through: :account_users
  has_many :agents, through: :account_users
  has_many :teams
  has_many :inboxes
  has_many :contacts
  has_many :conversations
  has_many :agent_bots
  
  # Features/flags, settings, custom attributes
  include Featurable
  include CacheKeys
  
  # Attributes:
  # - name, domain, support_email
  # - feature_flags (FlagShihTzu)
  # - settings (JSONB) - auto_resolve, audio_transcriptions
  # - custom_attributes (JSONB)
  # - limits (JSONB)
  # - status: active/inactive
end
```

### User (Agent/Admin)
```ruby
class User < ApplicationRecord
  has_many :account_users
  has_many :accounts, through: :account_users
  has_many :conversations, foreign_key: :assignee_id
  
  # Devise + TokenAuth + 2FA
  devise :database_authenticatable, :registerable, :recoverable,
         :rememberable, :trackable, :validatable, :two_factor_authenticatable
  
  # Attributes:
  # - email, password, name, display_name
  # - availability (online/busy/offline)
  # - otp_required_for_login, otp_secret
  # - message_signature
  # - ui_settings (JSONB)
  # - custom_attributes (JSONB)
end
```

### Conversation
```ruby
class Conversation < ApplicationRecord
  belongs_to :account
  belongs_to :inbox
  belongs_to :contact
  belongs_to :assignee, class_name: 'User', optional: true
  has_many :messages
  has_many :labels, through: :tagging
  
  # Enums
  enum status: { open: 0, resolved: 1, pending: 2, snoozed: 3 }
  enum priority: { low: 0, medium: 1, high: 2, urgent: 3 }
  
  # Attributes:
  # - display_id, uuid
  # - status, priority, snoozed_until
  # - agent_last_seen_at, contact_last_seen_at
  # - first_reply_created_at
  # - custom_attributes (JSONB)
  # - additional_attributes (JSONB)
end
```

### Message
```ruby
class Message < ApplicationRecord
  belongs_to :conversation
  belongs_to :account
  has_many :attachments, dependent: :destroy
  
  enum message_type: { incoming: 0, outgoing: 1, activity: 2, template: 3 }
  enum content_type: { text: 0, image: 1, audio: 2, video: 3, file: 4 }
  
  # Attributes:
  # - content (text message)
  # - message_type, content_type
  # - sender (User ou Contact)
  # - private (flag)
  # - status (pending/sent/failed)
  # - external_source_ids (JSONB)
  # - additional_attributes (JSONB)
end
```

### Contact (Customer/Visitor)
```ruby
class Contact < ApplicationRecord
  belongs_to :account
  has_many :conversations
  has_many :contact_inboxes
  has_many :inboxes, through: :contact_inboxes
  
  # Attributes:
  # - name, email, phone_number
  # - custom_attributes (JSONB) - custom fields
  # - additional_attributes (JSONB)
  # - source_id - external ID
  # - identifier - unique within inbox
end
```

### Inbox (Channel)
```ruby
class Inbox < ApplicationRecord
  belongs_to :account
  belongs_to :channel, polymorphic: true
  has_many :conversations
  has_many :contacts, through: :contact_inboxes
  
  # Attributes:
  # - name, description
  # - channel_type (web_widget, email, facebook_page, etc)
  # - settings (JSONB)
  # - enable_auto_assignment
  # - working_hours_enabled
end
```

### Channel Models
```ruby
# app/models/channel/
Channel::Email
Channel::FacebookPage
Channel::Instagram
Channel::WebWidget
Channel::Telegram
Channel::Twilio (SMS)
Channel::Line
Channel::WhatsApp
Channel::TwitterProfile
Channel::Api
```

---

## 5. Arquitetura de API REST

### Versioning
- API v1 localizada em `app/controllers/api/v1/`
- Namespace: `/api/v1/accounts/:account_id/...`

### Principais Endpoints
```
API Routes (config/routes.rb):

Accounts:
  POST   /api/v1/accounts                    # Create account
  GET    /api/v1/accounts/:id
  PATCH  /api/v1/accounts/:id                # Update

Conversations:
  GET    /api/v1/accounts/:id/conversations
  GET    /api/v1/accounts/:id/conversations/:id
  PATCH  /api/v1/accounts/:id/conversations/:id
  POST   /api/v1/accounts/:id/conversations/:id/messages

Messages:
  GET    /api/v1/accounts/:id/conversations/:id/messages
  POST   /api/v1/accounts/:id/conversations/:id/messages

Contacts:
  GET    /api/v1/accounts/:id/contacts
  POST   /api/v1/accounts/:id/contacts
  GET    /api/v1/accounts/:id/contacts/:id

Inboxes:
  GET    /api/v1/accounts/:id/inboxes
  POST   /api/v1/accounts/:id/inboxes
  PATCH  /api/v1/accounts/:id/inboxes/:id

Agents:
  GET    /api/v1/accounts/:id/agents
  POST   /api/v1/accounts/:id/agents
  PATCH  /api/v1/accounts/:id/agents/:id

Captain (AI):
  /api/v1/accounts/:id/captain/assistants
  /api/v1/accounts/:id/captain/scenarios
  /api/v1/accounts/:id/captain/copilot_threads
```

### Autenticação
- **Token Auth**: `Authorization: Bearer <token>`
- **Devise Token Auth**: OAuth2-like implementation
- **JWT**: Tokens com expiration
- **API Key**: Para integrations/webhooks

---

## 6. Estado Frontend (Vuex Store)

```
app/javascript/dashboard/store/
├── index.js                       # Store root
├── constants.js                   # Store constants
├── mutation-types.js              # Mutation types
├── modules/
│   ├── contact/
│   │   ├── actions.js
│   │   ├── mutations.js
│   │   ├── getters.js
│   │   └── state.js
│   ├── conversations/
│   ├── search/
│   └── widget-preview/
└── captain/                       # AI Assistant store
    ├── assistants/
    ├── scenarios/
    └── copilot_threads/
```

### Principais Módulos
- **contact**: Gerencia dados de contatos
- **conversations**: Estado de conversas
- **search**: Busca global
- **widget-preview**: Preview do widget
- **captain**: AI assistant state

---

## 7. Composables Vue 3 (React-like Hooks)

```
app/javascript/dashboard/composables/
├── useAccount.js              # Account/workspace hooks
├── useStore.js                # Vuex store composable
├── useFontSize.js             # Font size preference
├── useUISettings.js           # UI settings
├── useNotifications.js        # Notification state
└── [other composables]
```

---

## 8. Sistema de Jobs (Sidekiq)

```
app/jobs/
├── auto_assignment_job.rb         # Auto-assign conversations
├── conversation_jobs/
│   ├── auto_resolve_job.rb
│   ├── update_labels_job.rb
│   └── mark_as_resolved_job.rb
├── contact_jobs/
│   ├── destroy_job.rb
│   ├── merge_job.rb
│   └── data_import_job.rb
├── message_jobs/
│   ├── persist_job.rb
│   ├── send_on_facebook_job.rb
│   ├── send_email_job.rb
│   └── [channel-specific]
├── notification_jobs/
├── webhooks_job.rb                # Webhook execution
└── [other async tasks]
```

### Configuração
- **Procfile.dev**: `worker: bundle exec sidekiq -C config/sidekiq.yml`
- **Cron Jobs**: Configurados em `config/schedule.yml`
- **Concurrency**: Configurável no `config/sidekiq.yml`

---

## 9. Sistema de Testes

### Backend (RSpec)
```bash
# Setup
bundle exec rspec spec/path/to/file_spec.rb

# Single test
bundle exec rspec spec/path/to/file_spec.rb:LINE_NUMBER

# Coverage
bundle exec rspec --coverage
```

**Estrutura**:
```
spec/
├── controllers/        # Controller tests
├── models/            # Model tests
├── services/          # Service tests
├── policies/          # Authorization tests
├── requests/          # Integration/API tests
├── jobs/              # Async job tests
├── factories/         # FactoryBot definitions
├── fixtures/          # Test data
└── rails_helper.rb    # RSpec configuration
```

**Tecnologias**:
- RSpec Rails
- FactoryBot
- Shoulda Matchers
- WebMock (HTTP mocking)
- TestProf (test optimization)
- SimpleCov (coverage)

### Frontend (Vitest)
```bash
# Watch mode
pnpm test:watch

# Single run
pnpm test

# Coverage
pnpm test:coverage
```

**Configuração**:
- `vitest.setup.js`
- jsdom environment
- Vue Test Utils

---

## 10. Configuração de Build

### Vite (Frontend Build)
```bash
# Dev server
bin/vite dev

# Production build
bin/vite build

# Library mode (SDK)
BUILD_MODE=library bin/vite build
```

**Configuração** (`vite.config.ts`):
- Plugin: `vite-plugin-ruby`
- Framework: Vue 3
- Library mode para SDK
- Aliases para importações

### Tailwind CSS
```
tailwind.config.js
- Dark mode: class-based
- Content scanning: /app/javascript, /app/views
- Extensões: Custom typography, icons
```

---

## 11. CI/CD Pipeline

### CircleCI (``.circleci/config.yml`)
**Jobs**:
1. **build**: Instala dependências, roda linters
2. **test_ruby**: Roda RSpec com paralelização
3. **test_js**: Roda Vitest
4. **lint**: ESLint + RuboCop
5. **swagger**: Verifica especificação API

**Workflows**:
- Roda em push para branches e PRs
- Paralelização: 4 executores
- Coverage tracking

---

## 12. Docker Setup

### Desenvolvimento (`docker-compose.yaml`)
```yaml
Services:
  rails:          # Rails server (porta 3000)
  sidekiq:        # Job worker
  vite:           # Dev server (porta 3036)
  postgres:       # Database (pgvector)
  redis:          # Cache/queue
  mailhog:        # Email testing
```

### Dockerfiles
- `docker/Dockerfile`: Imagem base
- `docker/dockerfiles/rails.Dockerfile`: Rails específico
- `docker/dockerfiles/vite.Dockerfile`: Build frontend

---

## 13. Sistema de Features (Feature Flags)

### Configuração
`config/features.yml` - Define features com:
- `name`: Identificador interno
- `display_name`: Nome na UI
- `enabled`: Default enabled/disabled
- `premium`: Requer plano premium
- `deprecated`: Marcado como obsoleto

### Uso Backend
```ruby
if account.feature_enabled?(:agent_bots)
  # Enable feature
end
```

### Uso Frontend
Via API ou Vuex store

---

## 14. Padrões de Extensão (Enterprise)

### Mecanismo de Overlay
```ruby
# lib/enterprise.rb
# Enterprise carrega overlay de:
# - Models (prepend)
# - Services (prepend_mod_with)
# - Controllers
# - Policies
# - Jobs

# Exemplo:
# enterprise/app/services/conversations/conversation_service.rb
# Estende app/services/conversations/conversation_service.rb
```

### Padrões de Extensão
1. **Prepend Module**: Insere método antes do original
   ```ruby
   Integrations::Openai::ProcessorService.prepend_mod_with(
     'Integrations::OpenaiProcessorService'
   )
   ```

2. **Extension Points**: Hooks e callbacks
   ```ruby
   prepend_mod_with 'CustomServiceExtension'
   ```

3. **View Inheritance**: Enterprise views override
   ```
   enterprise/app/views/ (takes precedence)
   app/views/
   ```

---

## 15. Internacionalização (i18n)

### Backend (en.yml)
Localizado em `config/locales/en.yml`

### Frontend (en.json)
Localizado em `app/javascript/*/i18n/en.json`

### Integração Crowdin
Gerenciada em `crowdin.yml`
- Backend → en.yml
- Frontend → en.json

---

## 16. Canais de Integração

### Estrutura de Canais
```
app/models/channel/         # Channel models
app/services/[channel]/     # Channel-specific logic
app/jobs/[channel]_jobs/    # Channel async tasks
app/controllers/[channel]/  # Webhook receivers

Exemplos:
- Email (IMAP, SMTP, Action Mailbox)
- Facebook (facebook-messenger gem)
- Instagram (koala gem)
- Twitter/X (twitty gem)
- WhatsApp (Twilio)
- Telegram
- LINE
- SMS (Twilio)
- Web Widget
```

---

## 17. WebSocket em Tempo Real (Action Cable)

### Canais
```ruby
# app/channels/room_channel.rb
# Broadcasts:
# - conversation.created
# - message.created
# - conversation.updated
# - agent.connected
# - agent.disconnected
```

### Frontend Subscription
Via `helper/actionCable.js`

---

## 18. Guia de Desenvolvimento

### Setup Inicial
```bash
# Instalar dependências
bundle install
pnpm install

# Preparar banco de dados
bin/rails db:create
bin/rails db:migrate
bin/rails db:seed

# Rodar projeto
pnpm dev          # Recomendado (Vite dev server + Rails)
# ou
overmind start -f ./Procfile.dev
```

### Linting & Formatting
```bash
# JavaScript/Vue
pnpm eslint       # Check
pnpm eslint:fix   # Fix

# Ruby
bundle exec rubocop -a

# Prettier (auto)
```

### Testes
```bash
# Ruby
bundle exec rspec spec/models/conversation_spec.rb
bundle exec rspec spec/models/conversation_spec.rb:42

# JavaScript
pnpm test:watch

# Coverage
pnpm test:coverage
```

### Debugging
```bash
# Backend
make debug
# ou
overmind connect backend

# Worker
make debug_worker
# ou
overmind connect worker
```

---

## 19. Padrões de Código

### Ruby
- **Naming**: snake_case (variáveis, métodos), PascalCase (classes)
- **Max Length**: 150 caracteres (RuboCop config)
- **Models**: Validações, índices, scopes
- **Services**: Encapsulam lógica de negócio
- **Concerns**: Mixins reutilizáveis
- **Custom Exceptions**: `lib/custom_exceptions/`

### Vue 3
- **Composition API**: Obrigatório com `<script setup>`
- **Naming**: PascalCase (components), camelCase (props/events)
- **No bare strings**: Usar i18n sempre
- **Styling**: Tailwind only (sem CSS customizado)
- **Props Validation**: PropTypes quando necessário

---

## 20. Arquivos de Configuração Importantes

| Arquivo | Propósito |
|---------|-----------|
| `Gemfile` | Dependências Ruby |
| `package.json` | Dependências Node |
| `.eslintrc.js` | Lint configuration |
| `tailwind.config.js` | Tailwind customization |
| `vite.config.ts` | Build configuration |
| `.env.example` | Environment variables |
| `config/routes.rb` | API routes |
| `config/sidekiq.yml` | Job queue config |
| `config/features.yml` | Feature flags |
| `config/schedule.yml` | Cron jobs |
| `Procfile.dev` | Dev processes |
| `docker-compose.yaml` | Docker setup |
| `.circleci/config.yml` | CI/CD pipeline |

---

## 21. Principais Serviços (Business Logic)

```
app/services/
├── BaseService                    # Base abstrata
├── accounts/
│   ├── CreateService
│   └── UpdateService
├── conversations/
│   ├── ConversationService (core)
│   ├── CreateService
│   ├── UpdateService
│   ├── FilterService
│   └── BulkActionService
├── messages/
│   ├── MessageService (core)
│   ├── CreateService
│   ├── UpdateService
│   └── NotificationService
├── contacts/
│   ├── ContactService (core)
│   ├── CreateService
│   ├── MergeService
│   └── DataImportService
├── auto_assignment/
│   └── AutoAssignmentService
├── automation_rules/
│   └── AutomationRuleService
├── email/
│   ├── InboundEmailService
│   └── OutboundEmailService
├── [channel_services]/
│   └── [Integrações específicas]
└── llm_formatter/
    └── LLMFormatterService (AI)
```

---

## 22. Guia de Enterprise Edition

### Locais-chave
- `enterprise/app/`: Overlay de código
- `enterprise/lib/`: Utilidades enterprise
- `enterprise/lib/captain/`: AI Assistant

### Padrões
1. **Não forçar fork do OSS** - Usar extension points
2. **Compatibilidade backwards** - Manter request/response contracts
3. **Feature flags** - Isolar features enterprise
4. **Tests**: `spec/enterprise/` espelhando OSS

### Checklist para Mudanças
1. Procurar por arquivos relacionados em `app/` e `enterprise/`
2. Adicionar override em `enterprise/` se necessário
3. Usar hooks/callbacks em vez de hardcoding
4. Atualizar testes em ambos os lugares
5. Manter schemas de API compatíveis

---

## 23. Observabilidade & Monitoramento

### APM Integrado
- Datadog
- Elastic APM
- New Relic
- Scout

### Error Tracking
- Sentry (com rails, sidekiq, frontend)

### Logs
- Rails logger (configurable)
- Lograge para structured logging

### Métricas
- Sidekiq via New Relic/Datadog
- Custom metrics via Statsd

---

## 24. Performance & Scaling

### Database
- Índices estratégicos em models
- Query optimization com SearchKick
- Vector similarity (pgvector) para LLM
- Connections pooling (Puma)

### Cache
- Redis para sessions, cache, queues
- Fragment caching em views
- Cache keys em models

### Frontend
- Code-splitting via Vite
- Lazy loading de componentes
- Virtual scrolling (vue-virtual-scroller)

---

## 25. Segurança

### Autenticação
- Devise com 2FA
- Token Auth (JWT)
- SSO (OAuth2, SAML)

### Autorização
- Pundit policies
- Role-based access
- Account scoping

### Data Protection
- Active Record Encryption (para MFA)
- Sanitização de input (DOMPurify)
- CSRF protection
- Rate limiting (rack-attack)

### Compliance
- GDPR contact deletion
- Data export
- Audit logs

---

## 26. Links & Referências

- **Help Center**: https://www.chatwoot.com/help-center
- **GitHub**: https://github.com/chatwoot/chatwoot
- **Docs**: https://chatwoot.help/hc/handbook
- **Issues**: GitHub Issues
- **Roadmap**: https://roadmap.chatwoot.com

---

## Resumo Arquitetural

**Chatwoot** segue padrão moderno fullstack:

1. **Backend Rails**: Monólito escalável com serviços, jobs async, múltiplos canais
2. **Frontend Vue 3**: SPA moderna com Composition API, Vuex, Tailwind
3. **Real-time**: Action Cable WebSockets
4. **Integrations**: Plugin architecture para múltiplos canais
5. **Enterprise**: Overlay pattern com extension points
6. **DevOps**: Docker, K8s-ready, CI/CD via CircleCI

Pronto para suportar equipes de suporte ao cliente de qualquer tamanho.

