import { ArrowRight, ChartNoAxesCombined } from 'lucide-react';
import { Link } from 'react-router';
import { PageContainer } from '#components/page-container';
import { layout } from './model.js';
import './research.css';

export default function ResearchHome() {
  const companies = layout.menu.flatMap((group) => {
    const dashboard = group.items?.find((entry) => entry.title === '驾驶舱');
    return dashboard ? [{ name: group.title, id: dashboard.id }] : [];
  });
  const guide = layout.menu.find((group) => group.title === '框架与后台')?.items?.find((entry) => entry.title === '使用说明');
  return <div className="research-home-surface"><PageContainer>
    <h1 className="text-2xl font-semibold">价值投资研究工作台</h1>
    <ul className="mt-5 grid gap-3 sm:grid-cols-2 xl:grid-cols-3">
      {companies.map(({ id, name }) => <li key={id}>
        <Link to={`/research/${id}`} className="flex items-center gap-3 rounded-lg border bg-card p-4 hover:bg-accent">
          <ChartNoAxesCombined className="size-4 text-primary" />
          <span className="grow">{name}</span>
          <ArrowRight className="size-4 text-muted-foreground" />
        </Link>
      </li>)}
    </ul>
    {guide && <Link className="mt-5 inline-block text-sm text-primary underline" to={`/research/${guide.id}`}>使用说明</Link>}
  </PageContainer></div>;
}
