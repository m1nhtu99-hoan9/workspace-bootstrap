import type { RawStory, SheetId } from './schema';
import type { Groups, Moved, Row, Sheet, Story } from './types';

const sentences = (t: string) => t.split(/(?<=[.?!])\s+/);
const MOVED = [['remember', 'Remember'], ['note', 'Note'], ['undo', 'Undo'], ['untested', 'Untested']] as const;

function buildStories(raw: Record<string, RawStory>, rows: Row[]): Record<string, Story> {
  const out: Record<string, Story> = {};
  for (const [id, s] of Object.entries(raw)) {
    const plain = [s.text, ...(s.steps ?? []).map(x => x.does)].join(' ').replace(/`/g, '');
    out[id] = { ...s, plain, see: s.see ?? [] };
  }
  // A row that shows one line keeps its other text in its story, where the search still finds it.
  for (const r of rows) {
    if (!r.line) continue;
    // What the row still shows is not moved: it would read twice in one story.
    const shown = new Set(sentences(r.line).filter(Boolean));
    const moved: Moved[] = MOVED.flatMap(([key, label]) => {
      const text = r[key] ? sentences(r[key]).filter(s => !shown.has(s)).join(' ') : '';
      return text ? [{ label, text }] : [];
    });
    if (!moved.length) continue;
    const story = out[r.id];
    const words = moved.map(x => x.text);
    out[r.id] = story
      ? { ...story, plain: [story.plain, ...words].join(' '), moved }
      : { text: '', plain: words.join(' '), sources: [], see: [], moved };
  }
  return out;
}

type Options = Omit<Sheet, 'id' | 'name' | 'groups' | 'groupTitles' | 'rows' | 'stories'>;

export function buildSheet(
  id: SheetId, name: string, groups: Groups, groupTitles: Record<string, string>,
  rawRows: Row[], rawStories: Record<string, RawStory>, opts: Options,
): Sheet {
  const first = opts.first ? new Set(opts.first) : null;
  const rows = first ? rawRows.map(r => ({ ...r, week: first.has(r.id) })) : rawRows;
  return { id, name, groups, groupTitles, rows, stories: buildStories(rawStories, rows), ...opts };
}
