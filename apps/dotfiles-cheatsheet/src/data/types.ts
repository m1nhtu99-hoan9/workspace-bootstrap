import type { LazygitRow, NvimRow, RawStory, SheetId, Source } from './schema';

export type GroupId = string;

/** The fields any sheet's row may have; the renderer asks for what it shows. */
export type Row = Pick<NvimRow, 'id' | 'task' | 'keys' | 'note' | 'words' | 'mode' | 'server' | 'lang' | 'week' | 'link'>
  & Partial<Pick<NvimRow, 'vscode'>>
  & Partial<Pick<LazygitRow, 'remember' | 'risk' | 'undo' | 'untested' | 'line' | 'view' | 'nvimIds'>>
  & { group: GroupId };

export type Moved = { label: 'Remember' | 'Note' | 'Undo' | 'Untested'; text: string };

export type Story = {
  text: string;
  steps?: RawStory['steps'];
  untested?: string;
  sources: Source[];
  see: string[];
  plain: string;
  moved?: Moved[];
};

export type Groups = [GroupId, string][];

export type Sheet = {
  id: SheetId;
  name: string;
  groups: Groups;
  groupTitles: Record<GroupId, string>;
  rows: Row[];
  stories: Record<string, Story>;
  extra: boolean;
  hint: string;
  sectionPrefix: string;
  weekTitle: string;
  first: string[] | null;
  introHtml?: string;
  introText?: string;
  footer: string[];
  map?: [GroupId, string, string][];
  shared?: GroupId;
  flatKeys?: boolean;
  places?: Record<GroupId, string>;
  summary?: Record<GroupId, string>;
  leftOut?: string;
};
