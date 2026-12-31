import AxeBuilder from '@axe-core/playwright';
import { TEST_IDS as T } from '../../src/elements/test-ids';
import { expect, test, url } from './page';

const SHEETS = ['nvim', 'lazygit', 'herdr', 'ghostty'];
const SIZES = [
  { width: 1440, height: 900, rail: true, sticky: true },
  { width: 1100, height: 900, rail: true, sticky: true },
  { width: 720, height: 900, rail: false, sticky: true },
  { width: 720, height: 500, rail: false, sticky: false },
  { width: 390, height: 844, rail: false, sticky: false },
];

for (const { width, height, rail, sticky } of SIZES) {
  test(`at ${width}x${height} nothing spills sideways and the right controls show`, async ({ page }) => {
    await page.setViewportSize({ width, height });
    for (const sheet of SHEETS) {
      await test.step(`Given ${sheet}`, () => page.goto(url(sheet === 'nvim' ? '' : '#sheet=' + sheet)));
      await test.step('Then the page fits, with contents, search bar and targets as this size needs', async () => {
        expect.soft(await page.evaluate(() => document.documentElement.scrollWidth), sheet).toBeLessThanOrEqual(width);
        await expect.soft(page.getByTestId(T.tocDesktop)).toBeVisible({ visible: rail });
        await expect.soft(page.getByTestId(T.tocDrawer)).toBeVisible({ visible: !rail });
        // The lazygit map is too tall to stick.
        await expect.soft(page.getByTestId(T.finder)).toHaveCSS('position', sticky && sheet !== 'lazygit' ? 'sticky' : 'static');
        const small = await page.locator('button:visible, .choice:visible, .check:visible, summary:visible')
          .evaluateAll(els => els.filter(e => e.getBoundingClientRect().height < 24).map(e => e.textContent));
        expect.soft(small, `${sheet}: targets under 24px`).toEqual([]);
      });
    }
  });
}

for (const sheet of SHEETS) {
  test(`${sheet} has no accessibility fault, story open and search marked`, async ({ page }) => {
    await test.step('Given a story open on a searched sheet', async () => {
      await page.goto(url('#sheet=' + sheet + '&q=a'));
      await page.locator('.story-btn').first().click();
    });
    await test.step('Then axe finds nothing at WCAG 2.2 AA', async () => {
      const { violations } = await new AxeBuilder({ page }).withTags(['wcag2a', 'wcag2aa', 'wcag21aa', 'wcag22aa']).analyze();
      expect.soft(violations.map(v => `${v.id}: ${v.nodes.map(n => n.target).slice(0, 3).join(' ')}`)).toEqual([]);
    });
  });
}
