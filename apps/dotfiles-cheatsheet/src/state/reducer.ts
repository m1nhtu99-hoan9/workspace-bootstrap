import { SHEETS } from '../data/index';
import type { SheetId } from '../data/schema';
import { groupChoices, isSectionOn, isSheetId, STORY_TO_SHEET, storyFilterHelps } from './lookup';
import { matchRow, matchRows, wordsOf } from './search';
import { EMPTY_FILTERS, type Action, type Reduced, type State } from './types';
import { stateFromHash } from './url';

export function normalize(s: State): State {
  const sheetId = isSheetId(s.sheet) ? s.sheet : 'nvim', sheet = SHEETS[sheetId];
  const next: State = {
    sheet: sheetId, q: s.q || '',
    group: groupChoices(sheet).some(x => x[0] === s.group) ? s.group : 'all',
    week: !!s.week, noserver: !sheet.extra && !!s.noserver, story: !!s.story && storyFilterHelps(sheet),
    open: STORY_TO_SHEET.get(s.open) === sheetId ? s.open : '',
    section: isSectionOn(s.section, sheetId) ? s.section : '',
  };
  if (next.open && !matchRow(sheet.rows.find(r => r.id === next.open)!, wordsOf(next.q), sheet, next)) next.open = '';
  return next;
}

/** Every action, the state after it, and whether Back can undo it. */
export function reduce(prev: State, action: Action): Reduced {
  switch (action.type) {
    case 'hash': return { state: stateFromHash(action.raw, prev.sheet), push: false };
    case 'search': return { state: { ...prev, q: action.q, section: '' }, push: false };
    case 'escapeSearch': return prev.q ? { state: { ...prev, q: '', section: '' }, push: true } : { state: prev, push: false };
    case 'filter': {
      const { key, value } = action;
      return { state: { ...prev, [key]: value, section: '' }, push: true };
    }
    case 'clear': return { state: { ...prev, ...EMPTY_FILTERS }, push: true };
    case 'unfilter': return { state: { ...prev, ...EMPTY_FILTERS, q: prev.q }, push: true };
    case 'section': return { state: { ...prev, section: action.id }, push: true };
    case 'open': return { state: { ...prev, open: action.id, section: action.id ? '' : prev.section }, push: false };
    case 'sheet': {
      if (!SHEETS[action.sheet] || action.sheet === prev.sheet) return { state: prev, push: false };
      const q = action.keepQuery === false ? '' : prev.q;
      return {
        state: { ...prev, sheet: action.sheet, q, group: 'all', open: '', section: '',
          week: q ? false : prev.week, story: q ? false : prev.story },
        push: true,
      };
    }
    case 'goTo': {
      const sheet = SHEETS[prev.sheet], r = sheet.rows.find(x => x.id === action.id);
      if (!r) return { state: prev, push: false };
      const hidden = !matchRow(r, wordsOf(prev.q), sheet, prev);
      const next = hidden ? { ...prev, ...EMPTY_FILTERS } : { ...prev, section: '' };
      if (sheet.stories[action.id]) next.open = action.id;
      return { state: next, push: hidden, notice: hidden ? `The search and filters were cleared to show “${r.task}”` : '' };
    }
    default: return { state: prev, push: false };
  }
}

/** The rows that a click on this tab would show. For the open tab: all its matches, without its filters. */
export function sheetHits(state: State, sid: SheetId, words: string[]) {
  const target = sid === state.sheet ? { ...state, ...EMPTY_FILTERS } : normalize(reduce(state, { type: 'sheet', sheet: sid }).state);
  return matchRows(words, SHEETS[sid], target);
}
