import { SHEETS, SHEET_ORDER } from '../../src/data';
import { TEST_IDS as T } from '../../src/elements/test-ids';
import type { Page } from '@playwright/test';
import { expect, test, url } from './page';

// The offered controls per sheet: a box only where it can hide something, lazygit's radios only its map panels.
const BOX_ID = { week: T.filterWeek, story: T.filterStory, noserver: T.filterNoServer } as const;
const radios = (sheet: typeof SHEETS[keyof typeof SHEETS]) =>
  sheet.map ? sheet.map.map(([group]) => group) : sheet.groups.map(([group]) => group).filter(g => g !== 'all');

const shown = (page: Page) =>
  page.locator('#keys tr[data-testid^="key-row-"]').evaluateAll(rows =>
    rows.filter(r => r.checkVisibility()).map(r => r.id.slice(4)).sort());

// What each control must leave on the screen, read from the page's data and not from its filter code.
for (const sid of SHEET_ORDER) {
  const sheet = SHEETS[sid];
  const ids = (rows: typeof sheet.rows) => rows.map(r => r.id).sort();
  const boxes: Partial<Record<keyof typeof BOX_ID, string[]>> = {
    week: ids(sheet.first ? sheet.rows.filter(r => sheet.first!.includes(r.id)) : sheet.rows.filter(r => r.week)),
  };
  // A box exists only where it can hide something: "with a story" is pointless when every row has one.
  if (sheet.rows.some(r => !sheet.stories[r.id])) boxes.story = ids(sheet.rows.filter(r => !!sheet.stories[r.id]));
  if (sheet.rows.some(r => r.server)) boxes.noserver = ids(sheet.rows.filter(r => !r.server));

  test(`${sid}: each filter shows exactly the rows the data promises`, async ({ page }) => {
    await page.goto(url(sid === 'nvim' ? '' : `#sheet=${sid}`));
    const all = await shown(page);
    for (const [name, want] of Object.entries(boxes)) {
      const box = page.getByTestId(BOX_ID[name as keyof typeof BOX_ID]);
      await box.click();
      expect.soft(await shown(page), `${sid} ${name} on`).toEqual(want);
      await box.click();
      expect.soft(await shown(page), `${sid} ${name} off`).toEqual(all);
    }
    for (const group of radios(sheet)) {
      await page.getByTestId(T.groupChoice(group)).click();
      const want = sheet.rows.filter(r => r.group === group || r.group === sheet.shared);
      expect.soft(await shown(page), `${sid} group ${group}`).toEqual(ids(want));
    }
  });
}
