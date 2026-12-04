import type { ReactNode } from 'react';
import { Link, useLocation } from 'react-router';
import type { Row } from './model.js';
import { analysisLink, factReferenceLink, type AnalysisPageTitle } from './reference-links.js';

const destinations: Record<string, AnalysisPageTitle> = {
  B: '商业模式',
  V: '产业链与五力',
  M: '竞争壁垒',
  R: '风险分析',
  J: '假设依据',
};

// Consume URLs whole before looking for codes, including in a URL's query string.
const references = /(?:https?:\/\/|www\.)[^\s<>"'，。；、！？（）【】《》]+|(?<![A-Za-z0-9_./-])([BMRVJ]\d{1,2}|J-[A-Z0-9]+(?:-[A-Z0-9]+)*|(?:[A-Z]{2,6}|[0-9A-Z]+\.[A-Z]+)-F\d+|F\d{2,3})(?![A-Za-z0-9_/-]|\.[A-Za-z0-9])/gi;

function isMoneySupply(text: string, offset: number, code: string) {
  if (code !== 'M1' && code !== 'M2') return false;
  const before = text.slice(Math.max(0, offset - 40), offset);
  const after = text.slice(offset + code.length, offset + code.length + 16);
  return /(?:广义货币|狭义货币|货币供应量|monetary aggregates?|money supply)\s*[(（]?\s*$/i.test(before)
    || /^\s*(?:货币供应量|余额|同比|环比|增速|\/?\s*vs\.?\s*M[12]\b)/i.test(after);
}

export function RichAnalysisText({ text, facts = [] }: { text: string; facts?: Row[] }) {
  const { pathname, search } = useLocation();
  const pageId = pathname.split('/').filter(Boolean).at(-1) ?? '';
  const business = new URLSearchParams(search).get('business');
  const parts: ReactNode[] = [];
  let offset = 0;

  for (const match of text.matchAll(references)) {
    const index = match.index;
    const code = match[1];
    // Reference codes use uppercase letters. The URL branch is case-insensitive.
    if (!code || code !== code.toUpperCase() || isMoneySupply(text, index, code)) continue;
    const href = /(?:^|-)F\d+$/.test(code) ? factReferenceLink(pageId, code, facts)
      : analysisLink(pageId, destinations[code[0]], { code }, business);
    if (!href) continue;
    parts.push(text.slice(offset, index), <Link key={index} className="research-ref-link" to={href}>{code}</Link>);
    offset = index + code.length;
  }
  parts.push(text.slice(offset));
  return <>{parts}</>;
}
