import { SHEETS, SHEET_ORDER } from '../data/index';
import type { Row, Sheet } from '../data/types';
import { sheetHits } from '../state/reducer';
import { RISK_LABEL } from '../state/search';
import type { State } from '../state/types';
import { $, el, highlight, renderKeys } from './dom';
import { TEST_IDS } from './test-ids';

export type Match = { sheet: Sheet; rows: Row[] };

export const otherSheetMatches = (state: State, words: string[]): Match[] => words.length
  ? SHEET_ORDER.filter(id => id !== state.sheet)
    .map(id => ({ sheet: SHEETS[id], rows: sheetHits(state, id, words).map(h => h.row) }))
    .filter(x => x.rows.length > 0)
  : [];

export function renderOtherHits(matches: Match[]) {
  const bar = $('other-hits');
  bar.hidden = !matches.length;
  if (!matches.length) return bar.replaceChildren();
  bar.replaceChildren(
    el('span', null, 'Also matches on '),
    ...matches.map(({ sheet: s, rows }) => el('button',
      { type: 'button', class: 'other-hits-btn', 'data-switch-sheet': s.id, 'data-testid': TEST_IDS.otherHitsSwitch(s.id) }, `${s.name} (${rows.length})`)),
  );
}

/** Up to four matching rows of each sheet, under one sentence, with the buttons that show all of them. */
export function matchBox(title: string, matches: Match[], words: string[], here: boolean, actions: HTMLElement[]) {
  return el('div', { class: here ? 'cross-box found-here' : 'cross-box' },
    el('h2', null, title),
    el('ul', { class: 'cross-list' }, ...matches.flatMap(({ sheet: s, rows }) =>
      rows.slice(0, 4).map(r => {
        const place = (s.places ? s.places[r.group] : s.groupTitles[r.group])!;
        return el('li', { class: 'cross-item' },
          el('span', { class: 'cross-meta' },
            // On the open sheet the place is enough. A sheet without panels is named by itself elsewhere.
            el('span', { class: 'cross-sheet-tag' }, here ? place : s.places ? `${s.name} · ${place}` : s.name),
            renderKeys(r.keys, words, s),
            r.risk ? el('span', { class: 'tag risk' }, RISK_LABEL[r.risk]) : null,
            highlight(el('span'), r.task, words)));
      }))),
    el('div', { class: 'cross-actions' }, ...actions));
}
