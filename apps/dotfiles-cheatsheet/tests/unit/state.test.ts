import { describe, expect, test } from 'bun:test';
import { SHEETS, SHEET_ORDER } from '../../src/data/index';
import { formatMacChord, keyPartsExtra } from '../../src/state/key-format';
import { normalize, reduce } from '../../src/state/reducer';
import { markRanges, matchRows, wordsOf } from '../../src/state/search';
import { initialState } from '../../src/state/types';
import { hashForState, stateFromHash } from '../../src/state/url';

const start = initialState();

describe('bookmarks', () => {
  test.each([
    'q=split&group=windows&week=1&noserver=1&story=1&open=split-right',
    'q=split+window',
    'sheet=lazygit&q=stash',
    'sheet=herdr&q=pane&section=h-herdr-panes',
    'h-git',
    'grammar',
    'h-lazygit-files',
  ])('#%s reads and writes back unchanged', raw => {
    expect(hashForState(stateFromHash(raw))).toBe('#' + raw);
  });

  test('opening a story from a section replaces the section link', () => {
    const { state } = reduce(normalize(stateFromHash('h-git')), { type: 'open', id: 'code-definition' });
    expect(hashForState(state)).toBe('#open=code-definition');
  });

  test('a story id alone finds its sheet', () => {
    expect(stateFromHash('open=lg-rec-fix-last').sheet).toBe('lazygit');
  });

  test('a stale bookmark falls back to the whole first sheet', () => {
    expect(normalize(stateFromHash('sheet=emacs&group=nope&open=gone'))).toEqual(start);
  });
});

describe('search', () => {
  test('Escape clears the search only, and Back can undo it', () => {
    const from = { ...start, q: 'word', group: 'move' };
    expect(reduce(from, { type: 'escapeSearch' })).toEqual({ state: { ...from, q: '' }, push: true });
  });

  test('a filter that hides every match here does not hide the matches on another sheet', () => {
    const { state } = reduce({ ...start, q: 'stash', week: true, group: 'move' }, { type: 'sheet', sheet: 'lazygit' });
    expect(state).toMatchObject({ sheet: 'lazygit', q: 'stash', week: false, group: 'all' });
    expect(matchRows(wordsOf(state.q), SHEETS.lazygit, state).length).toBeGreaterThan(0);
  });

  test('every word must be found, in the row or in its story', () => {
    expect(matchRows(['next', 'zzzz'], SHEETS.nvim, start)).toEqual([]);
  });

  test('a word that lives in text the row does not show still finds the row', () => {
    expect(matchRows(wordsOf('yank'), SHEETS.lazygit, start).map(h => h.row.id)).toContain('lg-com-copy');
  });

  test('every word a sheet hints at finds a key', () => {
    for (const sid of SHEET_ORDER) {
      const hint = SHEETS[sid].hint.split(', ');
      expect(hint.length).toBeGreaterThanOrEqual(3);
      for (const word of hint) expect(matchRows(wordsOf(word), SHEETS[sid], start)).not.toHaveLength(0);
    }
  });

  test('overlapping marks are not doubled', () => {
    expect(markRanges('stash stashes', ['stash', 'as'])).toEqual([[0, 5], [6, 11]]);
  });
});

describe('Mac key text', () => {
  test.each([
    ['<Shift-Command-p>', '⇧⌘P'], ['<Command-=>', '⌘='], ['<Command-->', '⌘-'], ['<Option-Left>', '⌥←'],
  ])('%s is %s', (raw, shown) => expect(formatMacChord(raw)).toBe(shown));

  test('only the first press of a two-step chord is a prefix, and lazygit has none', () => {
    expect(keyPartsExtra('<Ctrl-b> w').map(p => p.mod)).toEqual([true, false]);
    expect(keyPartsExtra('2 Space', true).map(p => p.mod)).toEqual([false, false]);
  });
});
