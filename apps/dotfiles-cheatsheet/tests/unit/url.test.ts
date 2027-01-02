import { describe, expect, test } from 'bun:test';
import * as fc from 'fast-check';
import { SHEETS, SHEET_ORDER } from '../../src/data';
import type { SheetId } from '../../src/data/schema';
import { groupChoices } from '../../src/state/lookup';
import { normalize, reduce } from '../../src/state/reducer';
import { hasFilters, initialState, type Action, type State } from '../../src/state/types';
import { hashForState, stateFromHash } from '../../src/state/url';

const rowIds = SHEET_ORDER.flatMap(id => SHEETS[id].rows.map(r => r.id));
const storyIds = SHEET_ORDER.flatMap(id => Object.keys(SHEETS[id].stories));
const groups = [...new Set(SHEET_ORDER.flatMap(id => groupChoices(SHEETS[id]).map(g => g[0])))];
const sections = ['', 'grammar', 'week-panel', 'h-git', 'h-lazygit-files', 'h-herdr-panes', 'h-ghostty-avoid', 'nonsense'] as const;

const sheetArb = fc.constantFrom<SheetId>(...SHEET_ORDER);
const queryArb = fc.oneof(
  fc.constantFrom('', 'stash', 'split window', 'zzzz', '⌘', 'a&b=c#d'),
  fc.string({ maxLength: 12 }),
);

const stateArb: fc.Arbitrary<State> = fc.record({
  sheet: sheetArb,
  q: queryArb,
  group: fc.constantFrom('all', 'recipes', 'bogus', ...groups),
  week: fc.boolean(),
  noserver: fc.boolean(),
  story: fc.boolean(),
  open: fc.constantFrom('', 'gone', ...storyIds, ...rowIds),
  section: fc.constantFrom(...sections),
});

const actionArb: fc.Arbitrary<Action> = fc.oneof(
  fc.record({ type: fc.constant('search' as const), q: queryArb }),
  fc.constant({ type: 'escapeSearch' as const }),
  fc.record({ type: fc.constant('filter' as const), key: fc.constant('group' as const), value: fc.constantFrom('all', ...groups) }),
  fc.record({
    type: fc.constant('filter' as const),
    key: fc.constantFrom('week' as const, 'noserver' as const, 'story' as const),
    value: fc.boolean(),
  }),
  fc.constant({ type: 'clear' as const }),
  fc.constant({ type: 'unfilter' as const }),
  fc.record({ type: fc.constant('section' as const), id: fc.constantFrom(...sections) }),
  fc.record({ type: fc.constant('open' as const), id: fc.constantFrom('', ...storyIds) }),
  fc.record({ type: fc.constant('sheet' as const), sheet: sheetArb, keepQuery: fc.boolean() }),
  fc.record({ type: fc.constant('goTo' as const), id: fc.constantFrom(...rowIds) }),
);

// Set FC_SEED=<int> to replay a failing run with the same generated cases.
function assertOptions(): fc.Parameters<unknown> {
  const raw = process.env.FC_SEED;
  if (raw === undefined || raw === '') return { numRuns: 2000 };
  if (!/^-?\d+$/.test(raw)) {
    throw new Error(`Invalid FC_SEED "${raw}": expected a base-10 integer.`);
  }
  const seed = Number(raw);
  if (!Number.isSafeInteger(seed)) {
    throw new Error(`Invalid FC_SEED "${raw}": outside JavaScript safe integer range.`);
  }
  return { numRuns: 2000, seed };
}

describe('generated states', () => {
  test('every state survives the address unchanged, so bookmarks keep working', () => {
    fc.assert(
      fc.property(stateArb, raw => {
        const state = normalize(raw);
        const hash = hashForState(state);
        expect(normalize(stateFromHash(hash.slice(1)))).toEqual(state);
        expect(hashForState(stateFromHash(hash.slice(1)))).toBe(hash);
      }),
      assertOptions(),
    );
  });

  test('after any sequence of user actions, a reload keeps the view and Clear leaves no filter', () => {
    fc.assert(
      fc.property(fc.array(actionArb, { maxLength: 25 }), actions => {
        let state = initialState();
        for (const action of actions) {
          state = normalize(reduce(state, action).state);
          const hash = hashForState(state);
          expect(normalize(stateFromHash(hash.slice(1)))).toEqual(state);
          expect(hashForState(stateFromHash(hash.slice(1)))).toBe(hash);
          if (action.type === 'clear') expect(hasFilters(state)).toBe(false);
        }
      }),
      assertOptions(),
    );
  });
});
