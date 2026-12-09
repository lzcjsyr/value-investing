import { useApiClient, type ApiClient } from '@nocobase/app-client';
import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Button, Card, Checkbox, Descriptions, Form, Input, InputNumber, Modal, Segmented, Select, Space, Table, Tag, type TableColumnsType } from 'antd';
import { Check, CircleHelp, Copy } from 'lucide-react';
import { useEffect, useMemo, useRef, useState } from 'react';
import { Link, useLocation, useSearchParams } from 'react-router';
import { ScriptBlock } from './blocks.js';
import { catalog, failure, list, remove, save, type Field, type Row, type TableBlock } from './model.js';
import { factLink, metricCodeFilter, metricDisplayCode, metricLink, shortRefCode } from './reference-links.js';

import { TableNotes } from './table-notes.js';
import type { tableNote } from './table-notes-data.js';

type Dialog = { mode: 'view' | 'edit' | 'add'; row?: Row };
type Choice = { field: string; value: string };
type EnumOption = { label: string; value: string | number };

/** 环节记录的方向，缺失时返回 undefined（按外部环节处理）。 */
const stagePositionOf = (value: unknown) => (typeof (value as Row | undefined)?.position === 'string'
  ? String((value as Row).position) : undefined);
/** 环节 id 的字符串键，仅接受 string / number，其余视为未选。 */
const stageKeyOf = (value: unknown) => (typeof value === 'string' || typeof value === 'number'
  ? String(value) : '');

function valueLabel(value: unknown, field?: Field, long = false, currentPageId = ''): React.ReactNode {
  if (value === null || value === undefined || value === '') return '—';
  if (typeof value === 'boolean') return value ? '是' : '否';
  if (Array.isArray(value)) {
    return value.length ? <Space wrap>{value.map((item, i) => <Tag key={i}>{valueLabel(item, field, false, currentPageId)}</Tag>)}</Space> : '—';
  }
  if (typeof value === 'object') {
    const row = value as Row;
    if (field?.relation?.target === 'vi_source' && typeof row.code === 'string') {
      const title = [row.title, row.publisher].filter(Boolean).join(' · ');
      const tag = <Tag color="blue" title={title}>{row.code}</Tag>;
      return typeof row.url === 'string' && /^https?:\/\//i.test(row.url)
        ? <a href={row.url} target="_blank" rel="noreferrer">{tag}</a> : tag;
    }
    if (field?.relation?.target === 'vi_fact') {
      const label = String(row[field.relation.label] ?? row.title ?? row.code ?? row.id ?? '');
      const factNo = typeof row.code === 'string' ? row.code : '';
      const href = currentPageId ? factLink(currentPageId, row) : undefined;
      const tip = [factNo, label].filter(Boolean).join(' · ');
      const text = factNo ? `${shortRefCode(factNo)} · ${label}` : label;
      return href ? <Link className="research-ref-link" to={href} title={tip}>{text}</Link> : <span title={tip}>{text}</span>;
    }
    if (field?.relation?.target === 'vi_metric') {
      const label = String(row[field.relation.label] ?? row.name ?? row.code ?? row.id ?? '');
      const code = metricDisplayCode(row);
      const href = currentPageId ? metricLink(currentPageId, row) : undefined;
      const tip = [code, label].filter(Boolean).join(' · ');
      const text = code && row.company_id === null ? tip : label;
      return href ? <Link className="research-ref-link" to={href} title={tip}>{text}</Link> : <span title={tip}>{text}</span>;
    }
    if (field?.relation?.target === 'vi_value_chain' && typeof row.name === 'string') {
      const direction = typeof row.position === 'string' ? row.position : '';
      const participant = typeof row.participant === 'string' ? row.participant : '';
      return <span title={participant || row.name}>{[direction, row.name].filter(Boolean).join(' · ')}</span>;
    }
    const label = row[field?.relation?.label ?? 'name'] ?? row.title ?? row.code ?? row.id;
    return label == null ? JSON.stringify(row) : String(label);
  }
  if (field?.kind === 'percent' && Number.isFinite(Number(value))) return (Number(value) * 100).toLocaleString('zh-CN', { maximumFractionDigits: 4 }) + '%';
  const option = field?.options?.find((item) => item.value === value);
  if (option) return <Tag color={option.color}>{option.label}</Tag>;
  if (field?.decimals !== undefined && (typeof value === 'number' || typeof value === 'string')
    && Number.isFinite(Number(value))) {
    return Number(value).toLocaleString('zh-CN', {
      minimumFractionDigits: field.decimals,
      maximumFractionDigits: field.decimals,
    });
  }
  const text = String(value);
  if (field?.kind === 'url' && /^https?:\/\//i.test(text)) {
    return <a href={text} target="_blank" rel="noreferrer">打开来源</a>;
  }
  return long ? <span style={{ whiteSpace: 'pre-wrap', overflowWrap: 'anywhere' }}>{text}</span> : text;
}

function groupedValue(block: TableBlock, field: string, value: unknown) {
  const options = block.filters?.find((filter) => filter.field === field)?.options;
  return typeof value === 'string' ? options?.find((option) => option.values.includes(value))?.value ?? value : value;
}

function companyCode(scope?: Row): string | undefined {
  if (!scope) return undefined;
  const candidate = (scope.value as Row | undefined)?.companyCode;
  if (typeof candidate === 'string') return candidate;
  for (const node of (scope.items as Row[] | undefined) ?? []) {
    const code = companyCode(node);
    if (code) return code;
  }
  return undefined;
}

type InputFieldProps = {
  api: ApiClient; field: Field; owner: unknown; businessId?: unknown; recordId?: unknown;
  parentPosition?: '上游' | '下游'; currentCollection?: string;
  value?: unknown; onChange?: (value: unknown) => void; id?: string;
};

function RelationSelect({ api, field, owner, businessId, recordId, parentPosition, currentCollection, value, onChange, id }: InputFieldProps) {
  const relation = field.relation!;
  const target = catalog[relation.target];
  const [options, setOptions] = useState<EnumOption[]>([]);
  const [error, setError] = useState<unknown>();
  const [search, setSearch] = useState('');
  useEffect(() => {
    let active = true;
    const timer = setTimeout(() => {
      const conditions: Row[] = [];
      if (owner != null && target.writable.includes('company_id')) {
        conditions.push(relation.target === 'vi_metric'
          ? { $or: [{ company_id: owner }, { company_id: null }] }
          : { company_id: owner });
      }
      if (relation.target === 'vi_value_chain') {
        if (businessId == null) {
          setOptions([]);
          return;
        }
        conditions.push({ business_id: businessId });
        // Only a chain node's own parent picker excludes itself; an entity may point at any node of its business.
        if (currentCollection === 'vi_value_chain' && recordId != null) conditions.push({ id: { $ne: recordId } });
        if (parentPosition) conditions.push({ position: parentPosition });
      }
      const label = relation.label;
      if (search.trim() && target.fields[label] && !target.fields[label].relation) {
        const keyword = search.trim();
        if (relation.target === 'vi_fact' || relation.target === 'vi_metric') {
          const codeFilter = relation.target === 'vi_metric'
            ? metricCodeFilter(keyword)
            : { code: { $includes: keyword } };
          conditions.push({ $or: [{ [label]: { $includes: keyword } }, codeFilter] });
        } else {
          conditions.push({ [label]: { $includes: keyword } });
        }
      }
      void list(api, relation.target, {
        filter: { $and: conditions },
        pageSize: 200,
        sort: label in target.fields ? label : 'id',
        ...(relation.target === 'vi_metric' ? { metricOptionsOnly: true } : {}),
      })
        .then(({ data }) => {
          if (!active) return;
          const fetched = data.map((row) => {
            const base = String(row[label] ?? row[target.label] ?? row.id);
            const code = relation.target === 'vi_metric' && row.company_id === null
              ? metricDisplayCode(row)
              : (relation.target === 'vi_fact' || relation.target === 'vi_metric') && typeof row.code === 'string'
                ? shortRefCode(row.code)
                : '';
            const prefix = code ? `${code} · ` : '';
            // 方向与参与方概况只在产业链关系上拼接，其他表同名字段不参与
            const isChain = relation.target === 'vi_value_chain';
            const position = isChain && typeof row.position === 'string' ? row.position : '';
            const participant = isChain && typeof row.participant === 'string' && row.participant.trim()
              ? ` — ${row.participant.trim()}` : '';
            // 产业链选项以环节名称为主标题，参与方概况非空时作为补充，避免与名称重复拼接
            return { value: Number(row.id), label: `${prefix}${position ? `[${position}] ` : ''}${base}${participant}` };
          });
          setOptions((previous) => {
            const merge = new Map(previous.map((item) => [item.value, item]));
            for (const item of fetched) merge.set(item.value, item);
            return search.trim() || relation.target === 'vi_value_chain' ? fetched : [...merge.values()];
          });
          setError(undefined);
        })
        .catch((error: unknown) => { if (active) setError(error); });
    }, search ? 200 : 0);
    return () => { active = false; clearTimeout(timer); };
  }, [api, businessId, currentCollection, owner, parentPosition, recordId, relation, search, target]);

  const values = Array.isArray(value) ? value : value == null ? [] : [value];
  const missing = values.filter((item) => !options.some((option) => option.value === item));
  return <Select
    id={id}
    allowClear
    showSearch
    status={error ? 'error' : undefined}
    notFoundContent={error ? failure(error) : '无可选记录'}
    filterOption={false}
    onSearch={setSearch}
    mode={relation.type === 'belongsToMany' ? 'multiple' : undefined}
    value={value}
    onChange={onChange}
    options={[...options, ...missing.map((item) => ({ value: Number(item), label: String(item) }))]}
  />;
}

function InputField(props: InputFieldProps) {
  const { field, value, onChange, id } = props;
  if (field.relation) return <RelationSelect {...props} />;
  if (field.options?.length) {
    const { options, commonOptions } = field;
    const choices = commonOptions ? [
      { label: '常用', options: options.filter((option) => commonOptions.includes(option.value)) },
      { label: '其他', options: options.filter((option) => !commonOptions.includes(option.value)) },
    ] : options;
    return <Select<unknown> id={id} allowClear={field.defaultValue === undefined} options={choices} value={value} onChange={onChange}
      listHeight={commonOptions ? 320 : undefined} />;
  }
  if (field.kind === 'checkbox') return <Checkbox id={id} checked={Boolean(value)} onChange={(e) => onChange?.(e.target.checked)} />;
  if (['integer','number','percent','inputNumber'].includes(field.kind)) {
    const percent = field.kind === 'percent';
    return <InputNumber id={id} style={{ width: '100%' }} value={value == null ? null : Number(value) * (percent ? 100 : 1)}
      step={field.kind === 'integer' ? 1 : 0.01} suffix={percent ? '%' : undefined}
      onChange={(n) => onChange?.(n == null ? null : n / (percent ? 100 : 1))} />;
  }
  if (field.kind === 'textarea') return <Input.TextArea id={id} rows={3} value={value == null ? '' : String(value)} onChange={(e) => onChange?.(e.target.value)} />;
  return <Input id={id} value={value == null ? '' : String(value)}
    type={field.kind === 'date' ? 'date' : undefined} onChange={(e) => onChange?.(e.target.value)} />;
}

function FactText({ value }: { value: string }) {
  return value.split(/(https?:\/\/[^\s<>"，。；、（）]+)/u).map((part, index) => {
    if (index % 2 === 0) return part;
    let url: URL;
    try { url = new URL(part); } catch { return part; }
    return <a key={index} href={url.href} target="_blank" rel="noreferrer" title={url.href}>
      {url.hostname.replace(/^www\./, '')} ↗
    </a>;
  });
}

function CopyCodeBadge({ code }: { code: string }) {
  const [copied, setCopied] = useState(false);
  const copy = () => {
    void navigator.clipboard?.writeText(code).then(() => {
      setCopied(true);
      setTimeout(() => setCopied(false), 1500);
    }, () => {});
  };
  return <button type="button" className="research-ref-copy" onClick={copy} title="点击复制编号">
    <span className="research-ref-code">{code}</span>
    {copied ? <Check size={12} aria-hidden="true" /> : <Copy size={12} aria-hidden="true" />}
    <span>{copied ? '已复制' : '复制'}</span>
  </button>;
}

function FactDetail({ row, names }: { row: Row; names: string[] }) {
  const fields = catalog.vi_fact.fields;
  const factNumber = typeof row.code === 'string' ? row.code.trim() : '';
  const metadata = ['category', 'verify_status', 'event', 'occurred_at', 'source', 'company']
    .filter((name) => names.includes(name) && row[name] != null && row[name] !== '');
  const updated = typeof row.updated_at === 'string' ? new Date(row.updated_at) : null;
  return <article className="research-fact-detail">
    {factNumber && <div className="research-fact-number-bar">
      <span>编号</span>
      <CopyCodeBadge code={factNumber} />
    </div>}
    {!!metadata.length && <dl className="research-fact-metadata">
      {metadata.map((name) => <div key={name}>
        <dt>{name === 'source' ? '信息来源' : fields[name].title}</dt>
        <dd>{valueLabel(row[name], fields[name])}</dd>
      </div>)}
    </dl>}
    {typeof row.statement === 'string' && row.statement && <section className="research-fact-section">
      <h3>事实陈述</h3>
      <p><FactText value={row.statement} /></p>
    </section>}
    {typeof row.notes === 'string' && row.notes && <section className="research-fact-review">
      <h3>核验备注</h3>
      {row.notes.split(/\n+/).filter((line) => line.trim()).map((line, index) =>
        <p key={index}><FactText value={line} /></p>
      )}
    </section>}
    {updated && Number.isFinite(updated.getTime()) && <footer>
      更新于 <time dateTime={updated.toISOString()}>{updated.toLocaleString('zh-CN', {
        timeZone: 'Asia/Shanghai', year: 'numeric', month: '2-digit', day: '2-digit',
        hour: '2-digit', minute: '2-digit', hour12: false,
      })}</time>
    </footer>}
  </article>;
}

export function RecordDialog({ block, dialog, detailNote, currentPageId, onClose, onSaved }: {
  block: TableBlock; dialog: Dialog; detailNote?: NonNullable<ReturnType<typeof tableNote>>['detail']; currentPageId: string; onClose: () => void; onSaved: (id?: number) => void;
}) {
  const api = useApiClient();
  const { t } = useTranslation();
  const [form] = Form.useForm<Row>();
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<unknown>();
  const collection = catalog[block.collection];
  const isView = dialog.mode === 'view';
  const raw = block.actions[dialog.mode] ?? [];
  const names = (raw.length ? raw : isView ? Object.keys(collection.fields) : collection.writable)
    .filter((name) => {
      const field = collection.fields[name];
      const relation = field?.relation;
      return field && (isView || collection.writable.includes(relation?.foreignKey ?? name)
        || (relation?.type === 'belongsToMany' && !relation.readOnly));
    });
  const row = useMemo(() => dialog.row ?? {}, [dialog.row]);
  const owner = Form.useWatch('company', form) ?? row.company_id ?? block.createValues?.company_id;
  const businessId = Form.useWatch('business', form) ?? row.business_id ?? block.createValues?.business_id;
  const watchedPosition: unknown = Form.useWatch('position', form);
  const position = watchedPosition ?? (form.isFieldTouched('position') ? undefined : row.position);
  const isChain = block.collection === 'vi_value_chain';
  const isEntity = block.collection === 'vi_entity';
  // 所属环节的方向决定「关系」：挂在「本环节」时显示且必填，挂在外部环节时隐藏并置空
  const watchedChain: unknown = Form.useWatch('value_chain', form);
  const chainValue = watchedChain ?? (form.isFieldTouched('value_chain') ? undefined : row.value_chain_id);
  // 弹窗首帧用传入的环节对象判定方向；用户切换环节时按 id 查一次并缓存
  const [stagePositions, setStagePositions] = useState<Record<string, string | undefined>>(() => {
    const seedKey = stageKeyOf(row.value_chain_id);
    const seedPosition = stagePositionOf(row.value_chain);
    return seedKey && seedPosition ? { [seedKey]: seedPosition } : {};
  });
  const chainKey = stageKeyOf(chainValue);
  const chainPosition = chainKey ? stagePositions[chainKey] : undefined;
  const selfLinked = isEntity && chainPosition === '本环节';
  useEffect(() => {
    if (!isEntity || !chainKey || chainKey in stagePositions) return;
    let active = true;
    void list(api, 'vi_value_chain', { filter: { id: chainValue }, pageSize: 1 })
      .then(({ data }) => {
        const next = stagePositionOf(data[0]);
        if (active) setStagePositions((previous) => ({ ...previous, [chainKey]: next }));
      })
      .catch(() => { /* 查不到方向时按外部环节处理，关系保持隐藏 */ });
    return () => { active = false; };
  }, [api, chainKey, chainValue, isEntity, stagePositions]);
  useEffect(() => {
    if (dialog.mode !== 'add') return;
    const code = companyCode(block.scope);
    if (code && names.includes('company')) {
      let active = true;
      void list(api, 'vi_company', { filter: { code }, pageSize: 1 })
        .then(({ data }) => { if (active && data[0] && form.getFieldValue('company') == null) form.setFieldValue('company', data[0].id); })
        .catch((err: unknown) => { if (active) setError(err); });
      return () => { active = false; };
    }
  }, [api, block.scope, dialog.mode, form, names.join(',')]);

  // 商业模式新增：选择要素后自动带出 B1—B5，仅当编号为空或仍为上次自动值时更新，避免覆盖用户手写编号
  const elementOptions = useMemo(() => collection.fields.element?.options ?? [], [collection.fields.element?.options]);
  const hasCodeField = names.includes('code');
  const watchedElement: unknown = Form.useWatch('element', form);
  const initialElementIndex = elementOptions.findIndex((option) => String(option.value) === row.element);
  const initialAutoCode = initialElementIndex >= 0 && row.code === `B${initialElementIndex + 1}` ? `B${initialElementIndex + 1}` : undefined;
  const autoCodeRef = useRef<string | undefined>(initialAutoCode);
  useEffect(() => {
    if (dialog.mode !== 'add' || block.collection !== 'vi_biz_model' || !hasCodeField) return;
    const index = elementOptions.findIndex((option) => String(option.value) === watchedElement);
    if (index < 0) return;
    const nextCode = `B${index + 1}`;
    const current: unknown = form.getFieldValue('code');
    if (current == null || current === '' || current === autoCodeRef.current) {
      form.setFieldValue('code', nextCode);
      autoCodeRef.current = nextCode;
    }
  }, [block.collection, dialog.mode, elementOptions, form, hasCodeField, watchedElement]);

  const initialValues = Object.fromEntries(names.map((name) => {
    const field = collection.fields[name];
    const rel = field.relation;
    if (rel?.type === 'belongsTo') return [name, row[rel.foreignKey] ?? block.createValues?.[rel.foreignKey]];
    if (rel?.type === 'belongsToMany') return [name, Array.isArray(row[name]) ? (row[name] as Row[]).map((item) => item.id) : undefined];
    return [name, dialog.mode === 'add' ? row[name] ?? field.defaultValue : row[name]];
  }));

  const submit = async () => {
    if (busy) return;
    setBusy(true);
    setError(undefined);
    try {
      const values = await form.validateFields();
      if (dialog.mode === 'edit') {
        for (const name of Object.keys(values)) {
          if (!form.isFieldTouched(name) || (block.filters?.some((filter) => filter.field === name && filter.options)
            && values[name] === groupedValue(block, name, row[name]))) delete values[name];
        }
      }
      for (const name of Object.keys(values)) {
        const field = collection.fields[name];
        if (values[name] === undefined && form.isFieldTouched(name)) values[name] = field.relation?.type === 'belongsToMany' ? [] : null;
      }
      // 本环节是交易链中心，没有衔接节点；外部环节的关键企业不写横向关系
      if (isChain && (values.position ?? row.position) === '本环节') values.parent = null;
      if (isEntity && chainPosition !== '本环节') values.relation = null;
      if (dialog.mode === 'add' && block.collection === 'vi_business') {
        const code = companyCode(block.scope);
        if (code) {
          const { data } = await list(api, 'vi_company', { filter: { code }, pageSize: 1 });
          if (!data[0]) throw new Error(t('researchAnalysis.businessCompanyMissing'));
          values.company_id = data[0].id;
        }
      }
      const saved = await save(api, block.collection, dialog.mode === 'add' ? { ...values, ...block.createValues } : values,
        dialog.mode === 'edit' ? row.id : undefined);
      onSaved(saved?.data?.id);
    } catch (error) {
      if (!error || typeof error !== 'object' || !('errorFields' in error)) setError(error);
    } finally {
      setBusy(false);
    }
  };

  const isFactDetail = isView && block.collection === 'vi_fact';
  const title = isFactDetail && typeof row.title === 'string' && row.title
    ? row.title
    : (isView ? '查看' : dialog.mode === 'add' ? '新增' : '编辑') + ' · ' + collection.title;
  return <Modal open rootClassName="research-modal" title={title} onCancel={() => { if (!busy) onClose(); }} width={isFactDetail ? "min(760px, 96vw)" : "min(960px, 96vw)"} footer={isView ? null : undefined}
    onOk={() => void submit()} confirmLoading={busy} okText="保存" cancelText="取消">
    {error ? <Alert type="error" message={failure(error)} /> : null}
    {isView ? <>
      {detailNote && <TableNotes note={detailNote} />}
      {block.detail ? <ScriptBlock script={block.detail} record={row} companyCode={block.detailCompanyCode} /> : null}
      {isFactDetail ? <FactDetail row={row} names={names} /> : !!names.length && <Descriptions column={{ xs: 1, sm: 2 }} bordered size="small" items={names.map((name) => ({
        key: name,
        label: collection.fields[name].title,
        children: name === 'code' && typeof row[name] === 'string' && row[name]
          ? <CopyCodeBadge code={block.collection === 'vi_metric' ? metricDisplayCode(row) : row[name]} />
          : valueLabel(groupedValue(block, name, row[name]), collection.fields[name], true, currentPageId),
      }))} />}
    </> : <Form form={form} initialValues={initialValues} layout="vertical" className="research-form"
      onValuesChange={isChain ? ({ position: next }) => {
        // 切到「本环节」时自动清空衔接节点；上游/下游换方向时同理
        if ((next === '本环节' || next === '上游' || next === '下游') && next !== position
          && form.getFieldValue('parent') != null) {
          form.setFields([{ name: 'parent', value: null, touched: true }]);
        }
      } : isEntity ? (changed: Row) => {
        // 换环节先清空关系，待环节方向确定后再按需显示
        if ('value_chain' in changed) form.setFields([{ name: 'relation', value: null, touched: true }]);
        // 全公司编辑态改业务时清空所属环节，避免跨业务外键报错
        if ('business' in changed) form.setFields([{ name: 'value_chain', value: null, touched: true }]);
      } : undefined}>
      {names.map((name) => {
        const field = collection.fields[name];
        if (isChain && name === 'parent' && position === '本环节') return null;
        if (isEntity && name === 'relation' && !selfLinked) return null;
        const groups = block.filters?.find((filter) => filter.field === name)?.options;
        const parentPosition = field.relation?.target === 'vi_value_chain' && (position === '上游' || position === '下游')
          ? position : undefined;
        return <Form.Item key={name} name={name} label={field.title}
          getValueProps={groups ? (value: unknown) => ({ value: groupedValue(block, name, value) }) : undefined}
          tooltip={groups || !field.description ? undefined : {
            title: field.description,
            icon: <CircleHelp size={14} aria-hidden="true" />,
          }} className={field.kind === 'textarea' ? 'research-long-field' : undefined}
          rules={collection.required.includes(field.relation?.foreignKey ?? name)
            || (isEntity && name === 'relation' && selfLinked)
            ? [{ required: true, message: '请填写' + field.title }] : undefined}>
          <InputField key={parentPosition} api={api} field={groups ? { ...field, options: groups } : field}
            owner={owner} businessId={businessId} recordId={row.id} parentPosition={parentPosition}
            currentCollection={block.collection} />
        </Form.Item>;
      })}
    </Form>}
  </Modal>;
}

export function RecordTable({ block, note, onSaved }: { block: TableBlock; note?: ReturnType<typeof tableNote>; onSaved?: () => void }) {
  const api = useApiClient();
  const { pathname } = useLocation();
  const [searchParams, setSearchParams] = useSearchParams();
  const currentPageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  const handledFocus = useRef<string | null>(null);
  const [modal, contextHolder] = Modal.useModal();
  const [dialog, setDialog] = useState<Dialog>();
  const [page, setPage] = useState(1);
  const [revision, refresh] = useState(0);
  const [selected, setSelected] = useState<React.Key[]>([]);
  const [input, setInput] = useState('');
  const [choice, setChoice] = useState<Choice>();
  const focusKey = searchParams.get('focus')?.trim() || '';
  const [filterValues, setFilterValues] = useState<Record<string, string | undefined>>(() =>
    focusKey ? {} : Object.fromEntries((block.filters ?? []).filter((f) => f.defaultValue).map((f) => [f.field, f.defaultValue])),
  );
  const [state, setState] = useState<{ rows: Row[]; total: number; error?: unknown; loading: boolean }>({ rows: [], total: 0, loading: true });
  const coll = catalog[block.collection];
  const appends = useMemo(() => [...new Set([
    ...block.columns.map((column) => column.field),
    ...(block.actions.view ?? []), ...(block.actions.edit ?? []),
  ].filter((name): name is string => Boolean(name && coll.fields[name]?.relation)))], [block, coll]);
  const searchFields = block.columns.filter(({ field }) => field && coll.fields[field] && !coll.fields[field].relation
    && !block.filters?.some((filter) => filter.field === field && filter.options)).map(({ field }) => field!);
  const pageSize = 50;
  const canModify = (row: Row) => !block.viewOnly || row[block.viewOnly.field] !== block.viewOnly.value;

  useEffect(() => {
    if (!focusKey || handledFocus.current === focusKey) return;
    if (block.collection !== 'vi_fact' && block.collection !== 'vi_metric') return;
    handledFocus.current = focusKey;
    let active = true;
    const keyFilter = /^\d+$/.test(focusKey) ? { id: Number(focusKey) }
      : block.collection === 'vi_metric' ? metricCodeFilter(focusKey, true) : { code: focusKey };
    const filter = { $and: [block.scope ?? {}, keyFilter] };
    void list(api, block.collection, { filter, appends, relationLabelsOnly: true, pageSize: 1 })
      .then(({ data }) => {
        if (!active) return;
        if (data[0]) setDialog({ mode: 'view', row: data[0] });
        setSearchParams((previous) => {
          const next = new URLSearchParams(previous);
          next.delete('focus');
          return next;
        }, { replace: true });
      })
      .catch(() => {});
    return () => { active = false; };
  }, [api, appends, block.collection, block.scope, focusKey, setSearchParams]);

  useEffect(() => {
    let active = true;
    setState((prev) => ({ ...prev, loading: true, error: undefined }));
    const activeFilters = (block.filters ?? []).flatMap(({ field, options }) => {
      const value = filterValues[field];
      if (value === undefined) return [];
      return [{ [field]: options?.find((option) => option.value === value)?.values ?? value }];
    });
    const searchFilter = choice && (block.collection === 'vi_metric' && choice.field === 'code'
      ? metricCodeFilter(choice.value)
      : { [choice.field]: { $includes: choice.value } });
    const filter = { $and: [block.scope ?? {}, ...activeFilters, ...(searchFilter ? [searchFilter] : [])] };
    void list(api, block.collection, { filter, appends, relationLabelsOnly: true, sort: block.sort, count: true, page, pageSize })
      .then(({ data, total }) => { if (active) setState({ rows: data, total: total ?? data.length, loading: false }); })
      .catch((error: unknown) => { if (active) setState({ rows: [], total: 0, error, loading: false }); });
    return () => { active = false; };
  }, [api, appends, block, page, revision, choice, filterValues]);

  const deleteRecords = (ids: React.Key[]) => {
    modal.confirm({
      title: `删除 ${ids.length} 条记录？`,
      content: '数据库会同时处理这些记录的关联关系。',
      okText: '删除',
      okButtonProps: { danger: true },
      cancelText: '取消',
      async onOk() {
        try {
          await remove(api, block.collection, ids);
          setSelected([]);
          setPage(1);
          refresh((n) => n + 1);
          onSaved?.();
        } catch (error) {
          setState((prev) => ({ ...prev, error }));
        }
      },
    });
  };
  const setTableFilter = (field: string, value: string | undefined) => {
    setPage(1);
    setSelected([]);
    setFilterValues((current) => ({ ...current, [field]: value }));
  };
  const columns: TableColumnsType<Row> = block.columns.filter((c) => c.script || (c.field && coll.fields[c.field])).map((c) => ({
    title: c.title ?? coll.fields[c.field!]?.title ?? c.field,
    key: c.field ?? c.script,
    dataIndex: c.field,
    width: c.width ?? 140,
    render: (value: unknown, row) => {
      if (c.script) return <ScriptBlock script={c.script} record={row} inline />;
      if (c.field === 'code' && typeof value === 'string' && value) {
        return <span className="research-ref-code">{block.collection === 'vi_metric' ? metricDisplayCode(row) : value}</span>;
      }
      const fieldDef = coll.fields[c.field!];
      if (fieldDef?.kind === 'textarea' && typeof value === 'string' && value.trim()) {
        return <span className="research-table-clamp" title={value}>{value}</span>;
      }
      return valueLabel(groupedValue(block, c.field!, value), fieldDef, false, currentPageId);
    },
  }));
  if (block.actions.view || block.actions.edit || block.actions.delete) {
    columns.push({ title: '操作', key: 'actions', width: 146, render: (_, row) => <Space size={4}>
      {block.actions.view && <Button type="link" size="small" onClick={() => setDialog({ mode: 'view', row })}>查看</Button>}
      {block.actions.edit && canModify(row) && <Button type="link" size="small" onClick={() => setDialog({ mode: 'edit', row })}>编辑</Button>}
      {block.actions.delete && canModify(row) && <Button type="link" size="small" danger onClick={() => deleteRecords([String(row.id)])}>删除</Button>}
    </Space> });
  }
  const [filterField, setFilterField] = useState(searchFields[0]);
  return <Card size="small">
    {contextHolder}
    {note ? <TableNotes note={note} /> : block.description && <details className="research-record-description"><summary>表格说明</summary>{block.description}</details>}
    <div className="research-record-toolbar">
      {block.actions.add && <Button type="primary" onClick={() => setDialog({ mode: 'add' })}>新增</Button>}
      {block.filters?.map(({ field, options }) => {
        const definition = coll.fields[field];
        if (options) {
          return <Segmented key={field} aria-label={definition.title}
            options={[{ label: '全部', value: '' }, ...options.map(({ label, value }) => ({ label, value }))]}
            value={filterValues[field] ?? ''} onChange={(value) => setTableFilter(field, value || undefined)} />;
        }
        return <Select key={field} aria-label={definition.title} placeholder={definition.title} allowClear
          value={filterValues[field]} style={{ minWidth: 140 }}
          options={definition.options?.map((option) => ({ label: option.label, value: String(option.value) }))}
          onChange={(value: string | undefined) => setTableFilter(field, value)} />;
      })}
      {searchFields.length > 0 && <>
        <Select style={{ minWidth: 115 }} value={filterField} onChange={setFilterField}
          options={searchFields.map((name) => ({ value: name, label: coll.fields[name].title }))} />
        <Input.Search placeholder="筛选当前列表" allowClear value={input} style={{ width: 215 }}
          onChange={(e) => setInput(e.target.value)} onSearch={(value) => {
            setPage(1);
            setSelected([]);
            setChoice(value.trim() && filterField ? { field: filterField, value: value.trim() } : undefined);
          }} />
      </>}
      <Button onClick={() => refresh((n) => n + 1)}>刷新</Button>
      {block.actions.bulkDelete && selected.length > 0 && <Button danger onClick={() => deleteRecords(selected)}>删除所选 ({selected.length})</Button>}
    </div>
    {state.error ? <Alert type="error" showIcon message={failure(state.error)} /> : null}
    <Table size="small" rowKey={(row) => String(row.id)} columns={columns} dataSource={state.rows} loading={state.loading}
      scroll={{ x: 'max-content' }} rowSelection={block.actions.bulkDelete ? {
        selectedRowKeys: selected, onChange: setSelected, getCheckboxProps: (row) => ({ disabled: !canModify(row) }),
      } : undefined}
      pagination={{ current: page, pageSize, total: state.total, showSizeChanger: false, showTotal: (total) => `共 ${total} 条`,
        onChange: (n) => { setPage(n); setSelected([]); } }} />
    {dialog && <RecordDialog block={block} dialog={dialog} detailNote={note?.detail} currentPageId={currentPageId} onClose={() => setDialog(undefined)}
      onSaved={() => { setDialog(undefined); refresh((n) => n + 1); onSaved?.(); }} />}
  </Card>;
}
