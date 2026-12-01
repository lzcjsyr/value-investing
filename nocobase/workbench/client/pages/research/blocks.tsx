import { useApiClient, type ApiClient } from '@nocobase/app-client';
import * as antd from 'antd';
import React, { useEffect, useState } from 'react';
import { useHref } from 'react-router';
import ReactECharts from 'echarts-for-react';
import { failure, list, save, type Row, type ScriptContext } from './model.js';

const modules = import.meta.glob<{ default: (ctx: ScriptContext) => unknown }>('./blocks/*.jsx');

function load(key: string) {
  const loader = modules[`./blocks/${key}.jsx`];
  if (!loader) throw new Error('页面模块不存在');
  return loader();
}

function resourceAdapter(api: ApiClient) {
  let name = '';
  let input: Row = {};
  let rows: Row[] = [];
  return {
    setResourceName(value: string) { name = value; input = {}; },
    setFilter(filter: Row) { input.filter = filter; },
    setAppends(appends: string[]) { input.appends = appends; },
    setPageSize(size: number) { input.pageSize = size; },
    async refresh() { rows = (await list(api, name, input)).data; },
    getData() { return rows; },
    async update(id: number, values: Row) { return save(api, name, values, id); },
  };
}

export function ScriptBlock({ script, record, inline, companyCode }: { script: string; record?: Row; inline?: boolean; companyCode?: string }) {
  const api = useApiClient();
  const pagePrefix = useHref('/research/');
  const [state, setState] = useState<{ node?: React.ReactNode; error?: unknown }>({});
  useEffect(() => {
    let active = true;
    setState({});
    const context: ScriptContext = {
      libs: { React, antd },
      pagePrefix,
      render(node) { if (active) setState({ node }); },
      makeResource: () => resourceAdapter(api),
      async getVar(path) {
        if (path === 'ctx.popup.record') return record;
        if (path === 'ctx.popup.companyCode') return companyCode;
        if (path === 'ctx.record.trend') return record?.trend;
        if (path === 'ctx.role') return 'root';
        return undefined;
      },
      async request({ url, params = {}, data = {} }) {
        const [name, operation] = url.split(':');
        if (url === 'collection:status') return { data: await api.request({ path: '/research/collection/status' }) };
        const input = { ...params };
        if (typeof input.filter === 'string') input.filter = JSON.parse(input.filter);
        if (operation === 'list') return { data: await list(api, name, input) };
        if (operation === 'get') {
          return { data: await api.request({ path: `/research/data/${name}/get`, method: 'POST', json: { ...input, id: input.filterByTk } }) };
        }
        if (operation === 'create') return { data: await save(api, name, data) };
        throw new Error('页面请求类型不存在');
      },
    };
    void load(script).then((module) => module.default(context)).catch((error: unknown) => {
      if (active) setState({ error });
    });
    return () => { active = false; };
  }, [api, companyCode, pagePrefix, record, script]);
  if (state.error) return <antd.Alert type="error" message={failure(state.error)} />;
  if (!('node' in state)) return inline ? <span>…</span> : <antd.Spin />;
  return inline ? <>{state.node}</> : <div className="research-script">{state.node}</div>;
}

export function ChartBlock({ id, script, title }: { id: string; script: string; title?: string }) {
  const api = useApiClient();
  const [state, setState] = useState<{ option?: object; error?: unknown }>({});
  useEffect(() => {
    let active = true;
    setState({});
    void Promise.all([load(script), api.request<{ data: Row[] }>({ path: `/research/chart/${id}` })])
      .then(([module, response]) => {
        const option = module.default({ data: { objects: response.data } }) as object;
        if (active) setState({ option: option || {} });
      }).catch((error: unknown) => { if (active) setState({ error }); });
    return () => { active = false; };
  }, [api, id, script]);
  return <antd.Card title={title} size="small">
    {state.error ? <antd.Alert type="error" message={failure(state.error)} />
      : state.option ? <ReactECharts option={state.option} style={{ height: 312, width: '100%' }} />
      : <antd.Spin />}
  </antd.Card>;
}
