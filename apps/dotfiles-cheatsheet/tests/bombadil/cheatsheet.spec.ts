// Bombadil browser specification for apps/dotfiles-cheatsheet (invariants from VIEW_SPEC.md).
import { always, next, now } from "@antithesishq/bombadil";
import { extract } from "@antithesishq/bombadil/browser";
import { lastAction } from "@antithesishq/bombadil/browser/defaults/actions";
export * from "@antithesishq/bombadil/browser/defaults";

const view = extract((s) => {
  const d = s.document;
  const input = d.querySelector('[data-testid="search-input"]') as HTMLInputElement | null;
  const box = (id: string) => (d.querySelector(`[data-testid="${id}"]`) as HTMLInputElement | null)?.checked ?? null;
  return {
    hash: s.window.location.hash,
    q: input ? input.value.trim() : null,
    tab: d.querySelector('[data-testid^="sheet-tab-"][aria-selected="true"]')?.getAttribute("data-testid") ?? null,
    count: d.querySelector('[data-testid="result-count"] strong')?.textContent ?? null,
    week: box("filter-week"),
    noserver: box("filter-noserver"),
    story: box("filter-story"),
    rows: d.querySelectorAll('#keys tr[data-testid^="key-row-"]').length,
  };
});

// The count above the table matches the rows currently shown in the table.
export const countMatchesRows = always(() => {
  const v = view.current;
  return v.count === null || v.count.startsWith(`${v.rows} of `);
});

// Reloading keeps the same sheet, search, filters, count, and rows because the URL hash holds the view.
export const reloadKeepsView = always(
  now(() => {
    const { hash, q, tab, count, week, noserver, story, rows } = view.current;
    const before = JSON.stringify({ hash, q, tab, count, week, noserver, story, rows });
    return next(() => {
      if (lastAction.current !== "Reload") return true;
      const { hash, q, tab, count, week, noserver, story, rows } = view.current;
      return JSON.stringify({ hash, q, tab, count, week, noserver, story, rows }) === before;
    });
  }),
);
