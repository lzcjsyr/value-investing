import type { Application } from '@nocobase/app-server/application';
import type { AppRouteContribution } from '@nocobase/app-server/router';

import research from './research.js';

const routes: readonly AppRouteContribution<Application>[] = [research];

export default routes;
