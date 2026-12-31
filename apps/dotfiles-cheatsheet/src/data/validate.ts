import { z } from 'zod';
import { GRAMMAR } from './grammar';
import { SHEETS, SHEET_ORDER } from './index';
import { ExtraSheetSchema, GrammarSchema, LazygitSheetSchema, NvimRowSchema, StorySchema } from './schema';
import { GHOSTTY } from './sheets/ghostty';
import { HERDR } from './sheets/herdr';
import { LAZYGIT } from './sheets/lazygit';
import { STORIES } from './sheets/nvim-stories';
import { KEYS } from './sheets/nvim';
import type { Sheet } from './types';

/** Everything the old page showed in its error banner. A bad row now stops the build. */
export function validateData(): string[] {
  const shapes: [string, z.ZodType, unknown][] = [
    ['nvim rows', z.array(NvimRowSchema), KEYS],
    ['nvim stories', z.record(z.string(), StorySchema), STORIES],
    ['grammar', GrammarSchema, GRAMMAR],
    ['lazygit', LazygitSheetSchema, LAZYGIT],
    ['herdr', ExtraSheetSchema, HERDR],
    ['ghostty', ExtraSheetSchema, GHOSTTY],
  ];
  const problems = shapes.flatMap(([name, schema, value]) => {
    const r = schema.safeParse(value);
    return r.success ? [] : r.error.issues.map(i => `${name}.${i.path.join('.')}: ${i.message}`);
  });
  const nvimIds = new Set(SHEETS.nvim.rows.map(r => r.id));
  const storyIds = new Set<string>();
  for (const sid of SHEET_ORDER) {
    for (const p of crossRefs(SHEETS[sid], nvimIds)) problems.push(`[${sid}] ${p}`);
    for (const id of Object.keys(SHEETS[sid].stories)) {
      if (storyIds.has(id)) problems.push(`[${sid}] story "${id}" is also on an earlier sheet`);
      storyIds.add(id);
    }
  }
  return problems;
}

export function crossRefs(sheet: Sheet, nvimIds: Set<string>): string[] {
  const problems: string[] = [];
  const ids = new Set<string>();
  const groups = new Set(sheet.groups.slice(1).map(g => g[0]));
  for (const r of sheet.rows) {
    const where = `row "${r.id}"`;
    if (ids.has(r.id)) problems.push(`${where} uses an id that an earlier row has`);
    ids.add(r.id);
    if (!groups.has(r.group)) problems.push(`${where} has an unknown group "${r.group}"`);
    if (r.link && !r.note?.includes(r.link.text)) problems.push(`${where}: link text "${r.link.text}" is not in its note`);
    if (r.risk && !r.undo) problems.push(`${where} is risky and says no undo`);
    for (const id of r.nvimIds ?? []) if (!nvimIds.has(id)) problems.push(`${where} names unknown Neovim row "${id}"`);
  }
  for (const [id, story] of Object.entries(sheet.stories)) {
    if (!ids.has(id)) problems.push(`story "${id}" has no row with that id`);
    for (const other of story.see) if (!ids.has(other) || other === id) problems.push(`story "${id}" links to unknown row "${other}"`);
  }
  for (const id of sheet.first ?? []) if (!ids.has(id)) problems.push(`first week names unknown row "${id}"`);
  return problems;
}
