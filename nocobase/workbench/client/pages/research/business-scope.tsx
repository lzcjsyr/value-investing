import { useApiClient } from '@nocobase/app-client';
import { Alert, Segmented, Select } from 'antd';
import { useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router';
import { failure, layout, list, type Page, type Row } from './model.js';

export type ResearchBusiness = Row & { id: string | number; company_id: string | number; code: string; name: string; research_market: string };

export function useBusinessScope(config?: Page['businessAnalysis'], revision = 0) {
  const api = useApiClient();
  const [params, setParams] = useSearchParams();
  const companyCode = config?.companyCode;
  const [state, setState] = useState<{ companyCode: string; businesses?: ResearchBusiness[]; error?: unknown }>();
  const requestedCode = params.get('business');
  const storageKey = `research-business:${companyCode}`;

  useEffect(() => {
    if (!companyCode) return;
    let active = true;
    void list(api, 'vi_business', {
      filter: { company_id: { $eq: { companyCode } }, research_market: { $notEmpty: true } },
      appends: ['competition_facts', 'competition_metrics'],
      sort: ['sort', 'id'],
      pageSize: 100,
    }).then(({ data }) => {
      if (active) setState({ companyCode, businesses: (data as ResearchBusiness[]).filter((item) => item.research_market.trim()) });
    }, (error: unknown) => { if (active) setState({ companyCode, error }); });
    return () => { active = false; };
  }, [api, companyCode, revision]);

  const current = state && state.companyCode === companyCode ? state : undefined;
  const businesses = current?.businesses;
  const rememberedCode = companyCode ? sessionStorage.getItem(storageKey) : null;
  const business = businesses?.find(({ code }) => code === (requestedCode ?? rememberedCode)) ?? businesses?.[0];

  useEffect(() => {
    if (!business) return;
    sessionStorage.setItem(storageKey, business.code);
    if (requestedCode !== business.code) {
      setParams((previous) => {
        const next = new URLSearchParams(previous);
        next.set('business', business.code);
        return next;
      }, { replace: true });
    }
  }, [business, requestedCode, setParams, storageKey]);

  const select = (code: string) => {
    setParams((previous) => {
      const next = new URLSearchParams(previous);
      next.set('business', code);
      return next;
    });
  };
  return { business, businesses, select, error: current?.error };
}

export function BusinessScopeHeader({ id, config, scope }: { id: string; config: NonNullable<Page['businessAnalysis']>; scope: ReturnType<typeof useBusinessScope> }) {
  const { business, businesses, select, error } = scope;
  if (error) return <div className="research-business-alert"><Alert type="error" showIcon message="业务范围读取失败" description={failure(error)} /></div>;
  if (!businesses) return null;
  if (!business) return <div className="research-business-alert"><Alert type="info" showIcon message="请在「商业模式 → 明细（编辑）→ 业务范围」填写竞争市场。"
    action={<Link to={`/research/${layout.pages[id].title === '商业模式' ? id : config.relatedPageId}?tab=business`}>维护业务范围</Link>} /></div>;
  if (businesses.length <= 1) return null;
  const options = businesses.map(({ code, name }) => ({ value: code, label: name }));
  return <div className="research-business-choice">
    <span>业务</span>
    {options.length <= 3 ? <Segmented aria-label="选择业务" value={business.code} options={options} onChange={select} />
      : <Select aria-label="选择业务" showSearch optionFilterProp="label" value={business.code} options={options} onChange={select} />}
  </div>;
}
