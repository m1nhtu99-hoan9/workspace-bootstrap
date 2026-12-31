import { SHEETS, SHEET_ORDER } from '../data/index';
import type { SheetId } from '../data/schema';
import type { Groups, Sheet } from '../data/types';

export const isSheetId = (id: unknown): id is SheetId => SHEET_ORDER.includes(id as SheetId);

export const SECTION_TO_SHEET = new Map<string, SheetId>([['grammar', 'nvim']]);
export const STORY_TO_SHEET = new Map<string, SheetId>();
for (const sid of SHEET_ORDER) {
  const s = SHEETS[sid];
  for (const [g] of s.groups.slice(1)) SECTION_TO_SHEET.set(s.sectionPrefix + g, sid);
  for (const id of Object.keys(s.stories)) STORY_TO_SHEET.set(id, sid);
}

export const isSectionOn = (id: string, sheet: SheetId) => !!id && (SECTION_TO_SHEET.get(id) === sheet || id === 'week-panel');

/** What the group filter offers: every section, or on a sheet with a map only its boxes. */
export function groupChoices(sheet: Sheet): Groups {
  return sheet.map ? [sheet.groups[0]!, ...sheet.map.map(([id]): [string, string] => [id, sheet.groupTitles[id]!])] : sheet.groups;
}

/** Where every key has a story, a filter on stories would change nothing. */
export const storyFilterHelps = (sheet: Sheet) => sheet.rows.some(r => !sheet.stories[r.id]);
