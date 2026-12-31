import { z } from 'zod';

const text = z.string().min(1);

export const SOURCE_KINDS = [
  'help', 'config', 'check', 'herdrConfig', 'herdrDocs', 'ghosttyKeys', 'manual', 'web', 'run', 'lazygitKeys', 'lazygitConfig',
] as const;
export const SourceSchema = z.strictObject({ kind: z.enum(SOURCE_KINDS), ref: text, quote: text });

const base = { id: z.string().regex(/^[a-z0-9]+(?:-[a-z0-9]+)*$/, 'id must be kebab-case'), task: text, keys: text, note: text.optional(), words: text.optional() };
export const SheetIdSchema = z.enum(['nvim', 'lazygit', 'herdr', 'ghostty']);

export const NvimRowSchema = z.strictObject({
  ...base,
  group: z.enum(['move', 'edit', 'find', 'code', 'git', 'windows', 'files']),
  mode: z.enum(['n', 'i', 'x', 'o']).optional(),
  vscode: z.string(),
  server: z.boolean().optional(),
  lang: z.literal('clojure').optional(),
  week: z.boolean().optional(),
  check: z.array(text).optional(),
  link: z.strictObject({ sheet: SheetIdSchema, text }).optional(),
});

export const LazygitRowSchema = z.strictObject({
  ...base,
  group: z.enum(['recipes', 'status', 'files', 'branches', 'commits', 'stash', 'diff', 'any']),
  view: text.optional(),
  remember: text,
  risk: z.enum(['rewrites', 'discards']).optional(),
  undo: text.optional(),
  untested: text.optional(),
  binds: z.array(z.string()),
  menu: z.array(z.string()).optional(),
  nvimIds: z.array(z.string()).optional(),
  line: text.optional(),
});

export const ExtraRowSchema = z.strictObject({
  ...base,
  group: z.enum(['around', 'panes', 'session', 'window', 'sends', 'avoid']),
  origin: z.literal('default'),
  remember: text,
  also: z.array(z.string()).optional(),
  untested: text.optional(),
  sources: z.array(SourceSchema).min(1),
  tried: z.array(z.string()).optional(),
});

export const StorySchema = z.strictObject({
  text,
  steps: z.array(z.strictObject({ panel: text, keys: text, does: text })).optional(),
  untested: text.optional(),
  sources: z.array(SourceSchema).min(1),
  see: z.array(z.string()).optional(),
});

const word = z.strictObject({ key: text, say: text });
export const GrammarSchema = z.strictObject({ verbs: z.array(word).min(1), objects: z.array(word).min(1) });

const extraSheet = {
  hint: text,
  intro: text,
  first: z.array(z.string()),
  STORIES: z.record(z.string(), StorySchema),
};
export const ExtraSheetSchema = z.strictObject({ ...extraSheet, introSources: z.array(SourceSchema), KEYS: z.array(ExtraRowSchema) });
export const LazygitSheetSchema = z.strictObject({
  ...extraSheet,
  leftOut: text,
  footer: z.array(text),
  summary: z.record(z.string(), text),
  KEYS: z.array(LazygitRowSchema),
});

export type SheetId = z.infer<typeof SheetIdSchema>;
export type Source = z.infer<typeof SourceSchema>;
export type NvimRow = z.infer<typeof NvimRowSchema>;
export type LazygitRow = z.infer<typeof LazygitRowSchema>;
export type ExtraRow = z.infer<typeof ExtraRowSchema>;
export type RawStory = z.infer<typeof StorySchema>;
export type Grammar = z.infer<typeof GrammarSchema>;
export type ExtraSheetData = z.infer<typeof ExtraSheetSchema>;
export type LazygitSheetData = z.infer<typeof LazygitSheetSchema>;
