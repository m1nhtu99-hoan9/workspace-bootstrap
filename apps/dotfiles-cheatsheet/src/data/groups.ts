import type { Groups } from './types';

export const EXTRA_GROUPS: Record<'lazygit' | 'herdr' | 'ghostty', Groups> = {
  lazygit: [['recipes', 'Recipes'], ['status', 'Status'], ['files', 'Files'], ['branches', 'Branches'], ['commits', 'Commits'],
    ['stash', 'Stash'], ['diff', 'Diff and staging'], ['any', 'Any panel']],
  herdr: [['around', 'Get around'], ['panes', 'Panes'], ['session', 'Help, output and leaving']],
  ghostty: [['window', 'The window'], ['sends', 'Mac keys that Ghostty translates'], ['avoid', 'Keys to leave alone']],
};

export const GROUPS: Groups = [
  ['all', 'All'], ['move', 'Move'], ['edit', 'Edit'], ['find', 'Find'], ['code', 'Code'],
  ['git', 'Git'], ['windows', 'Windows'], ['files', 'Files'],
];
export const GROUP_TITLE: Record<string, string> = {
  move: 'Move around', edit: 'Edit and select', find: 'Find files, text and keys',
  code: 'Code: language server, completion, Clojure', git: 'Git: changes, history and lazygit',
  windows: 'Open files, windows and splits', files: 'Files and sessions',
};
