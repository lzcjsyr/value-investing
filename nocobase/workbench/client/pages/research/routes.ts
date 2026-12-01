import { defineAppRoutes, type AppClientRouteDefinition } from '@nocobase/app-client/plugins';
import { Building2, ChartNoAxesCombined, Database, FileText, Globe2, Settings2 } from 'lucide-react';
import { layout, type Menu } from './model.js';

function route(entry: Menu): AppClientRouteDefinition {
  const icon = entry.title === '宏观数据' ? Globe2 : entry.title === '框架与后台' ? Settings2
    : entry.title === '驾驶舱' ? ChartNoAxesCombined : entry.title === '经营与财务' ? Database
    : entry.items ? Building2 : FileText;
  const meta = { title: entry.title };
  const base = { name: `research-${entry.id}`, navigation: { ...meta, icon }, breadcrumb: meta, auth: 'required' as const };
  return entry.items
    ? { ...base, children: entry.items.map(route) }
    : { ...base, path: `/research/${entry.id}`, componentLoader: () => import('./index.js') };
}

export default defineAppRoutes(layout.menu.map(route));
