import type { Sheet } from '../data/types';
import { sheetHits } from '../state/reducer';
import type { Hit } from '../state/search';
import { dispatch } from '../state/store';
import type { State } from '../state/types';
import { matchBox, type Match } from './cross';
import { $, el, linkIcon } from './dom';
import { rowNodes } from './row';
import { TEST_IDS } from './test-ids';

export function clearAll() {
  dispatch({ type: 'clear' });
  $('q').focus();
}

const count = (n: number) => `${n} ${n === 1 ? 'match' : 'matches'}`;

function emptyState(state: State, sheet: Sheet, words: string[], others: Match[]) {
  const what = state.q ? `No key matches “${state.q}” on ${sheet.name}` : `No key matches these filters on ${sheet.name}`;
  const box = el('div', { class: 'empty', 'data-testid': TEST_IDS.emptyState });
  // Matches that a filter hides on this sheet come before those on other sheets.
  const hidden = words.length ? sheetHits(state, sheet.id, words).map(h => h.row) : [];
  if (hidden.length) {
    const onlyGroup = state.group !== 'all' && !state.week && !state.noserver && !state.story;
    const where = onlyGroup ? `in ${sheet.groupTitles[state.group]}` : 'with these filters';
    const every = onlyGroup ? `in ${sheet.groups[0]![1]}` : 'without filters';
    const show = el('button', { type: 'button', class: 'btn btn-accent', 'data-unfilter': '', 'data-testid': TEST_IDS.unfilterBtn }, `Show ${count(hidden.length)} ${every}`);
    show.addEventListener('click', () => { dispatch({ type: 'unfilter' }); $('q').focus(); });
    box.append(matchBox(`No key matches “${state.q}” ${where}, but ${sheet.name} has ${count(hidden.length)} elsewhere:`,
      [{ sheet, rows: hidden }], words, true, [show]));
  }
  if (others.length) {
    const summary = others.map(x => `${x.rows.length} on ${x.sheet.name}`).join(' and ');
    const one = others.length === 1 && others[0]!.rows.length === 1;
    box.append(matchBox(hidden.length ? `Also ${summary}:` : `${what}, but there ${one ? 'is' : 'are'} ${summary}:`,
      others, words, false, others.map(({ sheet: s, rows }) => el('button',
        { type: 'button', class: 'btn btn-accent', 'data-switch-sheet': s.id, 'data-testid': TEST_IDS.crossSwitchBtn(s.id) }, `Show ${count(rows.length)} on ${s.name}`))));
  }
  const hint = hidden.length || others.length ? '' : sheet.extra
    ? el('p', null, `${what}. Try a shorter word, or clear the search and filters.`)
    : el('p', null, `${what}. Try a shorter word, a VS Code key such as ⌘P, or press `, el('kbd', { class: 'mod' }, 'Space'), ' ', el('kbd', null, 'sk'), ' in Neovim to search every key.');
  const btn = el('button', { type: 'button', class: 'btn' }, 'Clear the search and filters');
  btn.addEventListener('click', clearAll);
  box.append(hint, btn);
  return box;
}

function groupSection(g: string, hits: Hit[], words: string[], sheet: Sheet, openId: string) {
  // Rows of one view stand together under its sub-heading, and the section's own rows come before any of them.
  const bodies: HTMLElement[] = [];
  let view: string | undefined;
  for (const h of hits.toSorted((a, b) => Number(!!a.row.view) - Number(!!b.row.view))) {
    if (!bodies.length || h.row.view !== view) {
      view = h.row.view;
      bodies.push(el('tbody'));
      if (view) bodies.at(-1)!.append(el('tr', { class: 'view-row' }, el('th', { colspan: '4', scope: 'colgroup' }, view)));
    }
    bodies.at(-1)!.append(...rowNodes(h, words, sheet, openId));
  }
  const head = el('thead', null, el('tr', null,
    ...['Task', 'Key', sheet.extra ? 'Remember' : 'VS Code', 'Note'].map(t => el('th', { scope: 'col' }, t))));
  const hid = sheet.sectionPrefix + g;
  const secLink = el('a', { class: 'sec-link', href: '#' + hid, 'data-jump': hid, 'aria-label': `Link to ${sheet.groupTitles[g]}` },
    linkIcon(), el('span', null, sheet.groupTitles[g]!));
  return el('section', { class: 'group', 'aria-labelledby': hid, 'data-testid': TEST_IDS.keySection(g) },
    el('h2', { id: hid }, secLink), el('table', null, head, ...bodies));
}

/** Draws the keys and returns how many rows each section shows. */
export function renderTable(state: State, sheet: Sheet, words: string[], shown: Hit[], others: Match[]) {
  const box = $('keys');
  box.className = sheet.extra ? `sheet-extra sheet-${sheet.id}` : 'sheet-nvim';
  box.replaceChildren();
  if (!shown.length) box.append(emptyState(state, sheet, words, others));
  const counts: Record<string, number> = {};
  for (const [g] of sheet.groups.slice(1)) {
    const hits = shown.filter(h => h.row.group === g);
    counts[g] = hits.length;
    if (hits.length) box.append(groupSection(g, hits, words, sheet, state.open));
  }
  if (sheet.leftOut) box.append(el('p', { class: 'left-out' }, sheet.leftOut));
  return counts;
}
