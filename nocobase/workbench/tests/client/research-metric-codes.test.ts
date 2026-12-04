import { describe, expect, it } from 'vitest';
import { metricCodeFilter, metricDisplayCode, metricLink } from '../../client/pages/research/reference-links.js';

describe('shared metric identifiers', () => {
  it('prefixes shared codes once and preserves company codes in the macro category', () => {
    expect(metricDisplayCode({ code: 'CGB10Y.CCDC', company_id: null })).toBe('GLOBAL-CGB10Y.CCDC');
    expect(metricDisplayCode({ code: 'GLOBAL-HKDCNY', company_id: null })).toBe('GLOBAL-HKDCNY');
    expect(metricDisplayCode({ code: '600900.SH.PRICE', category: '宏观', company_id: 1 })).toBe('600900.SH.PRICE');
    expect(metricDisplayCode({ code: null, company_id: null })).toBe('');
  });

  it('handles the public prefix, the stored code and name-independent navigation', () => {
    expect(metricCodeFilter('global')).toEqual({ company_id: null, code: { $notEmpty: true } });
    expect(metricCodeFilter('GLOBAL-HKD')).toEqual({
      company_id: null,
      $or: [{ code: { $includes: 'HKD' } }, { code: { $includes: 'GLOBAL-HKD' } }],
    });
    expect(metricCodeFilter('HKDCNY', true)).toEqual({ code: 'HKDCNY' });
    const href = metricLink('2660zxpxjdt', { code: 'HKDCNY', company_id: null });
    expect(href).toBe('/research/2660zxpxjdt?focus=GLOBAL-HKDCNY');
    const focus = new URL(href!, 'http://localhost').searchParams.get('focus')!;
    expect(metricCodeFilter(focus, true)).toEqual({
      company_id: null, $or: [{ code: 'HKDCNY' }, { code: 'GLOBAL-HKDCNY' }],
    });
  });
});
