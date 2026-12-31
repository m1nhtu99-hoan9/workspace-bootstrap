import type { ExtraSheetData } from '../schema';
import { dflt, docs, ghost, manual, web } from '../sources';

export const GHOSTTY = {
  hint: 'paste, close, word, ⌘K',
  intro: '⌘ belongs to the Ghostty window. ⌃B belongs to herdr. Plain keys and other shortcuts go to the program in the pane. A few keys do not follow this rule. Learn the ones below, and open no Ghostty tabs or splits, because herdr does that job.',

  introSources: [
    ghost('keybind = super+t=new_tab'),
    dflt('# prefix = "ctrl+b"'),
    ghost('keybind = alt+arrow_left=esc:b'),
  ],

  first: ['gh-paste', 'gh-line-start', 'gh-new-tab', 'gh-close', 'gh-bigger'],

  KEYS: [
    { id: 'gh-paste', group: 'window', task: 'Paste into the pane', keys: '<Command-v>', origin: 'default',
      note: 'To copy, drag over the text with the mouse: herdr puts it on the clipboard.',
      remember: 'The Mac key, unchanged.',
      untested: 'Pasting through your Ghostty into herdr was not tried here.',
      words: 'clipboard copy',
      sources: [ghost('keybind = super+v=paste_from_clipboard'), docs('quick-start', 'Drag-select text to copy it to your clipboard')] },

    { id: 'gh-bigger', group: 'window', task: 'Bigger text', keys: '<Command-=>', origin: 'default',
      note: '⌘- makes the text smaller, and ⌘0 resets the size.',
      remember: 'The same as zoom in a web browser.',
      words: 'font size zoom',
      sources: [ghost('keybind = super+==increase_font_size:1'), ghost('keybind = super+-=decrease_font_size:1'), ghost('keybind = super+0=reset_font_size')] },

    { id: 'gh-palette', group: 'window', task: 'Search every Ghostty action', keys: '<Command-Shift-p>', origin: 'default',
      note: 'Use it when you forget a Ghostty key.',
      remember: 'The same keys as the command palette in VS Code.',
      words: 'command help',
      sources: [ghost('keybind = super+shift+p=toggle_command_palette')] },

    { id: 'gh-reload', group: 'window', task: 'Read the Ghostty config again', keys: '<Command-Shift-,>', origin: 'default',
      note: '⌘, opens the config file. herdr has its own config, which this key does not read.',
      remember: '⌘, opens Settings in Mac apps, and adding ⇧ reads the settings again.',
      words: 'reload settings',
      sources: [ghost('keybind = super+shift+,=reload_config'), ghost('keybind = super+,=open_config:os_open')] },

    { id: 'gh-line-start', group: 'sends', task: 'Start of the line, and a trap in Neovim', keys: '<Command-Left>', origin: 'default',
      note: 'Ghostty sends ⌃A into the pane, and in Neovim normal mode ⌃A adds 1 to a number: press ^ there. In the same way, ⌘→ sends ⌃E and ⌘⌫ sends ⌃U.',
      remember: 'What arrives is ⌃A, and in Neovim A means add.',
      untested: 'A clean Neovim got the same code and changed "retries = 3" to "retries = 4". Your Ghostty, herdr and Neovim config were not in that test.',
      words: 'home end delete line arrow',
      sources: [ghost('keybind = super+arrow_left=text:\\x01'), ghost('keybind = super+arrow_right=text:\\x05'), ghost('keybind = super+backspace=text:\\x15'),
        manual('nvim:change.txt', 'Add [count] to the number or alphabetic character at or after the cursor.')] },

    { id: 'gh-word-back', group: 'sends', task: 'Back one word, and a second trap in Neovim', keys: '<Option-Left>', origin: 'default',
      note: 'Ghostty sends Esc and then b. While you type in Neovim, Esc ends insert mode before b moves back.',
      remember: 'The b means back, as in Neovim.',
      untested: 'A clean Neovim left insert mode when it got these keys. Your Ghostty, herdr and Neovim config were not in that test.',
      words: 'word arrow escape insert',
      sources: [ghost('keybind = alt+arrow_left=esc:b'), manual('nvim:insert.txt', 'ALT (META) may act like <Esc> if the chord is not mapped.')] },

    { id: 'gh-new-tab', group: 'avoid', task: 'New Ghostty tab (you want a herdr tab)', keys: '<Command-t>', origin: 'default',
      note: 'Press ⌃B c for a herdr tab.',
      remember: '⌘ makes window things, and ⌃B starts herdr commands.',
      words: 'tab',
      sources: [ghost('keybind = super+t=new_tab'), dflt('# new_tab = "prefix+c"')] },

    { id: 'gh-split', group: 'avoid', task: 'Split the Ghostty window (you want a herdr pane)', keys: '<Command-d>', origin: 'default',
      note: '⇧⌘D splits Ghostty downwards. Press ⌃B v for a herdr pane.',
      remember: 'herdr cannot see a Ghostty split, so split in herdr.',
      untested: 'herdr should not list a Ghostty split, or track an agent in it. Nobody tried.',
      words: 'pane split',
      sources: [ghost('keybind = super+d=new_split:right'), ghost('keybind = super+shift+d=new_split:down'), dflt('# split_vertical = "prefix+v"')] },

    { id: 'gh-close', group: 'avoid', task: 'Close the whole Ghostty window', keys: '<Command-w>', origin: 'default',
      note: 'You have no Ghostty tabs or splits, so the whole window closes. To close one pane, press ⌃B x.',
      remember: 'W as in window.',
      untested: 'Your agents should keep running, and herdr should bring them back. Nobody tried it on your Ghostty.',
      words: 'close quit',
      sources: [ghost('keybind = super+w=close_surface'), dflt('# close_pane = "prefix+x"'), docs('quick-start', 'simply close your terminal window. The Herdr server and every agent keep running.')] },

    { id: 'gh-tab-number', group: 'avoid', task: 'Go to a Ghostty tab, and you have none', keys: '<Command-1>', origin: 'default',
      note: 'Press ⌃B 1 for the first herdr tab.',
      remember: 'The same number, with ⌃B before it in place of ⌘.',
      words: 'tab number',
      sources: [ghost('keybind = super+1=goto_tab:1'), dflt('# switch_tab = "prefix+1..9"')] },

    { id: 'gh-find', group: 'avoid', task: 'Search what Ghostty shows on screen', keys: '<Command-f>', origin: 'default',
      note: 'Ghostty opens its own search box. For the old output of a pane, press ⌃B e.',
      remember: 'F finds in the window, and E opens the pane in an editor.',
      untested: 'Ghostty should find only the text that is on the screen now, not the older output of a pane.',
      words: 'find search',
      sources: [ghost('keybind = super+f=start_search'), dflt('# edit_scrollback = "prefix+e"')] },

    { id: 'gh-clear', group: 'avoid', task: 'Clear the Ghostty screen (no effect on a pane)', keys: '<Command-k>', origin: 'default',
      note: 'Ghostty does not clear a full-screen program, and lets the key through to that program.',
      remember: 'K clears a plain Ghostty shell, and herdr is not a plain shell.',
      untested: 'herdr is a full-screen program, so expect no clear. Nobody pressed it.',
      words: 'clear reset',
      sources: [ghost('keybind = super+k=clear_screen'),
        web('https://github.com/ghostty-org/ghostty/blob/v1.4.0/src/Surface.zig', 'If the currently active screen is on the // alternate screen then clear screen does nothing so we want to // return false so the keybind can be unconsumed.')] },
  ],

  STORIES: {
    'gh-paste': {
      text: 'herdr takes the mouse, so links work differently. Control-click opens a link in a pane. For Command-click, hold Shift as well.',
      sources: [docs('quick-start', 'On macOS, use Ctrl-click for Herdr-handled pane links while mouse capture is enabled; Cmd-click is only available through the terminal-native bypass path, such as Shift-Cmd-click')],
      untested: 'Nobody clicked a link in your setup.',
      see: ['gh-palette'],
    },
    'gh-line-start': {
      text: 'In your shell `⌘←` does go to the start of the line. Ghostty sends `⌃A`, and zsh gives `⌃A` that meaning in its Emacs keys, which Oh My Zsh turns on. So the same key does the right thing in the shell and a surprising thing in Neovim.',
      sources: [
        ghost('keybind = super+arrow_left=text:\\x01'),
        manual('man:zshzle', 'beginning-of-line (^A) (unbound) (unbound)'),
        web('https://github.com/ohmyzsh/ohmyzsh/blob/master/lib/key-bindings.zsh', 'bindkey -e'),
      ],
      see: ['gh-word-back'],
    },
  },
} satisfies ExtraSheetData;
