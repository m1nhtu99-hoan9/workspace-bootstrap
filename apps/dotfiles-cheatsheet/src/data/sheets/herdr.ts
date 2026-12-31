import type { ExtraSheetData } from '../schema';
import { dflt, docs, code, ghost, ghostMine, manual, web, REFERENCE } from '../sources';

export const HERDR = {
  hint: 'tab, pane, workspace, sidebar',
  intro: 'A prefix is a key you press first, here ⌃B, so that the next key goes to herdr. Let go of ⌃B before you press the next key. To save presses, use ⌃B w once: then h, j, k and l move between panes as often as you like, until Esc. The mouse works too. The "Remember" lines are memory tricks made up for this page.',

  introSources: [
    docs('keyboard', 'Press the prefix key, default `ctrl+b`, and the next keypress goes to Herdr instead of your terminal.'),
    docs('keyboard', 'Those programs already use most key combinations'),
    docs('keyboard', 'Herdr reserves one key instead of dozens.'),
    docs('keyboard', 'You can click panes, tabs, workspaces, and agents, drag split borders, and use right-click menus without learning a single keybinding.'),
    code('client/shell/input.rs', 'let binding = crate::input::resolve_non_indexed_action( &self.config.keybinds.keybinds, key, KeybindDispatch::Prefix, )'),
  ],

  first: ['workspace-list', 'tab-number', 'split-right', 'tab-new', 'sidebar', 'help'],

  KEYS: [
    { id: 'workspace-list', group: 'around', task: 'Navigate workspaces and panes', keys: '<Ctrl-b> w', origin: 'default',
      note: 'Up and Down choose a workspace. Enter opens it, or a number switches to it. h, j, k and l move between panes without leaving Navigate mode. Esc leaves.',
      remember: 'W for workspace.',
      words: 'project switch navigate picker',
      sources: [dflt('# workspace_picker = "prefix+w"'), dflt('# navigate_pane_left = "h"'), dflt('# navigate_pane_down = "j"'), dflt('# navigate_pane_up = "k"'), dflt('# navigate_pane_right = "l"'), docs('concepts', 'Navigate mode is the persistent workspace navigation surface.')],
      tried: ['nav-arrow-enter', 'nav-digit', 'nav-h', 'nav-l-stays-in-mode', 'nav-esc-leaves'] },

    { id: 'tab-number', group: 'around', task: 'Go to tab 1 to 9', keys: '<Ctrl-b> 1..9', origin: 'default',
      note: '⌘1 asks Ghostty for one of its own tabs, and you have none.',
      remember: 'The same number as ⌘1 for a browser tab, after ⌃B.',
      words: 'switch tab number',
      sources: [dflt('# switch_tab = "prefix+1..9"'), ghost('keybind = super+1=goto_tab:1')],
      tried: ['prefix-1', 'prefix-2'] },

    { id: 'tab-new', group: 'around', task: 'New tab', keys: '<Ctrl-b> c', origin: 'default',
      note: 'herdr asks for a name, and Enter accepts it.',
      remember: 'C for create a tab.',
      words: 'create',
      sources: [dflt('# new_tab = "prefix+c"')],
      tried: ['prefix-c-asks-name'] },

    { id: 'workspace-new', group: 'around', task: 'New workspace', keys: '<Ctrl-b> N', origin: 'default',
      also: ['<Ctrl-b> n'],
      note: 'Use one workspace for each repository or task.',
      remember: 'N for new, with Shift, because plain n already means next tab.',
      words: 'create project',
      sources: [dflt('# new_workspace = "prefix+shift+n"'), dflt('# next_tab = "prefix+n"'), docs('concepts', 'Use one workspace per repo, task, or investigation.')],
      tried: ['prefix-shift-n'] },

    { id: 'goto', group: 'around', task: 'Find a workspace, tab, pane or waiting agent', keys: '<Ctrl-b> g', origin: 'default',
      also: ['b', 'w', 'i', 'd', 'a', '/'],
      note: 'In the list, press b, w, i or d to see only blocked, working, idle or done agents. Press a to see all again, or / to search.',
      remember: 'G for go to, like the g in gd, the Neovim key for go to definition.',
      words: 'navigator search jump agent',
      sources: [dflt('# goto = "prefix+g"'),
        code('client/shell/overlay_input.rs', "KeyCode::Char('b') if modifiers.is_empty() => Some(ClientNavigatorFilter::Blocked),"),
        code('client/shell/overlay_input.rs', "KeyCode::Char('w') if modifiers.is_empty() => Some(ClientNavigatorFilter::Working),"),
        code('client/shell/overlay_input.rs', "KeyCode::Char('i') if modifiers.is_empty() => Some(ClientNavigatorFilter::Idle),"),
        code('client/shell/overlay_input.rs', "KeyCode::Char('d') if modifiers.is_empty() => Some(ClientNavigatorFilter::Done),"),
        code('client/shell/overlay_input.rs', "if code == KeyCode::Char('a') && modifiers.is_empty() {")],
      tried: ['prefix-g', 'goto-b-filters'] },

    { id: 'sidebar', group: 'around', task: 'Hide or show the sidebar', keys: '<Ctrl-b> b', origin: 'default',
      note: 'The sidebar shows the state of every agent, so hide it only when you need the width.',
      remember: 'B for bar, the same letter as Command-B in VS Code.',
      words: 'toggle agents',
      sources: [dflt('# toggle_sidebar = "prefix+b"'), docs('quick-start', 'Across every workspace, the sidebar shows whether each agent is `working`, `blocked`, `done`, or `idle`')],
      tried: ['prefix-b'] },

    { id: 'split-right', group: 'panes', task: 'New pane on the right', keys: '<Ctrl-b> v', origin: 'default',
      remember: 'V as in the Neovim key ⌃W v: both put two views side by side.',
      words: 'split vertical side by side',
      sources: [dflt('# split_vertical = "prefix+v"'), web(REFERENCE, 'Split pane vertically (side by side).'), manual('nvim:windows.txt', 'Like :split, but split vertically.')],
      tried: ['prefix-v'] },

    { id: 'split-down', group: 'panes', task: 'New pane below', keys: '<Ctrl-b> -', origin: 'default',
      note: 'In Neovim, Space - also splits below.',
      remember: 'A minus sign looks like the line between an upper pane and a lower pane.',
      words: 'split horizontal stacked minus',
      sources: [dflt('# split_horizontal = "prefix+minus"'), web(REFERENCE, 'Split pane horizontally (stacked).')],
      tried: ['prefix-minus', 'nav-minus'] },

    { id: 'pane-move', group: 'panes', task: 'Go to the pane on the left', keys: '<Ctrl-b> h', origin: 'default',
      also: ['<Ctrl-b> j', '<Ctrl-b> k', '<Ctrl-b> l'],
      note: 'Navigate mode keeps h, j, k and l active for repeated pane moves. Press ⌃B w to enter, and Esc to leave.',
      remember: 'Neovim uses the same letters: ⌃H moves between Neovim windows, ⌃B h between herdr panes.',
      words: 'focus move right up down hjkl',
      sources: [dflt('# focus_pane_left = "prefix+h"'), dflt('# focus_pane_down = "prefix+j"'), dflt('# focus_pane_up = "prefix+k"'), dflt('# focus_pane_right = "prefix+l"')],
      tried: ['prefix-h', 'prefix-l', 'nav-h', 'nav-l-stays-in-mode'] },

    { id: 'zoom', group: 'panes', task: 'Make this pane fill the tab, or undo that', keys: '<Ctrl-b> z', origin: 'default',
      remember: 'Z for zoom.',
      words: 'fullscreen maximize',
      sources: [dflt('# zoom = "prefix+z"')],
      tried: ['prefix-z', 'nav-z'] },

    { id: 'pane-close', group: 'panes', task: 'Close this pane', keys: '<Ctrl-b> x', origin: 'default',
      note: 'The pane closes at once, with no question first. Look at what runs in it before you press.',
      remember: 'X is the cross that closes a window.',
      words: 'kill remove',
      sources: [dflt('# close_pane = "prefix+x"')],
      tried: ['prefix-x', 'nav-x'] },

    { id: 'help', group: 'session', task: 'See every herdr key', keys: '<Ctrl-b> ?', origin: 'default',
      also: ['/'],
      note: 'The list shows every active key, yours too. Press / to filter it.',
      remember: 'The ? is the question you are asking.',
      words: 'keybindings forget',
      sources: [dflt('# help = "prefix+?"'), docs('keyboard', 'Press `prefix+?` at any time to see every active binding. Press `/` in the keybind help to filter actions and shortcuts')],
      tried: ['prefix-help', 'nav-help'] },

    { id: 'scrollback', group: 'session', task: 'Open the old output of this pane in an editor', keys: '<Ctrl-b> e', origin: 'default',
      note: 'Search a long agent answer with /, as in Neovim. herdr opens the editor your environment names, or vi.',
      remember: 'E for editor.',
      untested: 'Your Ghostty config names vim as the editor, so expect Vim there and not Neovim.',
      words: 'history scroll search log copy',
      sources: [dflt('# edit_scrollback = "prefix+e"'), code('platform/macos.rs', 'eval "${{EDITOR:-vi}}'), ghostMine('env = EDITOR=vim')],
      tried: ['prefix-e-runs-editor'] },

    { id: 'detach', group: 'session', task: 'Leave herdr and keep the agents running', keys: '<Ctrl-b> q', origin: 'default',
      note: 'Run herdr again to come back.',
      remember: 'Q for quit: you quit the view, and the agents stay.',
      words: 'exit close detach',
      sources: [dflt('# detach = "prefix+q"'), docs('quick-start', 'Press `prefix+q` or simply close your terminal window. The Herdr server and every agent keep running. Run `herdr` again to reattach to the same session.')],
      tried: ['prefix-q'] },

    { id: 'send-prefix', group: 'session', task: 'Send a real Control-B to the program', keys: '<Ctrl-b> <Ctrl-b>', origin: 'default',
      note: 'One ⌃B never reaches the program, because herdr keeps it. Neovim uses ⌃B for page up, so press it twice there.',
      remember: 'Twice, because the second one is for the program.',
      words: 'literal page up',
      sources: [docs('persistence-remote', 'Send a literal `ctrl+b` with `ctrl+b ctrl+b`.'), dflt('# prefix = "ctrl+b"'), manual('nvim:scroll.txt', 'Scroll window [count] pages Backwards (upwards) in the buffer.')],
      tried: ['prefix-prefix'] },
  ],

  STORIES: {
    'workspace-list': {
      text: 'Moving two panes to the right with the prefix takes `⌃B l` twice. In Navigate mode you press `⌃B w` once, then `l` `l`. The mode stays open for h, j, k and l, and Esc leaves it. Other keys, such as z or b, do one thing and close it, so for those the short way is `⌃B z` or `⌃B b`.',
      sources: [
        docs('concepts', 'Navigate mode is the persistent workspace navigation surface.'),
        code('client/shell/input.rs', 'self.record_navigate_binding(KeybindMatch::Action(action), true, outcome);'),
        code('client/shell/input.rs', 'if key.code == KeyCode::Esc || crate::config::terminal_key_matches_combo(key, self.config.keybinds.prefix)'),
      ],
      see: ['pane-move'],
    },
    'pane-move': {
      text: 'The letters are older than Vim. Bill Joy wrote vi on an ADM-3A terminal, where arrows were printed on H, J, K and L. The terminal had no other cursor keys, so vi used those letters, and herdr now uses them for panes.',
      sources: [
        web('https://en.wikipedia.org/wiki/Vi_(text_editor)', 'Joy used the Lear Siegler ADM-3A terminal'),
        web('https://en.wikipedia.org/wiki/Vi_(text_editor)', 'keys h,j,k,l served double duty as cursor movement keys and were inscribed with arrows, which is why vi uses them in that way. The ADM-3A had no other cursor keys.'),
        web('https://en.wikipedia.org/wiki/ADM-3A', 'The use of the HJKL keys to move the cursor in the vi editor and in vi\'s descendants originated on the ADM-3A.'),
      ],
      see: ['split-right', 'split-down', 'zoom'],
    },
    'send-prefix': {
      text: 'Why the letter B? herdr\'s prefix works like the one in tmux, an older tool of the same kind, and has the same default key. tmux was first built inside a third such tool, screen, which already used `⌃A`. So tmux took `⌃B` to stay out of the way: do not look for a word behind the B.',
      sources: [
        docs('configuration', 'Herdr has a prefix mode similar to tmux. The default prefix is `ctrl+b`.'),
        web('https://github.com/tmux/tmux/wiki/FAQ', 'The default key is C-b because the prototype of tmux was originally developed inside screen and C-b was chosen not to clash with the screen meta key.'),
        manual('man:screen', 'control-a (abbreviated C-a from now on)'),
      ],
      see: ['help'],
    },
    'detach': {
      text: 'A herdr server runs your programs, and the window only shows them. Closing the window stops nothing, and the next `herdr` brings you back. So a `⌘W` by mistake does not kill your agents.',
      untested: 'Nobody closed your Ghostty window to try it. A test herdr did keep its panes after ⌃B q.',
      sources: [
        docs('concepts', 'By default, Herdr runs as a background server plus one or more attached clients.'),
        docs('quick-start', 'Press `prefix+q` or simply close your terminal window. The Herdr server and every agent keep running.'),
        ghost('keybind = super+w=close_surface'),
      ],
      see: ['pane-close'],
    },
    'goto': {
      text: 'Blocked means that an agent waits for you: it needs input, approval or a decision. Done means that it finished and you have not looked yet. Press `⌃B g` and then `b` to see only the agents that wait.',
      sources: [
        docs('concepts', 'The agent needs input, approval, or a decision.'),
        docs('concepts', 'The agent finished and you have not looked at it yet.'),
        code('client/shell/overlay_input.rs', "KeyCode::Char('b') if modifiers.is_empty() => Some(ClientNavigatorFilter::Blocked),"),
      ],
      see: ['sidebar', 'workspace-list'],
    },
  },
} satisfies ExtraSheetData;
