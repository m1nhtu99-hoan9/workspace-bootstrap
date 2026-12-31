import type { SheetId } from '../data/schema';
import { isSectionOn, isSheetId, SECTION_TO_SHEET, STORY_TO_SHEET } from './lookup';
import { EMPTY_FILTERS, type State } from './types';

export function hashForState(s: State): string {
  const p = new URLSearchParams();
  if (s.q) p.set('q', s.q);
  if (s.group !== 'all') p.set('group', s.group);
  if (s.week) p.set('week', '1');
  if (s.noserver) p.set('noserver', '1');
  if (s.story) p.set('story', '1');
  if (s.open) p.set('open', s.open);
  if (!p.toString() && isSectionOn(s.section, s.sheet) && (s.sheet === 'nvim' || s.section !== 'week-panel')) {
    return '#' + s.section;
  }
  const full = new URLSearchParams();
  if (s.sheet !== 'nvim') full.set('sheet', s.sheet);
  for (const [k, v] of p.entries()) full.set(k, v);
  if (s.section) full.set('section', s.section);
  const qs = full.toString();
  return qs ? '#' + qs : (s.section ? '#' + s.section : '');
}

export function stateFromHash(raw: string, fallbackSheet: SheetId = 'nvim'): State {
  if (SECTION_TO_SHEET.has(raw) || raw === 'week-panel') {
    return { sheet: SECTION_TO_SHEET.get(raw) || fallbackSheet, ...EMPTY_FILTERS, open: '', section: raw };
  }
  const p = new URLSearchParams(raw);
  const open = p.get('open') || '', section = p.get('section') || '';
  const named = p.get('sheet');
  const sheet = (isSheetId(named) && named)
    || (open && STORY_TO_SHEET.get(open)) || (section && SECTION_TO_SHEET.get(section)) || 'nvim';
  return {
    sheet, q: p.get('q') || '', group: p.get('group') || 'all',
    week: p.get('week') === '1', noserver: p.get('noserver') === '1', story: p.get('story') === '1',
    open, section,
  };
}
