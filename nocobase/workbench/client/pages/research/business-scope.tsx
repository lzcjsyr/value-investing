import { useApiClient } from '@nocobase/app-client';
import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Popover, Segmented, Select } from 'antd';
import { useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router';
import { failure, layout, list, type Page, type Row } from './model.js';

export type ResearchBusiness = Row & { id: string | number; company_id: string | number; code: string; name: string; in_analysis: boolean; boundary?: string | null };

async function loadBusinesses(api: ReturnType<typeof useApiClient>, companyCode: string) {
  const pageSize = 100;
  const businesses: ResearchBusiness[] = [];
  for (let page = 1; ; page += 1) {
    const { data } = await list(api, 'vi_business', {
      filter: { company_id: { $eq: { companyCode } } },
      sort: ['sort', 'id'], page, pageSize,
    });
    businesses.push(...data as ResearchBusiness[]);
    if (data.length < pageSize) return businesses;
  }
}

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
    void loadBusinesses(api, companyCode).then((businesses) => {
      if (active) setState({ companyCode, businesses });
    }, (error: unknown) => { if (active) setState({ companyCode, error }); });
    return () => { active = false; };
  }, [api, companyCode, revision]);

  const current = state && state.companyCode === companyCode ? state : undefined;
  const businesses = current?.businesses;
  const analyzed = businesses?.filter(({ in_analysis }) => in_analysis === true) ?? [];
  const excluded = businesses?.filter(({ in_analysis }) => in_analysis === false) ?? [];
  const rememberedCode = companyCode ? sessionStorage.getItem(storageKey) : null;
  const business = analyzed.find(({ code }) => code === requestedCode)
    ?? analyzed.find(({ code }) => code === rememberedCode) ?? analyzed[0];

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
  return { business, businesses, analyzed, excluded, select, error: current?.error };
}

export function BusinessScopeHeader({ id, config, scope }: { id: string; config: NonNullable<Page['businessAnalysis']>; scope: ReturnType<typeof useBusinessScope> }) {
  const { t } = useTranslation();
  const [openBoundary, setOpenBoundary] = useState<string>();
  const { business, businesses, analyzed, excluded, select, error } = scope;
  if (error) return <div className="research-business-alert"><Alert type="error" showIcon message={t('researchAnalysis.businessLoadFailed')} description={failure(error)} /></div>;
  if (!businesses) return null;
  if (businesses.length === 1 && business) return null;
  const editor = `/research/${layout.pages[id].title === '商业模式' ? id : config.relatedPageId}?tab=business`;
  const options = analyzed.map(({ code, name }) => ({ value: code, label: name }));
  return <div className="research-business-scope">
    {business && <div className="research-business-choice">
      <span>{t('researchAnalysis.businessLabel')}</span>
      {options.length <= 3 ? <Segmented aria-label={t('researchAnalysis.selectBusiness')} value={business.code} options={options} onChange={select} />
        : <Select aria-label={t('researchAnalysis.selectBusiness')} showSearch optionFilterProp="label" value={business.code} options={options} onChange={select} />}
    </div>}
    {businesses.length > 0 && <div className="research-business-split">
      <span>{t('researchAnalysis.businessSplit', { count: businesses.length })}</span>
      {excluded.map(({ code, name, boundary }) => <Popover key={code} trigger="click" open={openBoundary === code}
        onOpenChange={(open) => setOpenBoundary((current) => open ? code : current === code ? undefined : current)}
        title={t('researchAnalysis.businessBoundary')} content={<div className="research-business-boundary-popover">
          <p>{boundary?.trim() || t('researchAnalysis.businessBoundaryEmpty')}</p>
          <Link to={editor} onClick={() => setOpenBoundary(undefined)}>{t('researchAnalysis.manageBusinessScope')}</Link>
        </div>}>
        <button type="button" aria-expanded={openBoundary === code} className="research-business-excluded">{t('researchAnalysis.businessExcluded', { name })}</button>
      </Popover>)}
    </div>}
    {!business && <Alert type="info" showIcon message={t('researchAnalysis.businessEmpty')}
      action={<Link to={editor}>{t('researchAnalysis.manageBusinessScope')}</Link>} />}
  </div>;
}
