export type FieldKind = 'pk' | 'fk' | 'sys' | 'data';

export type ParsedField = {
  key: string;
  label: string;
  description: string;
  relationTitle?: string;
  options: string[];
  kind: FieldKind;
  dataType: string;
  required: boolean;
  rawPurpose: string;
};

export type ParsedRelation = {
  label: string;
  targetTitle: string;
  linkTable: string;
};

export type ParsedTable = {
  title: string;
  name: string;
  declaredCount: number;
  category: 'business' | 'support';
  domain: string;
  fields: ParsedField[];
  relations: ParsedRelation[];
};

export type MappingItem = {
  title: string;
  body: string;
  tables: string[];
};

export type MappingGroup = {
  title: string;
  items: MappingItem[];
};

export type MappingSection = {
  title: string;
  groups: MappingGroup[];
};

export type ReviewItem = {
  title: string;
  body: string;
  badge?: { text: string; color: string };
};

export type ReviewGroup = {
  title: string;
  items: ReviewItem[];
};

export type FlowStep = {
  title: string;
  body: string;
  tables: string[];
};

export type ParsedDataStructure = {
  checkedDate?: string;
  summaryText: string;
  stats: {
    businessTables?: number;
    linkTables?: number;
    supportTables?: number;
    physicalTables?: number;
    views?: number;
    matViews?: number;
  };
  mappingIntro: string[];
  mappingSections: MappingSection[];
  fieldsIntro: string;
  tables: ParsedTable[];
  tableToPages: Record<string, string[]>;
  reviewGroups: ReviewGroup[];
  flowSteps: FlowStep[];
};

export const SYSTEM_FIELD_KEYS = new Set(['id', 'created_at', 'updated_at']);

export const DOMAIN_ORDER = [
  '资料与事实',
  '分析与假设',
  '预测与估值',
  '复核与采集',
  '公司与设置',
  '系统辅助',
  '其他',
];

const TABLE_DOMAINS: Record<string, string> = {
  vi_company_base: '公司与设置',
  vi_setting_base: '公司与设置',
  vi_source_base: '资料与事实',
  vi_event_base: '资料与事实',
  vi_fact_base: '资料与事实',
  vi_fin_stmt_base: '资料与事实',
  vi_metric_base: '资料与事实',
  vi_observation_base: '资料与事实',
  vi_business_base: '分析与假设',
  vi_biz_model_base: '分析与假设',
  vi_value_chain_base: '分析与假设',
  vi_competitor_base: '分析与假设',
  vi_moat_base: '分析与假设',
  vi_risk_base: '分析与假设',
  vi_fit_score_base: '分析与假设',
  vi_judgment_base: '分析与假设',
  vi_bs_item_base: '预测与估值',
  vi_epv_base: '预测与估值',
  vi_growth_base: '预测与估值',
  vi_issue_base: '复核与采集',
  vi_change_log_base: '复核与采集',
  vi_collector_base: '复核与采集',
  vi_collect_run_base: '复核与采集',
  vi_raw_capture_base: '复核与采集',
};

function extractCodeTokens(text: string): string[] {
  const matches = text.matchAll(/`([^`]+)`/g);
  return Array.from(new Set(Array.from(matches, (m) => m[1])));
}

function parseFieldPurpose(
  key: string,
  rawPurpose: string,
  dataType = '',
  required = false,
): ParsedField {
  const cleaned = rawPurpose.trim();
  const sentences = cleaned
    .split('。')
    .map((part) => part.trim())
    .filter(Boolean);

  const label = sentences[0] ?? key;
  let relationTitle: string | undefined;
  let options: string[] = [];
  const rest: string[] = [];

  for (const part of sentences.slice(1)) {
    const relMatch = /^关联(.+)$/.exec(part);
    if (relMatch && !relationTitle) {
      relationTitle = relMatch[1].trim();
      continue;
    }
    const optMatch = /^可选值为(.+)$/.exec(part);
    if (optMatch && options.length === 0) {
      options = optMatch[1]
        .split(optMatch[1].includes('｜') ? '｜' : '、')
        .map((item) => item.trim())
        .filter(Boolean);
      continue;
    }
    rest.push(part);
  }

  let kind: FieldKind = 'data';
  if (key === 'id' || key === 'prefix') {
    kind = 'pk';
  } else if (SYSTEM_FIELD_KEYS.has(key)) {
    kind = 'sys';
  } else if (key.endsWith('_id') || Boolean(relationTitle)) {
    kind = 'fk';
  }

  return {
    key,
    label,
    description: rest.join('。'),
    relationTitle,
    options,
    kind,
    dataType: dataType.trim(),
    required,
    rawPurpose: cleaned,
  };
}

function parseTableSections(body: string, category: 'business' | 'support'): ParsedTable[] {
  const tables: ParsedTable[] = [];
  const blocks = body.split(/^### /m).slice(1);

  for (const block of blocks) {
    const lines = block.split('\n');
    const heading = lines[0]?.trim() ?? '';
    const match = /^(.+?)\s+`([^`]+)`（(\d+)\s*个字段）/.exec(heading);
    if (!match) continue;

    const title = match[1].trim();
    const name = match[2].trim();
    const declaredCount = Number(match[3]);
    const fields: ParsedField[] = [];
    const relations: ParsedRelation[] = [];

    for (const line of lines.slice(1)) {
      const trimmed = line.trim();
      const rowMatch = /^\|\s*`([^`]+)`\s*\|(.+)\|$/.exec(trimmed);
      if (rowMatch) {
        // 4 列：类型 | 必填 | 用途；3 列：类型 | 用途；2 列：用途（历史文档）
        const cells = rowMatch[2].split('|').map((cell) => cell.trim());
        let dataType = '';
        let required = false;
        let rawPurpose: string;
        if (cells.length >= 3) {
          dataType = cells[0];
          required = cells[1] === '是';
          rawPurpose = cells.slice(2).join(' | ');
        } else if (cells.length === 2) {
          dataType = cells[0];
          rawPurpose = cells[1];
        } else {
          rawPurpose = cells[0] ?? '';
        }
        fields.push(parseFieldPurpose(rowMatch[1].trim(), rawPurpose, dataType, required));
        continue;
      }
      const relMatch = /^-\s*(.+?)\s*→\s*(.+?)（`([^`]+)`）$/.exec(trimmed);
      if (relMatch) {
        relations.push({
          label: relMatch[1].trim(),
          targetTitle: relMatch[2].trim(),
          linkTable: relMatch[3].trim(),
        });
      }
    }

    tables.push({
      title,
      name,
      declaredCount,
      category,
      domain: category === 'support' ? '系统辅助' : (TABLE_DOMAINS[name] ?? '其他'),
      fields,
      relations,
    });
  }

  return tables;
}

function parseMappingSection(body: string): { intro: string[]; sections: MappingSection[] } {
  const parts = body.split(/^### /m);
  const intro = (parts[0] ?? '')
    .split(/\n{2,}/)
    .map((p) => p.trim())
    .filter(Boolean);

  const sections: MappingSection[] = [];
  for (const part of parts.slice(1)) {
    const lines = part.split('\n');
    const sectionTitle = lines[0]?.trim() ?? '';
    const groups: MappingGroup[] = [];
    let currentGroup: MappingGroup | null = null;

    for (const rawLine of lines.slice(1)) {
      const line = rawLine.trim();
      if (!line) continue;

      const groupHeading = /^\*\*([^*]+)\*\*$/.exec(line);
      if (groupHeading) {
        currentGroup = { title: groupHeading[1].replace(/[。：]$/, '').trim(), items: [] };
        groups.push(currentGroup);
        continue;
      }

      const listItem = /^-\s*\*\*([^*]+)\*\*(.*)$/.exec(line);
      if (listItem) {
        if (!currentGroup) {
          currentGroup = { title: sectionTitle, items: [] };
          groups.push(currentGroup);
        }
        const itemTitle = listItem[1].replace(/[。：]$/, '').trim();
        const itemBody = listItem[2].replace(/^[。：]\s*/, '').trim();
        currentGroup.items.push({
          title: itemTitle,
          body: itemBody,
          tables: extractCodeTokens(itemBody).filter((token) => token.startsWith('vi_')),
        });
        continue;
      }

      const standalone = /^\*\*([^*]+)\*\*\s*(.+)$/.exec(line);
      if (standalone) {
        const title = standalone[1].replace(/[。：]$/, '').trim();
        const itemBody = standalone[2].trim();
        groups.push({
          title,
          items: [
            {
              title,
              body: itemBody,
              tables: extractCodeTokens(itemBody).filter((token) => token.startsWith('vi_')),
            },
          ],
        });
        currentGroup = null;
      }
    }

    if (sectionTitle && groups.length > 0) {
      sections.push({ title: sectionTitle, groups });
    }
  }

  return { intro, sections };
}

function reviewBadge(title: string): { text: string; color: string } | undefined {
  if (title.includes('合并')) return { text: '可合并', color: 'gold' };
  if (title.includes('优先退役')) return { text: '优先退役', color: 'volcano' };
  if (title.includes('旧口径')) return { text: '旧口径候选', color: 'orange' };
  if (title.includes('保留')) return { text: '建议保留', color: 'green' };
  if (title.includes('暂未发现')) return { text: '维持现状', color: 'blue' };
  return undefined;
}

function parseReviewGroups(body: string): ReviewGroup[] {
  const groups: ReviewGroup[] = [];
  for (const part of body.split(/^### /m).slice(1)) {
    const lines = part.split('\n');
    const title = lines[0]?.trim() ?? '';
    const items: ReviewItem[] = [];
    for (const rawLine of lines.slice(1)) {
      const line = rawLine.trim();
      const match = /^-\s*\*\*([^*]+)\*\*\s*(.*)$/.exec(line);
      if (match) {
        const itemTitle = match[1].replace(/[。：]$/, '').trim();
        items.push({
          title: itemTitle,
          body: match[2].trim(),
          badge: reviewBadge(itemTitle),
        });
      }
    }
    if (title && items.length > 0) {
      groups.push({ title, items });
    }
  }
  return groups;
}

function parseFlowSteps(body: string): FlowStep[] {
  const steps: FlowStep[] = [];
  for (const rawLine of body.split('\n')) {
    const line = rawLine.trim();
    const match = /^-\s*\*\*([^*]+)\*\*[。：]?\s*(.+)$/.exec(line);
    if (!match) continue;
    const itemBody = match[2].trim();
    steps.push({
      title: match[1].replace(/[。：]$/, '').trim(),
      body: itemBody,
      tables: extractCodeTokens(itemBody).filter((token) => token.startsWith('vi_')),
    });
  }
  return steps;
}

export function parseDataStructure(markdown: string): ParsedDataStructure | null {
  const normalized = markdown.replace(/\r\n/g, '\n').trim();
  const sectionParts = normalized.split(/^## /m);
  const headerPart = sectionParts[0] ?? '';

  const summaryLines = headerPart
    .split('\n')
    .filter((line) => line.trim().startsWith('>'))
    .map((line) => line.replace(/^>\s?/, '').trim());
  const summaryRaw = summaryLines.join(' ');
  const summaryText = summaryRaw.replace(/\*\*/g, '');

  const dateMatch = /(\d{4}-\d{2}-\d{2})/.exec(summaryText);
  const num = (pattern: RegExp) => {
    const match = pattern.exec(summaryText);
    return match ? Number(match[1]) : undefined;
  };

  const sectionMap = new Map<string, string>();
  for (const part of sectionParts.slice(1)) {
    const newlineIndex = part.indexOf('\n');
    if (newlineIndex === -1) continue;
    const title = part.slice(0, newlineIndex).trim();
    const body = part.slice(newlineIndex + 1).trim();
    sectionMap.set(title, body);
  }

  const businessSection = sectionMap.get('每张基础表的字段') ?? '';
  const supportSection = sectionMap.get('系统辅助表的字段') ?? '';
  const businessTables = parseTableSections(businessSection, 'business');
  const supportTables = parseTableSections(supportSection, 'support');
  const tables = [...businessTables, ...supportTables];

  if (tables.length === 0) return null;

  const fieldsIntro = (businessSection.split(/^### /m)[0] ?? '').trim();
  const mapping = parseMappingSection(sectionMap.get('基础表与前端页面怎么对应') ?? '');
  const reviewGroups = parseReviewGroups(sectionMap.get('简化建议') ?? '');
  const flowSteps = parseFlowSteps(sectionMap.get('数字和估值怎么流') ?? '');

  const tableToPages: Record<string, string[]> = {};
  for (const section of mapping.sections) {
    for (const group of section.groups) {
      for (const item of group.items) {
        for (const table of item.tables) {
          const list = (tableToPages[table] ??= []);
          if (!list.includes(item.title)) list.push(item.title);
        }
      }
    }
  }

  return {
    checkedDate: dateMatch?.[1],
    summaryText,
    stats: {
      businessTables: num(/(\d+)\s*张业务基础表/),
      linkTables: num(/(\d+)\s*张多对多关联表/),
      supportTables: num(/(\d+)\s*张系统辅助表/),
      physicalTables: num(/合计\s*(\d+)\s*张实体表/),
      views: num(/(\d+)\s*个普通视图/),
      matViews: num(/(\d+)\s*个计算缓存/),
    },
    mappingIntro: mapping.intro,
    mappingSections: mapping.sections,
    fieldsIntro,
    tables,
    tableToPages,
    reviewGroups,
    flowSteps,
  };
}
