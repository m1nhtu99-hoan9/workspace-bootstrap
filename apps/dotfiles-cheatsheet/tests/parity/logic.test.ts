import { expect, test } from 'bun:test';
import { SHEETS, SHEET_ORDER } from '../../src/data/index';
import { formatMacChord, keyPartsExtra, keyPartsNvim } from '../../src/state/key-format';
import { groupChoices } from '../../src/state/lookup';
import { normalize, reduce, sheetHits } from '../../src/state/reducer';
import { matchRows, snippet, wordsOf } from '../../src/state/search';
import type { Action, State } from '../../src/state/types';
import { hashForState, stateFromHash } from '../../src/state/url';
import { oldPage } from './old-page';

const old = oldPage();

// A fixed seed, so a failure can be run again.
let seed = 7;
const random = (n: number) => (seed = (seed * 48271) % 2147483647) % n;
const pick = <T>(list: readonly T[]) => list[random(list.length)]!;

const rows = SHEET_ORDER.flatMap(id => SHEETS[id].rows);
const stories = SHEET_ORDER.flatMap(id => Object.values(SHEETS[id].stories));
const vocabulary = [...new Set([...rows.map(r => `${r.task} ${r.keys} ${r.note ?? ''} ${r.remember ?? ''}`), ...stories.map(s => s.plain)]
  .join(' ').split(/\s+/))];
const query = () => pick(['', '', pick(vocabulary), pick(vocabulary).slice(0, 3), `${pick(vocabulary)} ${pick(vocabulary)}`, 'zzzz', '⌘', '<ctrl', 'Stash ']);
const section = () => pick(['', '', 'grammar', 'week-panel', 'h-git', 'h-lazygit-files', 'h-herdr-panes', 'h-ghostty-avoid', 'nonsense']);

function randomState(): State {
  const sheet = pick(SHEET_ORDER), s = SHEETS[sheet];
  return {
    sheet, q: query(), group: pick(['all', 'all', ...groupChoices(s).map(g => g[0]), 'recipes', 'bogus']),
    week: random(4) === 0, noserver: random(4) === 0, story: random(4) === 0,
    open: pick(['', '', pick(rows).id, pick(Object.keys(s.stories))]), section: section(),
  };
}

function randomAction(state: State): Action {
  const row = pick(SHEETS[state.sheet].rows).id;
  return pick<Action>([
    { type: 'search', q: query() }, { type: 'escapeSearch' }, { type: 'clear' }, { type: 'unfilter' },
    { type: 'filter', key: 'group', value: pick(groupChoices(SHEETS[state.sheet]))[0] },
    { type: 'filter', key: 'week', value: true }, { type: 'filter', key: 'story', value: true },
    { type: 'section', id: section() }, { type: 'open', id: row }, { type: 'goTo', id: row }, { type: 'goTo', id: 'nope' },
    { type: 'sheet', sheet: pick(SHEET_ORDER) }, { type: 'sheet', sheet: pick(SHEET_ORDER), keepQuery: false },
    { type: 'hash', raw: hashForState(randomState()).slice(1) }, { type: 'hash', raw: section() },
  ]);
}

const ids = (hits: { row: { id: string }; plainWord: string; untestedWord: string }[]) =>
  hits.map(h => [h.row.id, h.plainWord, h.untestedWord]);

test('500 generated states and searches: same state, rows, counts and address as the old page', () => {
  let shown = 0;
  for (let i = 0; i < 500; i++) {
    const raw = randomState();
    const state = normalize(raw);
    expect(state).toEqual(old.normalize(raw));
    const action = randomAction(state);
    const after = reduce(state, action);
    expect(after).toEqual(old.reduce(state, action));
    const next = normalize(after.state);
    expect(next).toEqual(old.normalize(after.state));

    const hash = hashForState(next);
    expect(hash).toBe(old.hashForState(next));
    expect(stateFromHash(hash.slice(1), state.sheet)).toEqual(old.stateFromHash(hash.slice(1), state.sheet));

    const words = wordsOf(next.q);
    const mine = matchRows(words, SHEETS[next.sheet], next);
    const theirs = old.SHEETS[next.sheet].rows.map((r: object) => old.matchRow(r, words, old.SHEETS[next.sheet], next)).filter(Boolean);
    expect(ids(mine)).toEqual(ids(theirs));
    shown += mine.length;

    for (const sid of SHEET_ORDER) {
      const target = sid === next.sheet ? { ...next, ...old.EMPTY_FILTERS } : old.normalize(old.reduce(next, { type: 'sheet', sheet: sid }).state);
      const count = old.SHEETS[sid].rows.filter((r: object) => old.matchRow(r, words, old.SHEETS[sid], target)).length;
      expect(sheetHits(next, sid, words).length).toBe(count);
    }
  }
  expect(shown).toBeGreaterThan(500);
});

test('every row and story step shows the same key text', () => {
  const steps = stories.flatMap(s => (s.steps ?? []).map(x => x.keys));
  for (const keys of [...rows.map(r => r.keys), ...steps, '<Command-Shift-p>', '<Command-Shift-,>', '<Command-=>', '<Command-->', '<Option-Left>', '<', '<>']) {
    expect(keyPartsNvim(keys)).toEqual(old.keyPartsNvim(keys));
    expect(keyPartsExtra(keys)).toEqual(old.keyPartsExtra(keys));
    expect(keyPartsExtra(keys, true)).toEqual(old.keyPartsExtra(keys, true));
  }
  expect(formatMacChord('<Shift-Command-p>')).toBe(old.formatMacChord('<Shift-Command-p>'));
});

test('story snippets are cut at the same places', () => {
  for (const s of stories) {
    const word = pick(s.plain.toLowerCase().split(/\s+/));
    expect(snippet(s.plain, word)).toBe(old.snippet(s.plain, word));
  }
});
