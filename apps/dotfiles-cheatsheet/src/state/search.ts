import type { Row, Sheet } from '../data/types';
import { keyPartsExtra } from './key-format';
import type { Filters } from './types';

export const RISK_LABEL = { rewrites: 'rewrites history', discards: 'throws away work' };

export type Hit = { row: Row; plainWord: string; untestedWord: string; storyOnly: boolean };

export const wordsOf = (q: string) => q.toLowerCase().split(/\s+/).filter(Boolean);

function haystack(r: Row, sheet: Sheet) {
  const formatted = sheet.extra ? keyPartsExtra(r.keys).map(p => p.text).join(' ') : '';
  // A lazygit row shows one line, but all of its words stay findable; the ones that moved into its story say so.
  return [
    r.task, r.keys, formatted, r.vscode, r.remember, r.note, r.untested, r.words, r.undo, r.risk && RISK_LABEL[r.risk],
    sheet.groupTitles[r.group], r.server ? 'server lsp' : '', r.lang,
  ].filter(Boolean).join(' ').toLowerCase();
}

/** The only search: null, or the row with the first word that was found in each part of its story. */
export function matchRow(r: Row, words: string[], sheet: Sheet, filters: Filters): Hit | null {
  if (filters.group !== 'all' && r.group !== filters.group && r.group !== sheet.shared) return null;
  if (filters.week && !r.week) return null;
  if (filters.noserver && r.server) return null;
  if (filters.story && !sheet.stories[r.id]) return null;
  if (!words.length) return { row: r, plainWord: '', untestedWord: '', storyOnly: false };
  const hay = haystack(r, sheet);
  const st = sheet.stories[r.id];
  const plain = st ? st.plain.toLowerCase() : '';
  const untested = st?.untested?.toLowerCase() ?? '';
  let plainWord = '', untestedWord = '';
  for (const w of words) {
    if (hay.includes(w)) continue;
    if (plain.includes(w)) { plainWord ||= w; continue; }
    if (untested.includes(w)) { untestedWord ||= w; continue; }
    return null;
  }
  return { row: r, plainWord, untestedWord, storyOnly: !!(plainWord || untestedWord) };
}

export const matchRows = (words: string[], sheet: Sheet, filters: Filters) =>
  sheet.rows.map(r => matchRow(r, words, sheet, filters)).filter(h => h !== null);

export function snippet(text: string, word: string) {
  const at = text.toLowerCase().indexOf(word);
  let from = Math.max(0, at - 40), to = Math.min(text.length, at + word.length + 50);
  if (from > 0) from = text.indexOf(' ', from) + 1 || from;
  if (to < text.length) to = text.lastIndexOf(' ', to) > at ? text.lastIndexOf(' ', to) : to;
  return (from > 0 ? '…' : '') + text.slice(from, to) + (to < text.length ? '…' : '');
}

/** The ranges of `text` to mark, in order and without overlap. */
export function markRanges(text: string, words: string[]): [number, number][] {
  const lower = text.toLowerCase();
  const hits: [number, number][] = [];
  for (const w of words) {
    let at = lower.indexOf(w);
    while (w && at !== -1) { hits.push([at, at + w.length]); at = lower.indexOf(w, at + w.length); }
  }
  let pos = 0;
  return hits.sort((a, b) => a[0] - b[0]).filter(([s, e]) => s >= pos && (pos = e, true));
}
