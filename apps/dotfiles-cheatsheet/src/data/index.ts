import { GHOSTTY } from './sheets/ghostty';
import { HERDR } from './sheets/herdr';
import { LAZYGIT } from './sheets/lazygit';
import { STORIES } from './sheets/nvim-stories';
import { KEYS } from './sheets/nvim';
import { EXTRA_GROUPS, GROUPS, GROUP_TITLE } from './groups';
import { buildSheet } from './build-sheet';
import type { SheetId } from './schema';
import type { Sheet } from './types';

export const SHEETS: Record<SheetId, Sheet> = {
  nvim: buildSheet('nvim', 'Neovim', GROUPS, GROUP_TITLE, KEYS, STORIES, {
    extra: false,
    hint: 'rename, split, ⌘P, ciw, sidebar',
    sectionPrefix: 'h-',
    weekTitle: 'First week: these ten',
    first: null,
    introHtml: 'Your config, Neovim 0.13. Space is the leader key, backslash the local leader. Ctrl is the Control key ⌃ on a Mac. Click a row marked <span class="cue-sample">story</span> to read where its key comes from.',
    footer: [
      'On 28 December 2026 a script looked up every key of this page in the live config and in the help of Neovim 0.13, and found them all. The VS Code keys are the Mac defaults. Nobody pressed them in VS Code.',
      'Each story shows its source and the exact words it rests on. On the same day a script found every one of those quotes in the Neovim 0.13 help or in the config file it names.',
    ],
  }),
  lazygit: buildSheet('lazygit', 'lazygit', [['all', 'All panels'], ...EXTRA_GROUPS.lazygit], Object.fromEntries(EXTRA_GROUPS.lazygit), LAZYGIT.KEYS, LAZYGIT.STORIES, {
    extra: true,
    sectionPrefix: 'h-lazygit-',
    weekTitle: 'First week: these seven',
    first: LAZYGIT.first,
    introText: LAZYGIT.intro,
    hint: LAZYGIT.hint,
    // The boxes of lazygit's screen, with the key that jumps to each. The group filter offers these and nothing else.
    map: [['status', '1', 'Status'], ['files', '2', 'Files'], ['branches', '3', 'Branches'], ['commits', '4', 'Commits'], ['stash', '5', 'Stash'], ['diff', '0', 'Diff / Staging']],
    shared: 'any',
    flatKeys: true,
    places: { recipes: 'Recipes', status: '[1] Status', files: '[2] Files', branches: '[3] Branches', commits: '[4] Commits', stash: '[5] Stash', diff: '[0] Diff / Staging', any: 'Any panel' },
    summary: LAZYGIT.summary,
    leftOut: LAZYGIT.leftOut,
    footer: LAZYGIT.footer,
  }),
  herdr: buildSheet('herdr', 'herdr', [['all', 'All'], ...EXTRA_GROUPS.herdr], Object.fromEntries(EXTRA_GROUPS.herdr), HERDR.KEYS, HERDR.STORIES, {
    extra: true,
    sectionPrefix: 'h-herdr-',
    weekTitle: 'First week: these six',
    first: HERDR.first,
    introText: HERDR.intro,
    hint: HERDR.hint,
    footer: [
      'Every herdr key and fact on this sheet was checked against your herdr config, the herdr 0.9.0 default config, the herdr docs and source, and a throwaway herdr 0.9.0 session.',
      'The "Remember" lines are memory aids made up for this page. Anything not tried on your own keyboard and Ghostty is marked Untested.',
    ],
  }),
  ghostty: buildSheet('ghostty', 'Ghostty', [['all', 'All'], ...EXTRA_GROUPS.ghostty], Object.fromEntries(EXTRA_GROUPS.ghostty), GHOSTTY.KEYS, GHOSTTY.STORIES, {
    extra: true,
    sectionPrefix: 'h-ghostty-',
    weekTitle: 'First week: these five',
    first: GHOSTTY.first,
    introText: GHOSTTY.intro,
    hint: GHOSTTY.hint,
    footer: [
      'Every Ghostty key and fact on this sheet was checked against ghostty-default-keys.txt, your Ghostty config, and the Ghostty 1.4.0 source and docs.',
      'The "Remember" lines are memory aids made up for this page. Anything not tried on your own Ghostty and herdr setup is marked Untested.',
    ],
  }),
};
export const SHEET_ORDER: SheetId[] = ['nvim', 'lazygit', 'herdr', 'ghostty'];
