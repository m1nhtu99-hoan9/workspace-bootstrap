import { SHEETS } from './data/index';
import { otherSheetMatches, renderOtherHits } from './elements/cross';
import { buildFinder, renderCount, renderSummary, syncControls } from './elements/finder';
import { syncStickyOffset } from './elements/scroll';
import { renderSheetChrome } from './elements/sheet-chrome';
import { renderBadges, selectTab } from './elements/tabs';
import { renderTable } from './elements/table';
import { renderToc } from './elements/toc';
import { matchRows, wordsOf } from './state/search';
import type { Change } from './state/store';

export function render({ state, notice, sheetChanged }: Change) {
  const sheet = SHEETS[state.sheet];
  if (sheetChanged) {
    selectTab(state.sheet);
    renderSheetChrome(sheet);
    buildFinder(state, sheet);
  }
  syncControls(state);
  const words = wordsOf(state.q);
  const shown = matchRows(words, sheet, state);
  renderBadges(state, words);
  const others = otherSheetMatches(state, words);
  renderOtherHits(shown.length ? others : []);
  const counts = renderTable(state, sheet, words, shown, others);
  renderSummary(state, sheet);
  renderToc(counts, sheet);
  renderCount(state, sheet, shown, notice);
  syncStickyOffset();
}
