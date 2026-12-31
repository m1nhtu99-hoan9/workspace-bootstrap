import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

export const OLD_PAGE = resolve(import.meta.dir, '../../../../dotfiles/nvim/docs/cheatsheet.html');

/** Runs the old page's own script up to the first code that needs a document. */
export function oldPage() {
  const html = readFileSync(OLD_PAGE, 'utf8');
  const from = (mark: string, start = 0) => {
    const i = html.indexOf(mark, start);
    if (i < 0) throw new Error(`the old page no longer has: ${mark}`);
    return i;
  };
  const start = from('<script>') + '<script>'.length;
  const logic = html.slice(start, from('\nlet chromeReady', start));
  const choices = html.slice(from('function groupChoices', start), from('function rebuildGroupRadios', start));
  return new Function(`${logic}\n${choices}
    return { SHEETS, SHEET_ORDER, GRAMMAR, MODE_LABEL, RISK_LABEL, problems,
      EMPTY_FILTERS, wordsOf, matchRow, haystack, snippet, keyPartsNvim, keyPartsExtra,
      formatMacChord, hashForState, stateFromHash, normalize, reduce, hasFilters };`)();
}
