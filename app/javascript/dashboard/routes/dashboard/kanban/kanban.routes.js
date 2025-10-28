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
