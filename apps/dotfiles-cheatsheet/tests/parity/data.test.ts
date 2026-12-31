import { expect, test } from 'bun:test';
import { GRAMMAR } from '../../src/data/grammar';
import { SHEETS, SHEET_ORDER } from '../../src/data/index';
import { SOURCE_KINDS } from '../../src/data/schema';
import { oldPage } from './old-page';

const old = oldPage();

/** The one change of shape: `{ help: 'tag', quote }` is now `{ kind: 'help', ref: 'tag', quote }`. */
function newShape(value: unknown): unknown {
  if (Array.isArray(value)) return value.map(newShape);
  if (!value || typeof value !== 'object') return value;
  const o = value as Record<string, unknown>;
  const kind = SOURCE_KINDS.find(k => typeof o[k] === 'string');
  if (kind && typeof o.quote === 'string') {
    const { [kind]: ref, ...rest } = o;
    return { kind, ref, ...rest };
  }
  return Object.fromEntries(Object.entries(o).map(([k, v]) => [k, newShape(v)]));
}

test('the old page reports no bad row', () => expect(old.problems).toEqual([]));
test('grammar is the old one', () => expect(GRAMMAR).toStrictEqual(old.GRAMMAR));
test('sheet order is the old one', () => expect(SHEET_ORDER).toEqual(old.SHEET_ORDER));

for (const sid of SHEET_ORDER) {
  test(`${sid}: every row, story, source, group and order is the old one`, () => {
    const { problems: _, ...before } = old.SHEETS[sid];
    const after = SHEETS[sid];
    expect(after.rows.map(r => r.id)).toEqual(before.rows.map((r: { id: string }) => r.id));
    expect(Object.keys(after.stories).sort()).toEqual(Object.keys(before.stories).sort());
    expect<unknown>(after).toEqual(newShape(before));
  });
}
