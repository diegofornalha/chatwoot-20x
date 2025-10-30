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
