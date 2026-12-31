import type { SheetId } from '../data/schema';

export type Filters = { q: string; group: string; week: boolean; noserver: boolean; story: boolean; section: string };
export type State = { sheet: SheetId; open: string } & Filters;

export type Action =
  | { type: 'hash'; raw: string }
  | { type: 'search'; q: string }
  | { type: 'escapeSearch' }
  | { type: 'filter'; key: 'group'; value: string }
  | { type: 'filter'; key: 'week' | 'noserver' | 'story'; value: boolean }
  | { type: 'clear' }
  | { type: 'unfilter' }
  | { type: 'section'; id: string }
  | { type: 'open'; id: string }
  | { type: 'sheet'; sheet: SheetId; keepQuery?: boolean }
  | { type: 'goTo'; id: string };

export type Reduced = { state: State; push: boolean; notice?: string };

export const EMPTY_FILTERS: Filters = { q: '', group: 'all', week: false, noserver: false, story: false, section: '' };
const FILTER_KEYS = ['q', 'group', 'week', 'noserver', 'story'] as const;
export const hasFilters = (s: Filters) => FILTER_KEYS.some(k => s[k] !== EMPTY_FILTERS[k]);
export const initialState = (): State => ({ sheet: 'nvim', ...EMPTY_FILTERS, open: '' });
