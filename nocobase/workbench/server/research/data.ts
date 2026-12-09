import { Pool, type PoolClient } from 'pg';
import catalogJson from './catalog.json' with { type: 'json' };

export type Row = Record<string, unknown>;
type Relation = {
  type: string;
  target: string;
  foreignKey: string;
  otherKey?: string;
  through?: string;
  sourceKey?: string;
  targetKey?: string;
  label: string;
  readOnly?: boolean;
};
export type Field = {
  title: string;
  kind: string;
  description: string;
  defaultValue?: string | boolean;
  options?: { value: string; label: string; color?: string }[];
  commonOptions?: string[];
  decimals?: number;
  relation?: Relation;
};
type Collection = {
  title: string;
  label: string;
  columns: string[];
  writable: string[];
  required: string[];
  fields: Record<string, Field>;
};

export const catalog = catalogJson as Record<string, Collection>;
export const pool = new Pool({
  host: process.env.VI_DB_HOST ?? '127.0.0.1',
  port: Number(process.env.VI_DB_PORT ?? 15432),
  database: process.env.VI_DB_NAME ?? 'vi_workbench',
  user: process.env.VI_DB_USER ?? 'vi_workbench',
  password: process.env.VI_DB_PASSWORD,
  max: 12,
  connectionTimeoutMillis: 5_000,
  statement_timeout: 30_000,
});
pool.on('error', (error) => console.error('研究数据库连接错误', error.message));

export class InputError extends Error {
  constructor(message: string, public status: 400 | 404 | 409 = 400) {
    super(message);
  }
}

export function getCollection(name: string): Collection {
  if (!Object.hasOwn(catalog, name)) throw new InputError('资料表不存在', 404);
  return catalog[name];
}

export function object(value: unknown): Row {
  if (value && typeof value === 'object' && !Array.isArray(value)) return value as Row;
  throw new InputError('请求必须为对象');
}

const identifier = (name: string) => '"' + name.replaceAll('"', '""') + '"';
const table = (name: string) => 'public.' + identifier(name);

class Statement {
  readonly values: unknown[] = [];

  parameter(value: unknown) {
    if (value && typeof value === 'object' && !Array.isArray(value) && typeof (value as Row).companyCode === 'string') {
      this.values.push((value as Row).companyCode);
      return `(SELECT id FROM public.vi_company_base WHERE code = $${this.values.length})`;
    }
    this.values.push(value);
    return '$' + this.values.length;
  }

  column(name: string, collection: Collection, alias = 'r'): string {
    if (collection.columns.includes(name)) return `${alias}.${identifier(name)}`;
    const [relationName, targetField, ...rest] = name.split('.');
    const rel = collection.fields[relationName]?.relation;
    if (!rel || rel.type !== 'belongsTo' || !targetField || rest.length) {
      throw new InputError(`无法按 ${name} 查询`);
    }
    const target = getCollection(rel.target);
    if (rel.target === 'vi_metric' && targetField === 'scope') {
      // Scope is determined by company ownership. Avoid executing the metric's
      // reporting and trend joins once per observation just to resolve it.
      return `(SELECT CASE WHEN t.company_id IS NULL THEN '宏观' ELSE '公司' END
        FROM public.vi_metric_base t WHERE t.id = ${alias}.${identifier(rel.foreignKey)})`;
    }
    const source = target.writable.includes(targetField) && (rel.targetKey ?? 'id') === 'id'
      ? rel.target + '_base' : rel.target;
    return `(SELECT ${this.column(targetField, target, 't')} FROM ${table(source)} t
      WHERE t.${identifier(rel.targetKey ?? 'id')} = ${alias}.${identifier(rel.foreignKey)})`;
  }

  comparison(column: string, op: string, value: unknown): string {
    if (op === '$isTruly' || op === '$isFalsy') return `${column} IS ${op === '$isTruly' ? 'TRUE' : 'FALSE'}`;
    if (op === '$empty' || op === '$is' || (op === '$eq' && value === null)) return `${column} IS NULL`;
    if (op === '$notEmpty' || (op === '$ne' && value === null)) return `${column} IS NOT NULL`;
    switch (op) {
      case '$eq': return `${column} = ${this.parameter(value)}`;
      case '$ne': return `${column} IS DISTINCT FROM ${this.parameter(value)}`;
      case '$gt': return `${column} > ${this.parameter(value)}`;
      case '$gte': return `${column} >= ${this.parameter(value)}`;
      case '$lt': return `${column} < ${this.parameter(value)}`;
      case '$lte': return `${column} <= ${this.parameter(value)}`;
      case '$in':
      case '$notIn': {
        if (!Array.isArray(value)) throw new InputError('筛选值必须为数组');
        return `${column} ${op === '$in' ? '= ANY' : '<> ALL'}(${this.parameter(value)})`;
      }
      case '$includes': return `position(lower(${this.parameter(String(value))}) in lower(${column}::text)) > 0`;
      default: throw new InputError(`不支持筛选条件 ${op}`);
    }
  }

  where(filter: unknown, collection: Collection, depth = 0): string {
    if (!filter) return 'TRUE';
    if (depth > 10) throw new InputError('筛选层级过深');
    const node = object(filter);
    if (typeof node.path === 'string' && typeof node.operator === 'string') {
      if (node.value === undefined && !['$empty', '$notEmpty'].includes(node.operator)) return 'TRUE';
      return this.comparison(this.column(node.path, collection), node.operator, node.value);
    }
    const group = (items: unknown, operator: string) => {
      if (!Array.isArray(items) || items.length > 300) throw new InputError('筛选条件过多或格式不正确');
      return items.length
        ? '(' + items.map((item) => this.where(item, collection, depth + 1)).join(operator) + ')'
        : (operator === ' OR ' ? 'FALSE' : 'TRUE');
    };
    if (Array.isArray(node.items)) return group(node.items, node.logic === '$or' ? ' OR ' : ' AND ');
    return Object.entries(node).map(([key, value]) => {
      if (key === '$or' || key === '$and') return group(value, key === '$or' ? ' OR ' : ' AND ');
      const column = this.column(key, collection);
      if (Array.isArray(value)) return this.comparison(column, '$in', value);
      if (value && typeof value === 'object') {
        return Object.entries(object(value)).map(([op, operand]) => this.comparison(column, op, operand)).join(' AND ');
      }
      return this.comparison(column, '$eq', value);
    }).filter(Boolean).join(' AND ') || 'TRUE';
  }
}

function relationSql(relation: Relation, labelsOnly: boolean): string | undefined {
  const collection = getCollection(relation.target);
  const target = table(labelsOnly && ['belongsTo', 'belongsToMany'].includes(relation.type) && collection.writable.includes(relation.label)
    ? relation.target + '_base' : relation.target);
  const label = collection.columns.includes(relation.label) ? relation.label : 'id';
  const extraFields = relation.target === 'vi_source'
    ? ", 'code', t.code, 'url', t.url, 'publisher', t.publisher"
    : relation.target === 'vi_metric'
      ? ", 'code', t.code, 'company_id', t.company_id"
      : relation.target === 'vi_fact' ? ", 'code', t.code"
        // A chain node reads as「上游 · 存储芯片」without a second lookup; participant feeds the option hint.
        : relation.target === 'vi_value_chain' ? ", 'position', t.position, 'participant', t.participant" : '';
  const value = labelsOnly
    ? `json_build_object('id', t.id, '${label}', t.${identifier(label)}${extraFields})`
    : 'row_to_json(t)';
  const fk = identifier(relation.foreignKey);
  const targetKey = identifier(relation.targetKey ?? 'id');
  const sourceKey = identifier(relation.sourceKey ?? 'id');
  if (relation.type === 'belongsTo') {
    return `(SELECT ${value} FROM ${target} t WHERE t.${targetKey}=r.${fk} LIMIT 1)`;
  }
  if (relation.type === 'belongsToMany' && relation.through && relation.otherKey) {
    return `(SELECT coalesce(json_agg(${value} ORDER BY t.${targetKey}), '[]') FROM ${target} t
      JOIN ${table(relation.through)} link ON link.${identifier(relation.otherKey)}=t.${targetKey}
      WHERE link.${fk}=r.${sourceKey})`;
  }
  if (relation.type === 'hasMany' || relation.type === 'hasOne') {
    return `(SELECT ${relation.type === 'hasMany' ? `coalesce(json_agg(${value}), '[]')` : value}
      FROM ${target} t WHERE t.${fk}=r.${sourceKey}${relation.type === 'hasOne' ? ' LIMIT 1' : ''})`;
  }
  return undefined;
}

export async function findRows(name: string, input: Row, withCount = false) {
  const collection = getCollection(name);
  const metricOptionsOnly = name === 'vi_metric' && input.metricOptionsOnly === true;
  // Relation pickers need identifiers and labels. The metric reporting view calculates
  // observations, trends and source metadata for every row it returns.
  const coll = metricOptionsOnly ? { ...collection, columns: ['id', 'company_id', 'code', 'name'] } : collection;
  const s = new Statement();
  const conditions = s.where(input.filter, coll);
  const sort = (Array.isArray(input.sort) ? input.sort : typeof input.sort === 'string' ? [input.sort] : [])
    .slice(0, 12).map((item: unknown) => {
      const field = typeof item === 'string' ? item.replace(/^-/, '') : object(item).field;
      const desc = typeof item === 'string' ? item.startsWith('-') : object(item).direction === 'desc';
      if (typeof field !== 'string') throw new InputError('排序字段不正确');
      return `${s.column(field, coll)} ${desc ? 'DESC' : 'ASC'} NULLS LAST`;
    });
  if (coll.columns.includes('id')) sort.push('r.id');
  const select = metricOptionsOnly ? coll.columns.map((column) => s.column(column, coll)) : ['r.*'];
  for (const append of (!metricOptionsOnly && Array.isArray(input.appends) ? input.appends : []).slice(0, 30)) {
    if (typeof append !== 'string') throw new InputError('关联字段不正确');
    const rel = coll.fields[append]?.relation;
    const sql = rel && relationSql(rel, input.relationLabelsOnly === true);
    if (sql) select.push(`${sql} AS ${identifier(append)}`);
  }
  const source = `FROM ${table(metricOptionsOnly ? 'vi_metric_base' : name)} r WHERE ${conditions}`;
  const count = withCount ? pool.query(`SELECT count(*) AS n ${source}`, [...s.values]) : undefined;
  const limit = Math.min(2000, Math.max(1, Math.floor(Number(input.pageSize) || 50)));
  const page = Math.min(10000, Math.max(1, Math.floor(Number(input.page) || 1)));
  const sql = `SELECT row_to_json(x) AS data FROM (SELECT ${select.join(', ')} ${source}
    ${sort.length ? 'ORDER BY ' + sort.join(', ') : ''}
    LIMIT ${s.parameter(limit)} OFFSET ${s.parameter((page - 1) * limit)}) x`;
  const [result, total] = await Promise.all([pool.query(sql, s.values), count]);
  return { data: result.rows.map((row) => row.data), total: total ? Number(total.rows[0].n) : undefined };
}

function rowId(value: unknown): string {
  const id = String(value);
  if (!/^\d{1,19}$/.test(id)) throw new InputError('记录编号不正确');
  return id;
}

export async function transact<T>(operation: (db: PoolClient) => Promise<T>): Promise<T> {
  const db = await pool.connect();
  try {
    await db.query('BEGIN');
    const result = await operation(db);
    await db.query('COMMIT');
    return result;
  } catch (error) {
    await db.query('ROLLBACK');
    throw error;
  } finally {
    db.release();
  }
}

export async function writeRow(name: string, values: Row, key?: unknown) {
  const coll = getCollection(name);
  if (!coll.writable.length) throw new InputError('这张表只读');
  const inputs = new Map<string, unknown>();
  const links = new Map<Relation, unknown[]>();

  for (const [field, value] of Object.entries(values)) {
    const relation = coll.fields[field]?.relation;
    if (relation?.readOnly) throw new InputError(`${field} 不可写`);
    if (relation?.type === 'belongsToMany' && relation.through && relation.otherKey && Array.isArray(value)) {
      // A reverse relation can be displayed but is not an input on the original form.
      if (relation.through.startsWith('vi_lnk_')) links.set(relation, [...new Set(value.map(rowId))]);
    } else {
      const column = relation?.type === 'belongsTo' ? relation.foreignKey : field;
      if (!coll.writable.includes(column)) throw new InputError(`${field} 不可写`);
      inputs.set(column, value === '' && !['input','textarea','url','select'].includes(coll.fields[field]?.kind) ? null : value);
    }
  }

  return transact(async (db) => {
    const s = new Statement();
    const target = table(name + '_base');
    const columns = [...inputs.keys()].map(identifier);
    const parameters = [...inputs.values()].map((value) => s.parameter(value));
    let id: string;
    if (key === undefined) {
      const sql = columns.length ? `(${columns.join(', ')}) VALUES (${parameters.join(', ')})` : 'DEFAULT VALUES';
      id = (await db.query(`INSERT INTO ${target} ${sql} RETURNING id`, s.values)).rows[0].id;
    } else {
      id = rowId(key);
      const bound = s.parameter(id);
      const update = columns.length
        ? `UPDATE ${target} SET ${columns.map((col, i) => `${col}=${parameters[i]}`).join(', ')} WHERE id=${bound} RETURNING id`
        : `SELECT id FROM ${target} WHERE id=${bound} FOR UPDATE`;
      if (!(await db.query(update, s.values)).rowCount) throw new InputError('记录不存在', 404);
    }
    for (const [rel, ids] of links) {
      const fk = identifier(rel.foreignKey);
      const other = identifier(rel.otherKey!);
      const through = table(rel.through!);
      await db.query(`DELETE FROM ${through} WHERE ${fk}=$1 AND ${other}<>ALL($2::bigint[])`, [id, ids]);
      await db.query(`INSERT INTO ${through} (${fk}, ${other})
        SELECT $1, unnest($2::bigint[]) ON CONFLICT DO NOTHING`, [id, ids]);
    }
    return { id: Number(id) };
  });
}

export async function deleteRows(name: string, keys: unknown) {
  if (!getCollection(name).writable.length) throw new InputError('这张表只读');
  if (!Array.isArray(keys) || !keys.length || keys.length > 200) throw new InputError('请勾选要删除的记录');
  const ids = keys.map(rowId);
  const result = await pool.query(`DELETE FROM ${table(name + '_base')} WHERE id = ANY($1::bigint[])`, [ids]);
  return { deleted: result.rowCount };
}
