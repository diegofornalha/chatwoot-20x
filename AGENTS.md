# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Chatwoot is a Rails 7.1 + Vue 3 customer engagement platform with omnichannel support, AI agent (Captain), and enterprise features. Version v4.7.0.

## Build / Test / Lint

### Setup & Run
- **Install dependencies**: `bundle install && pnpm install`
- **Database setup**: `make db` or `bundle exec rails db:chatwoot_prepare`
- **Run development**: `make run` or `overmind start -f Procfile.dev`
- **Alternative dev**: `pnpm dev` (runs Procfile.dev)
- **Force restart**: `make force_run` (kills existing processes)
- **Quick dependency update**: `make burn` (bundle + pnpm install)

### Testing
- **Ruby tests**: `bundle exec rspec spec/path/to/file_spec.rb`
- **Single test**: `bundle exec rspec spec/path/to/file_spec.rb:LINE_NUMBER`
- **JS tests**: `pnpm test` or `pnpm test:watch`
- **E2E tests**: `pnpm cypress:open` (interactive) or `pnpm cypress:run`

### Linting
- **Ruby**: `bundle exec rubocop -a` (auto-fix) or `bundle exec rubocop`
- **JS/Vue**: `pnpm eslint:fix` (auto-fix) or `pnpm eslint`
- **Check all**: Run both before commits

### Debug
- **Rails console**: `make console` or `bundle exec rails console`
- **Debug backend**: `make debug` (connects to Overmind backend)
- **Debug worker**: `make debug_worker` (connects to Sidekiq worker)

## Architecture

### Stack
- **Backend**: Rails 7.1, PostgreSQL, Redis, Sidekiq, Action Cable
- **Frontend**: Vue 3 (Composition API), Vite, Tailwind CSS, Vuex
- **Testing**: RSpec, Vitest, Cypress
- **CI/CD**: CircleCI with parallelization

### Directory Structure
```
app/
├── controllers/        # API (v1) and web controllers
├── models/            # ActiveRecord models
├── services/          # Business logic services
├── jobs/              # Sidekiq background jobs
├── mailers/           # Email templates
├── javascript/        # Frontend Vue 3 application
│   ├── dashboard/     # Main dashboard app
│   ├── widget/        # Embeddable chat widget
│   └── shared/        # Shared components
├── views/             # Rails views (minimal, mostly API)
└── channels/          # Action Cable channels

enterprise/            # Enterprise Edition overlay
├── app/              # Overrides/extends OSS code
└── spec/             # Enterprise-specific tests

lib/
├── integrations/     # Channel integrations
└── custom_exceptions/ # Custom error classes

spec/                 # RSpec tests
└── cypress/          # E2E tests
```

### Core Models
- **Account**: Multi-tenant organization
- **User**: Agent/admin with roles
- **Contact**: Customer profile
- **Conversation**: Thread of messages
- **Message**: Individual message in conversation
- **Inbox**: Channel configuration (Email, WhatsApp, etc.)
- **Channel**: Integration type (Email, Api, Facebook, etc.)

## Code Style & Patterns

### Ruby
- Follow RuboCop rules (150 char line limit)
- Use compact module/class definitions
- Strong parameters in controllers
- Service objects in `app/services/`
- Custom exceptions in `lib/custom_exceptions/`
- Validate presence/uniqueness, add indexes

### Vue/JavaScript
- **Always use Composition API** with `<script setup>` at the top
- ESLint with Airbnb base + Vue 3 recommended
- Component names: PascalCase
- Events: camelCase
- PropTypes for all props
- No bare strings - use i18n

### Styling
- **Tailwind CSS only** - NO custom CSS, NO scoped styles, NO inline styles
- Colors defined in `tailwind.config.js`
- Use utility classes exclusively

### General Patterns
- MVP approach - least code, happy path first
- Remove dead/unused code
- Single implementation - don't write multiple versions
- Break complex tasks into testable units
- Avoid unnecessary defensive programming

## Frontend State Management

### Vuex Store Modules
- `accounts/`: Account settings
- `conversations/`: Conversation management
- `contacts/`: Contact data
- `search/`: Global search
- `captain/`: AI agent state

### Key Composables
- `useKeyboardEvents()`: Keyboard shortcuts
- `useAudioPlayer()`: Notification sounds
- `useAlert()`: Toast notifications
- `useBanner()`: Banner notifications

## API Structure

- **Version**: v1 (`/api/v1/`)
- **Auth**: Bearer token, JWT, API key
- **Format**: JSON
- **Pagination**: `page` parameter
- **Main endpoints**:
  - `/api/v1/accounts/{id}/conversations`
  - `/api/v1/accounts/{id}/contacts`
  - `/api/v1/accounts/{id}/messages`
  - `/api/v1/accounts/{id}/inboxes`

## Background Jobs (Sidekiq)

### Key Job Types
- `MessageTemplates::HookExecutionService`: Webhook processing
- `Conversations::ActivityMessageJob`: Activity tracking
- `ReportingEventJob`: Analytics events
- `Inboxes::FetchImapEmailsJob`: Email sync
- `Internal::CheckNewVersionsJob`: Version checks

### Queues
- `critical`: High priority
- `default`: Normal priority
- `low`: Background tasks
- `mailers`: Email delivery
- `scheduled`: Cron jobs

## Enterprise Edition

### Important
Chatwoot has an Enterprise overlay under `enterprise/` that extends OSS code.

### Development Checklist
1. **Before editing**: Search in both `app/` and `enterprise/` trees
2. **Check for overrides**: `enterprise/app/` may override OSS files
3. **Extension points**: Use `prepend_mod_with` for clean extensions
4. **Compatibility**: Keep public APIs stable between OSS/EE
5. **Mirror changes**: Update both trees when moving/renaming
6. **Tests**: Add EE specs under `spec/enterprise/`

### Enterprise Patterns
- Override files: `enterprise/app/controllers/...`
- Module prepending: `prepend_mod_with('Enterprise::ModelName')`
- Feature flags: Check `config/features.yml`
- Plan-specific: Use configuration, not hardcoding

## Integrations & Channels

### Supported Channels
- **Email**: IMAP/SMTP
- **API**: Programmable channel
- **Website**: Live chat widget
- **Facebook**: Messenger integration
- **Instagram**: Direct messages
- **WhatsApp**: Business API/360Dialog/Twilio
- **Telegram**: Bot integration
- **Twitter**: Direct messages
- **Line**: Messaging API
- **SMS**: Twilio/Bandwidth
- **Microsoft Teams**: Bot framework

### Integration Structure
```ruby
class Integrations::Slack::IncomingMessageBuilder
  # Processes incoming webhooks
end

class Integrations::Dialogflow::ProcessorService
  # Handles bot responses
end
```

## Translations

- **Backend i18n**: Only update `config/locales/en.yml`
- **Frontend i18n**: Only update `app/javascript/dashboard/i18n/locale/en/...json`
- **Community handles**: Other languages via Crowdin
- **Never edit**: Non-English locale files

## Development Commands

### Database
```bash
make db_create      # Create database
make db_migrate     # Run migrations
make db_seed        # Seed data
make db_reset       # Drop and recreate
make db             # Full setup (create, migrate, seed)
```

### Docker
```bash
docker-compose up                    # Start all services
docker-compose exec rails bundle exec rails console  # Rails console
docker-compose exec rails bundle exec rspec         # Run tests
```

### Common Tasks
```bash
# Run single migration
bundle exec rails db:migrate:up VERSION=20240101000000

# Rollback migration
bundle exec rails db:rollback

# Check routes
bundle exec rails routes | grep conversations

# Clear cache
bundle exec rails cache:clear

# Sidekiq console
bundle exec rails sidekiq:console
```

## Testing Patterns

### RSpec
```ruby
# Use factories
let(:account) { create(:account) }
let(:user) { create(:user, account: account) }

# Test controllers
expect(response).to have_http_status(:success)
expect(json_response['id']).to eq(conversation.id)

# Test services
expect(service.perform).to eq(expected_result)
```

### Vitest
```javascript
// Use test utils
import { mount } from '@vue/test-utils';
import { createStore } from 'vuex';

// Mock API calls
vi.mock('dashboard/api/conversations');

// Test components
expect(wrapper.find('.conversation').exists()).toBe(true);
```

## Performance Considerations

### Database
- Add indexes for foreign keys and lookup fields
- Use `includes()` to avoid N+1 queries
- Batch operations with `find_each`
- Cache expensive queries with Rails.cache

### Frontend
- Lazy load routes and components
- Use virtual scrolling for long lists
- Debounce search inputs
- Optimize bundle with Vite code splitting

### Background Jobs
- Use appropriate queue priorities
- Implement idempotency
- Add retry logic with exponential backoff
- Monitor queue depths

## Security

### Authentication
- Devise for user auth
- JWT tokens for API
- API keys for integrations
- 2FA support available

### Authorization
- Pundit policies for permissions
- Role-based access (agent, admin)
- Account-level isolation
- Audit logs for sensitive actions

## Deployment

### Environment Variables
- `RAILS_ENV`: production/staging/development
- `DATABASE_URL`: PostgreSQL connection
- `REDIS_URL`: Redis connection
- `FRONTEND_URL`: Application URL
- `RAILS_LOG_TO_STDOUT`: Enable for containers
- See `.env.example` for complete list

### Health Checks
- `/health_check` - Application health
- `/health_check/database` - Database connectivity
- `/health_check/redis` - Redis connectivity

## Debugging Tips

### Rails
- Use `byebug` or `binding.pry` for breakpoints
- Check `log/development.log` for errors
- Use `rails console` for data inspection
- SQL logging: `ActiveRecord::Base.logger = Logger.new(STDOUT)`

### Vue
- Vue DevTools for component inspection
- `console.log()` with `debugger` statements
- Network tab for API debugging
- Vuex DevTools for state inspection

### Sidekiq
- Web UI at `/sidekiq` (admin only)
- Check `log/sidekiq.log` for job errors
- Retry failed jobs from web UI
- Monitor Redis memory usage

## Important Files

- `Procfile.dev`: Development process definitions
- `config/database.yml`: Database configuration
- `config/sidekiq.yml`: Job queue configuration
- `config/features.yml`: Feature flags
- `tailwind.config.js`: Tailwind customization
- `vite.config.ts`: Build configuration
- `.circleci/config.yml`: CI pipeline
- `docker-compose.yaml`: Local Docker setup