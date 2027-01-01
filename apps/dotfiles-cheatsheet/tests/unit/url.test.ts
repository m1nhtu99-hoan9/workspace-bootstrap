import { describe, expect, test } from 'bun:test';
import { SHEETS, SHEET_ORDER } from '../../src/data';
import { groupChoices } from '../../src/state/lookup';
import { normalize } from '../../src/state/reducer';
import type { State } from '../../src/state/types';
import { hashForState, stateFromHash } from '../../src/state/url';

// A fixed seed, so a failure can be run again.
let seed = 11;
const random = (n: number) => (seed = (seed * 48271) % 2147483647) % n;
const pick = <T>(list: readonly T[]) => list[random(list.length)]!;

const rows = SHEET_ORDER.flatMap(id => SHEETS[id].rows);
const section = () => pick(['', '', 'grammar', 'week-panel', 'h-git', 'h-lazygit-files', 'h-herdr-panes', 'h-ghostty-avoid', 'nonsense']);

function randomState(): State {
  const sheet = pick(SHEET_ORDER), s = SHEETS[sheet];
  return {
    sheet,
    q: pick(['', '', 'stash', 'split window', 'zzzz', '⌘']),
    group: pick(['all', 'all', ...groupChoices(s).map(g => g[0]), 'recipes', 'bogus']),
    week: random(4) === 0,
    noserver: random(4) === 0,
    story: random(4) === 0,
    open: pick(['', '', pick(rows).id, pick(Object.keys(s.stories))]),
    section: section(),
  };
}

describe('generated states', () => {
  test('500 of them survive the address unchanged, so bookmarks keep working', () => {
    for (let i = 0; i < 500; i++) {
      const state = normalize(randomState());
      const hash = hashForState(state);
      expect(normalize(stateFromHash(hash.slice(1)))).toEqual(state);
      expect(hashForState(stateFromHash(hash.slice(1)))).toBe(hash);
    }
  });
});
