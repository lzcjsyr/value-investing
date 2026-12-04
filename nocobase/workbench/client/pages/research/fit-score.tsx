import { useApiClient } from '@nocobase/app-client';
import { useTranslation } from '@nocobase/i18n/client';
import { Alert, Button, Card, Collapse, Form, Input, InputNumber, Modal, Progress, Select, Skeleton, Tag } from 'antd';
import { useEffect, useState } from 'react';
import { catalog, failure, list, save, type Row } from './model.js';

const dimensions = catalog.vi_fit_score.fields.dimension.options ?? [];
const weakThreshold = 2;
const maxScore = 5;

type ScoreFields = { score?: number | null; rationale?: string; counter?: string };
type FitData = { companyId: unknown; rows: Row[] };

function scoreOf(value: unknown) {
  if (typeof value !== 'number' && (typeof value !== 'string' || !value.trim())) return undefined;
  const score = Number(value);
  return Number.isInteger(score) && score >= 0 && score <= maxScore ? score : undefined;
}

export function FitScore({ companyCode, onSaved }: { companyCode: string; onSaved: () => void }) {
  const api = useApiClient();
  const { t } = useTranslation();
  const [state, setState] = useState<{ data?: FitData; error?: unknown }>({});
  const [editing, setEditing] = useState<string>();
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState<unknown>();
  const [form] = Form.useForm<ScoreFields>();

  useEffect(() => {
    let active = true;
    const filter = { company_id: { $eq: { companyCode } } };
    void Promise.all([
      list(api, 'vi_company', { filter: { code: companyCode }, pageSize: 1 }),
      list(api, 'vi_fit_score', { filter, pageSize: 100 }),
    ]).then(([{ data: companies }, { data: rows }]) => {
      if (!active) return;
      if (companies[0]) setState({ data: { companyId: companies[0].id, rows } });
      else setState({ error: new Error(t('fitScore.companyMissing')) });
    }, (error: unknown) => { if (active) setState({ error }); });
    return () => { active = false; };
  }, [api, companyCode, t]);

  const data = state.data;
  const entries = dimensions.map(({ value, label }) => {
    const row = data?.rows.find(({ dimension }) => dimension === value);
    return { value: String(value), label, row, score: scoreOf(row?.score) };
  });
  const rated = entries.filter(({ score }) => score !== undefined);
  const complete = rated.length === entries.length;
  const total = rated.reduce((sum, { score }) => sum + (score ?? 0), 0);
  const weaknesses = rated.filter(({ score }) => score! <= weakThreshold);
  const selected = entries.find(({ value }) => value === editing);

  function edit(value: string) {
    const entry = entries.find((item) => item.value === value);
    form.setFields([
      { name: 'score', value: entry?.score ?? null, errors: [] },
      { name: 'rationale', value: entry?.row?.rationale ?? '', errors: [] },
      { name: 'counter', value: entry?.row?.counter ?? '', errors: [] },
    ]);
    setSaveError(undefined);
    setEditing(value);
  }

  async function saveScore(values: ScoreFields) {
    if (!data || !selected || saving) return;
    const { row, value } = selected;
    const changes = { score: values.score ?? null, rationale: values.rationale?.trim() || null, counter: values.counter?.trim() || null };
    const record = { ...changes, dimension: value, company_id: data.companyId, sort: row?.sort ?? entries.indexOf(selected) + 1 };
    setSaving(true);
    setSaveError(undefined);
    try {
      const response = await save(api, 'vi_fit_score', row ? changes : record, row?.id);
      const rows = [...data.rows.filter(({ dimension }) => dimension !== value), { ...record, id: response.data.id }];
      setState({ data: { ...data, rows } });
      setEditing(undefined);
      onSaved();
    } catch (error) {
      setSaveError(error);
    } finally {
      setSaving(false);
    }
  }

  return <Card className="research-fit" size="small">
    <header className="research-fit-header">
      <h2>{t('fitScore.title')}</h2>
      {data && <Button onClick={() => edit((entries.find(({ score }) => score === undefined) ?? entries[0]).value)}>{t('fitScore.edit')}</Button>}
    </header>
    {state.error ? <Alert type="error" message={failure(state.error)} /> : !data ? <Skeleton active /> : <>
      <div className="research-fit-summary">
        {complete ? <>
          <div className="research-fit-total">
            <div><strong>{total}</strong><span> / {entries.length * maxScore}</span></div>
            <Tag color={total >= 32 ? 'success' : total >= 22 ? 'processing' : 'warning'}>
              {t(total >= 32 ? 'fitScore.compound' : total >= 22 ? 'fitScore.suitable' : 'fitScore.limited')}
            </Tag>
          </div>
          <div className="research-fit-weak">
            <b>{t('fitScore.weaknesses')}</b>
            {weaknesses.length ? weaknesses.map(({ value, label, score }) => <Tag key={value} color="warning">{label} {score}</Tag>) : <span>{t('fitScore.noWeaknesses')}</span>}
          </div>
        </> : <b>{t('fitScore.progress', { rated: rated.length, total: entries.length })}</b>}
      </div>
      <Collapse className="research-fit-dimensions" size="small" ghost accordion items={entries.map(({ value, label, row, score }) => ({
        key: value,
        label: <div className="research-fit-dimension">
          <span>{label}</span>
          <Progress percent={(score ?? 0) / maxScore * 100} showInfo={false} size="small" status={score !== undefined && score <= weakThreshold ? 'exception' : 'normal'} />
          <span>{score === undefined ? t('fitScore.unscored') : `${score} / ${maxScore}`}</span>
        </div>,
        children: <>
          <dl className="research-fit-evidence">
            <div><dt>{t('fitScore.rationale')}</dt><dd>{String(row?.rationale || '—')}</dd></div>
            <div><dt>{t('fitScore.counter')}</dt><dd>{String(row?.counter || '—')}</dd></div>
          </dl>
          <Button size="small" type="link" onClick={() => edit(value)}>{t('fitScore.editDimension')}</Button>
        </>,
      }))} />
    </>}
    <Modal rootClassName="research-modal" title={t('fitScore.edit')} open={editing !== undefined} onCancel={() => setEditing(undefined)}
      onOk={() => form.submit()} confirmLoading={saving} closable={!saving} cancelButtonProps={{ disabled: saving }}
      keyboard={!saving} maskClosable={false} forceRender>
      <Form form={form} layout="vertical" onFinish={saveScore} disabled={saving}>
        <Form.Item label={t('fitScore.dimension')}>
          <Select aria-label={t('fitScore.dimension')} value={editing} options={dimensions} onChange={edit} />
        </Form.Item>
        <Form.Item name="score" label={t('fitScore.score')} rules={[
          { type: 'integer', min: 0, max: maxScore, message: t('fitScore.invalidScore') },
        ]}>
          <InputNumber min={0} max={maxScore} />
        </Form.Item>
        <Form.Item name="rationale" label={t('fitScore.rationale')}><Input.TextArea rows={4} /></Form.Item>
        <Form.Item name="counter" label={t('fitScore.counter')}><Input.TextArea rows={3} /></Form.Item>
        {saveError ? <Alert type="error" message={failure(saveError)} /> : null}
      </Form>
    </Modal>
  </Card>;
}
