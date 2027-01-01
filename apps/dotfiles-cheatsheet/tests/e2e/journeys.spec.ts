import { SHEETS } from '../../src/data';
import { TEST_IDS as T } from '../../src/elements/test-ids';
import { RISK_LABEL } from '../../src/state/search';
import { expect, test, url } from './page';

test('typing a task narrows the keys, marks the word and Clear brings all back', async ({ page }) => {
  await test.step('Given the Neovim sheet', () => page.goto(url()));
  await test.step('When I search for "split"', () => page.getByTestId(T.searchInput).fill('split'));
  await test.step('Then only matches are left, and every tab counts its own', async () => {
    await expect.soft(page.getByTestId(T.keyRow('move-word-next'))).toHaveCount(0);
    const rows = await page.locator('#keys tr[data-testid^="key-row-"]').count();
    await expect.soft(page.getByTestId(T.resultCount).locator('strong')).toHaveText(new RegExp(`^${rows} of \\d+$`));
    await expect.soft(page.locator('#keys mark').first()).toHaveText(/split/i);
    await expect.soft(page.getByTestId(T.tabBadge('herdr'))).toHaveText(/^[1-9]/);
  });
  await test.step('When I press Clear, then every key is back and I can type again', async () => {
    await page.getByTestId(T.clearFilters).click();
    await expect.soft(page.getByTestId(T.keyRow('move-word-next'))).toBeVisible();
    await expect.soft(page.getByTestId(T.searchInput)).toBeFocused();
  });
  await test.step('And typing adds no history entry', async () => {
    const entries = await page.evaluate(() => history.length);
    await page.getByTestId(T.searchInput).fill('window');
    expect.soft(await page.evaluate(() => history.length), 'history grew while typing').toBe(entries);
  });
});

test('a search that a group hides still shows where the answer is', async ({ page }) => {
  await test.step('Given Neovim filtered to Move', () => page.goto(url('#q=stash&group=move')));
  await test.step('Then it offers the hidden match here and the ones on lazygit', async () => {
    await expect.soft(page.getByTestId(T.unfilterBtn)).toBeVisible();
    await expect.soft(page.getByTestId(T.crossSwitchBtn('lazygit'))).toBeVisible();
  });
  await test.step('When I take the lazygit offer, then the search comes with me', async () => {
    await page.getByTestId(T.crossSwitchBtn('lazygit')).click();
    await expect.soft(page.getByTestId(T.sheetTab('lazygit'))).toHaveAttribute('aria-selected', 'true');
    await expect.soft(page.getByTestId(T.searchInput)).toHaveValue('stash');
  });
});

test('"/" jumps to the search, and only when I am not already typing', async ({ page }) => {
  await test.step('Given a fresh page', () => page.goto(url()));
  await test.step('Then Ctrl+/ leaves the focus alone', async () => {
    await page.keyboard.press('Control+/');
    await expect.soft(page.getByTestId(T.searchInput)).not.toBeFocused();
  });
  await test.step('When I press "/" twice, then the second one is typed', async () => {
    await page.keyboard.press('/');
    await page.keyboard.press('/');
    await expect.soft(page.getByTestId(T.searchInput)).toHaveValue('/');
  });
});

test('Escape closes one thing at a time: contents, then search, then story', async ({ page }) => {
  const story = page.getByTestId(T.storyPanel('code-definition'));
  const drawer = page.getByTestId(T.tocDrawer);
  await test.step('Given an open story, a search and the open contents menu', async () => {
    await page.setViewportSize({ width: 720, height: 900 });
    await page.goto(url('#q=definition&open=code-definition'));
    await drawer.locator('summary').click();
  });
  await test.step('Then the first Escape closes only the menu', async () => {
    await page.keyboard.press('Escape');
    await expect.soft(drawer).not.toHaveAttribute('open', '');
    await expect.soft(page.getByTestId(T.searchInput)).toHaveValue('definition');
    await expect.soft(story).toBeVisible();
  });
  await test.step('And Escape in the search clears only the search', async () => {
    await page.getByTestId(T.searchInput).press('Escape');
    await expect.soft(page.getByTestId(T.searchInput)).toHaveValue('');
    await expect.soft(story).toBeVisible();
  });
  await test.step('And Escape on the story closes it and returns to its row', async () => {
    await page.getByTestId(T.storyToggle('code-definition')).focus();
    await page.keyboard.press('Escape');
    await expect.soft(story).toHaveCount(0);
    await expect.soft(page.getByTestId(T.storyToggle('code-definition'))).toBeFocused();
  });
});

test('opening a story does not move the row I clicked', async ({ page }) => {
  const toggle = page.getByTestId(T.storyToggle('code-definition'));
  await test.step('Given the row on screen', async () => {
    await page.goto(url());
    await toggle.scrollIntoViewIfNeeded();
  });
  const before = (await toggle.boundingBox())!.y;
  await test.step('When I click it, then it stays where it was', async () => {
    await toggle.click();
    await expect.soft(page.getByTestId(T.storyPanel('code-definition'))).toBeVisible();
    expect.soft(Math.abs((await toggle.boundingBox())!.y - before)).toBeLessThanOrEqual(2);
  });
  await test.step('And Close story puts me back on the row', async () => {
    await page.getByTestId(T.storyClose('code-definition')).click();
    await expect.soft(toggle).toBeFocused();
  });
});

test('"Goes with" takes me to a row my filter hides, and says so', async ({ page }) => {
  await test.step('Given a story open in the Code group', () => page.goto(url('#group=code&open=code-definition')));
  await test.step('When I follow "Goes with" to a hidden key', () => page.getByTestId(T.storySee('find-help')).click());
  await test.step('Then the filter is cleared, the row has focus and the page says why', async () => {
    await expect.soft(page.getByTestId(T.groupChoice('all')).locator('input')).toBeChecked();
    await expect.soft(page.locator('#key-find-help :focus')).toHaveCount(1);
    await expect.soft(page.getByTestId(T.resultCount)).toContainText('cleared to show');
  });
});

test('arrows, Home and End move between sheets, each with its own controls', async ({ page }) => {
  await test.step('Given the focus on the Neovim tab', async () => {
    await page.goto(url());
    await page.getByTestId(T.sheetTab('nvim')).focus();
  });
  await test.step('When I press Left, then I am on the last sheet without Neovim-only controls', async () => {
    await page.keyboard.press('ArrowLeft');
    await expect.soft(page.getByTestId(T.sheetTab('ghostty'))).toBeFocused();
    await expect.soft(page.getByTestId(T.grammarPanel)).toBeHidden();
    await expect.soft(page.getByTestId(T.filterNoServer)).toBeHidden();
  });
  await test.step('And Home returns, and lazygit offers no story filter', async () => {
    await page.keyboard.press('Home');
    await expect.soft(page.getByTestId(T.grammarPanel)).toBeVisible();
    await page.keyboard.press('ArrowRight');
    await expect.soft(page.getByTestId(T.filterStory)).toBeHidden();
    await page.keyboard.press('End');
    await expect.soft(page.getByTestId(T.sheetTab('ghostty'))).toBeFocused();
  });
});

test('Back undoes a filter and a sheet change, and reload keeps my view', async ({ page }) => {
  await test.step('Given I filtered to Git and then opened herdr', async () => {
    await page.goto(url());
    await page.getByTestId(T.groupChoice('git')).click();
    await page.getByTestId(T.sheetTab('herdr')).click();
  });
  await test.step('Then Back returns to Git, and reload stays there', async () => {
    await page.goBack();
    await page.reload();
    await expect.soft(page.getByTestId(T.sheetTab('nvim'))).toHaveAttribute('aria-selected', 'true');
    await expect.soft(page.getByTestId(T.groupChoice('git')).locator('input')).toBeChecked();
  });
  await test.step('And Back again shows everything', async () => {
    await page.goBack();
    await expect.soft(page.getByTestId(T.groupChoice('all')).locator('input')).toBeChecked();
  });
});

test('Back undoes a filter and leaves the focus on it', async ({ page }) => {
  const git = page.getByTestId(T.groupChoice('git')).locator('input');
  for (const control of [git, page.getByTestId(T.filterWeek), page.getByTestId(T.filterNoServer), page.getByTestId(T.filterStory)]) {
    await test.step(`When I turn on ${control} and go Back, then it is off and still has the focus`, async () => {
      await page.goto(url());
      await control.focus();
      await page.keyboard.press('Space');
      await expect.soft(control).toBeChecked();
      await page.goBack();
      await expect.soft(control).not.toBeChecked();
      await expect.soft(control).toBeFocused();
    });
  }
});

test('a bookmarked story opens on its sheet and in view', async ({ page }) => {
  for (const size of [{ width: 1440, height: 900 }, { width: 720, height: 900 }, { width: 720, height: 500 }, { width: 390, height: 844 }]) {
    await test.step(`Given a ${size.width}x${size.height} window`, () => page.setViewportSize(size));
    await test.step('When I open a lazygit story bookmark', () => page.goto(url('#open=lg-rec-fix-last')));
    await test.step('Then lazygit shows it on screen', async () => {
      await expect.soft(page.getByTestId(T.sheetTab('lazygit'))).toHaveAttribute('aria-selected', 'true');
      await expect.soft(page.getByTestId(T.storyPanel('lg-rec-fix-last'))).toBeInViewport();
    });
  }
});

test('a contents link puts the heading below the search bar and marks where I am', async ({ page }) => {
  for (const size of [{ width: 1440, height: 900 }, { width: 720, height: 900 }, { width: 720, height: 500 }, { width: 390, height: 844 }]) {
    await test.step(`Given a ${size.width}x${size.height} window`, () => page.setViewportSize(size));
    await test.step('When I pick Git in the contents', async () => {
      await page.goto(url());
      const drawer = page.getByTestId(T.tocDrawer);
      if (await drawer.isVisible()) await drawer.locator('summary').click();
      const link = (await drawer.isVisible()) ? drawer.locator('a[href="#h-git"]') : page.getByTestId(T.tocLink('h-git'));
      await link.click();
    });
    await test.step('Then the heading sits clear of the bar, and the contents point to it', async () => {
      const gap = await page.evaluate(() => {
        const bar = document.querySelector('.finder')!;
        const below = getComputedStyle(bar).position === 'sticky' ? bar.getBoundingClientRect().bottom : 0;
        return Math.round(document.querySelector('#h-git')!.getBoundingClientRect().top - below);
      });
      expect.soft(gap, `${size.width}x${size.height}`).toBeGreaterThanOrEqual(8);
      expect.soft(gap, `${size.width}x${size.height}`).toBeLessThanOrEqual(40);
      await expect.soft(page.getByTestId(T.tocLink('h-git'))).toHaveAttribute('aria-current', 'location');
      await expect.soft(page).toHaveURL(/#h-git$/);
    });
  }
});

test('a focused row is never hidden under the search bar', async ({ page }) => {
  const toggle = page.getByTestId(T.storyToggle('code-definition'));
  await test.step('Given the row has scrolled under the bar', async () => {
    await page.goto(url());
    await toggle.evaluate(n => window.scrollTo(0, n.getBoundingClientRect().top + window.scrollY - 20));
  });
  await test.step('When it gets the focus, then it comes out below the bar', async () => {
    await toggle.evaluate(n => (n as HTMLElement).focus({ preventScroll: true }));
    const bar = (await page.getByTestId(T.finder).boundingBox())!;
    expect.soft((await toggle.boundingBox())!.y).toBeGreaterThanOrEqual(bar.y + bar.height);
  });
});

test('the lazygit panel map shows one panel and what works in any panel', async ({ page }) => {
  await test.step('Given the lazygit sheet', () => page.goto(url('#sheet=lazygit')));
  await test.step('When I pick Stash on the map', () => page.getByTestId(T.groupChoice('stash')).click());
  await test.step('Then Stash and Any panel remain, with a line about this panel', async () => {
    await expect.soft(page.locator('#keys .group')).toHaveCount(2);
    await expect.soft(page.getByTestId(T.keySection('any'))).toBeVisible();
    await expect.soft(page.getByTestId(T.panelSummary)).toContainText('Here:');
  });
});

test('the verb and object picker spells the edit', async ({ page }) => {
  await test.step('Given the picker', () => page.goto(url('#grammar')));
  await test.step('When I pick gc and ip', async () => {
    await page.locator('#verbs').getByText('gc', { exact: true }).click();
    await page.locator('#objects').getByText('ip', { exact: true }).click();
  });
  await test.step('Then it reads gcip and says it works on whole lines', async () => {
    await expect.soft(page.getByTestId(T.grammarCombo)).toContainText('gcip');
    await expect.soft(page.getByTestId(T.grammarCombo)).toContainText('whole lines');
  });
});

test('the button that lifts my filters shows as many matches as it promises', async ({ page }) => {
  await test.step('Given a search my group filter hides on this sheet', () => page.goto(url('#q=stash&group=move')));
  await test.step('When I press it, the promised rows show and the search stays', async () => {
    const promised = Number((await page.getByTestId(T.unfilterBtn).textContent())!.match(/\d+/)![0]);
    await page.getByTestId(T.unfilterBtn).click();
    await expect.soft(page.locator('#keys tr[data-testid^="key-row-"]')).toHaveCount(promised);
    await expect.soft(page.getByTestId(T.searchInput)).toHaveValue('stash');
    await expect.soft(page.getByTestId(T.groupChoice('all')).locator('input')).toBeChecked();
  });
});

test('an empty search offers the sheets that still match, and Clear starts over', async ({ page }) => {
  await test.step('Given a word only Ghostty knows', () => page.goto(url('#q=downwards')));
  await test.step('Then the empty sheet offers Ghostty with its count', async () => {
    await expect.soft(page.getByTestId(T.emptyState)).toBeVisible();
    const offer = page.getByTestId(T.crossSwitchBtn('ghostty'));
    const promised = Number((await offer.textContent())!.match(/\d+/)![0]);
    await offer.click();
    await expect.soft(page.getByTestId(T.sheetTab('ghostty'))).toHaveAttribute('aria-selected', 'true');
    await expect.soft(page.locator('#keys tr[data-testid^="key-row-"]')).toHaveCount(promised);
    await expect.soft(page.getByTestId(T.searchInput)).toHaveValue('downwards');
  });
  await test.step('And a word nothing knows clears the search from the empty state', async () => {
    await page.goto(url('#q=nosuchkey'));
    await expect.soft(page.getByTestId(T.emptyState)).toBeVisible();
    await page.getByTestId(T.emptyState).getByRole('button', { name: 'Clear the search and filters' }).click();
    await expect.soft(page.getByTestId(T.searchInput)).toHaveValue('');
    await expect.soft(page.locator('#keys tr[data-testid^="key-row-"]').first()).toBeVisible();
  });
});

test('a filter that still works on the next sheet comes with me', async ({ page }) => {
  await test.step('Given the week filter on Neovim', async () => {
    await page.goto(url());
    await page.getByTestId(T.filterWeek).click();
  });
  await test.step('When I switch sheets, the week filter and the address keep it', async () => {
    await page.getByTestId(T.sheetTab('ghostty')).click();
    await expect.soft(page.getByTestId(T.filterWeek)).toBeChecked();
    await expect.soft(page).toHaveURL(/#sheet=ghostty&week=1$/);
  });
});

test('a word only a story holds shows under the row, and says when it is untested', async ({ page }) => {
  await test.step('Given a search only a Ghostty story answers', () => page.goto(url('#sheet=ghostty&q=differently')));
  await test.step('Then the row shows a snippet of that story with the word marked', async () => {
    const hit = page.locator('#key-gh-paste .story-hit');
    await expect.soft(hit).toHaveCount(1);
    await expect.soft(hit.locator('mark').first()).toHaveText(/differently/i);
    await expect.soft(hit).not.toContainText('Untested');
  });
  await test.step('And a word from the untested part carries the Untested label', async () => {
    await page.getByTestId(T.searchInput).fill('clicked');
    const hit = page.locator('#key-gh-paste .story-hit');
    await expect.soft(hit).toHaveCount(1);
    await expect.soft(hit).toContainText('Untested');
    await expect.soft(hit.locator('mark').first()).toHaveText(/clicked/i);
  });
});

test('a risky lazygit row warns once, visible without opening the story', async ({ page }) => {
  await test.step('Given the lazygit sheet with no story open', () => page.goto(url('#sheet=lazygit')));
  await test.step('Then every row says its risk in words, and only the risky ones', async () => {
    const problems = await page.evaluate(({ rows, label }) => {
      const out: string[] = [];
      const plain = (t: string) => t.replace(/\s+/g, ' ').toLowerCase();
      for (const row of document.querySelectorAll<HTMLElement>('#keys tr[id^="key-"]')) {
        const text = plain(row.innerText ?? '');
        const data = rows[row.id.slice(4)] as { risk?: string; undo?: string } | undefined;
        if (!data) continue;
        const warns = text.includes('rewrites history') || text.includes('throws away work');
        if (data.risk && !warns) out.push(`${row.id}: says no risk`);
        if (data.risk && !text.includes(label[data.risk]!)) out.push(`${row.id}: the risk tag is not ${label[data.risk]}`);
        if (data.risk === 'rewrites' && !text.includes('only for commits you have not pushed')) out.push(`${row.id}: no pushed-commits sentence`);
        if (data.risk === 'discards' && !/\bz\b/.test(text)) out.push(`${row.id}: no sentence about z`);
        if (!data.risk && warns) out.push(`${row.id}: warns for nothing`);
        if (data.undo && plain(row.textContent ?? '').split(plain(data.undo)).length - 1 !== 1) out.push(`${row.id}: the undo sentence does not show exactly once`);
      }
      return out;
    }, { rows: Object.fromEntries(SHEETS.lazygit.rows.map(r => [r.id, r])), label: RISK_LABEL as Record<string, string> });
    expect.soft(problems).toEqual([]);
  });
});

test('the page works from disk with the network off', async ({ page, context }) => {
  const problems: string[] = [];
  page.on('pageerror', e => problems.push(e.message));
  page.on('console', m => { if (m.type() === 'error') problems.push(m.text()); });
  page.on('request', r => { if (!r.url().startsWith('file:')) problems.push('request ' + r.url()); });
  await test.step('Given no network', () => context.setOffline(true));
  await test.step('When I open the file and visit every sheet', async () => {
    await page.goto(url());
    for (const sheet of ['lazygit', 'herdr', 'ghostty']) await page.getByTestId(T.sheetTab(sheet)).click();
  });
  await test.step('Then keys show, nothing is fetched and nothing fails', async () => {
    await expect.soft(page.locator('#keys tbody tr').first()).toBeVisible();
    expect.soft(problems).toEqual([]);
  });
});
