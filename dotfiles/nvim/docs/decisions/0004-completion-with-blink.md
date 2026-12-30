# 0004: Completion while I type with blink.cmp

- Status: Accepted, 2026-12-28
- Scope: the completion menu in Insert mode and on the command line, in `lua/plugins/blink-cmp.lua` and `lua/themes/palette.lua`

## Decision

Use [`blink.cmp`](https://github.com/saghen/blink.cmp/tree/v1.10.2), release line 1.x, set up as [LazyVim](https://github.com/LazyVim/LazyVim/blob/ee68b782f4fd480280fa45961088bac96b3b3b33/lua/lazyvim/plugins/extras/coding/blink.lua) does where that is cheap:

- To accept the selected item, I press `<Enter>` or `<Ctrl-y>`. To move, I press `<Ctrl-n>` and `<Ctrl-p>`, and `<Ctrl-e>` closes the menu. LazyVim uses the same keys ([ADR 0001](0001-selection-keys-follow-lazyvim.md) says why I follow it), and `<Enter>` is also what VSCode does.
- Suggestions come from language servers, file paths and words in open buffers. Markdown and plain text get only file paths, and commit messages get nothing, so prose stays quiet. There is no snippet collection.
- The documentation of the selected item opens after 200 ms. Signature help opens when I type `(` or `,`.
- The plugin is pinned with `version = '1.*'`, the release line that comes with a prebuilt fuzzy matcher, and cloned from the `v1` branch. Version 2 is not released and changes options.
- The plugin loads at the first key in Insert mode or on the command line, so start time does not change. A failed download of the matcher gives one short line and no `Press ENTER` prompt.

## Context

In VSCode and Cursor the menu appears while I type, and `<Enter>` or `<Tab>` takes the suggestion. The three language servers in `lsp/` can already answer completion requests, but Neovim shows nothing until I ask for it with `<Ctrl-x><Ctrl-o>`. I wanted the VSCode habit back, with keys that guides and help pages use.

Two things in this config shape the choice. macOS takes Ctrl+Space, the key that every source below uses to open the menu by hand, and `<Enter>`, `<Ctrl-Space>` and `<Backspace>` already select syntax in Normal and Visual mode. Plugins also install in a second Neovim without a window, so that typing never waits for a download ([the investigation](../investigations/2026-12-27-neovim-stopped-me-from-typing.md)). A completion plugin must not break either rule.

## How the sources do it

I read each config at the commit in its link, on 2026-12-28.

| Source | Accept key | Menu key | Sources | Snippets | Documentation window | Version pin | How servers learn about blink |
|---|---|---|---|---|---|---|---|
| [Neovim from Scratch, part 6](https://github.com/jakobwesthoff/nvim-from-scratch/blob/80fe51bd48f11eddac764d1bbded984733471198/lua/plugins/blink-cmp.lua) (the same file on [main](https://github.com/jakobwesthoff/nvim-from-scratch/blob/8e8c2583a51700274d09446a275e170d182628f0/lua/plugins/blink-cmp.lua)) | `<Ctrl-y>`, plus `<Ctrl-z>` for his keyboard | `<Ctrl-Space>` | server, path, snippets, buffer, emoji, SQL | `friendly-snippets` | opens by itself | `1.*` | [calls `get_lsp_capabilities`](https://github.com/jakobwesthoff/nvim-from-scratch/blob/80fe51bd48f11eddac764d1bbded984733471198/lua/plugins/lsp.lua#L192-L193) and passes the result to Mason's servers |
| [LazyVim](https://github.com/LazyVim/LazyVim/blob/ee68b782f4fd480280fa45961088bac96b3b3b33/lua/lazyvim/plugins/extras/coding/blink.lua#L102-L105), [its default](https://github.com/LazyVim/LazyVim/blob/ee68b782f4fd480280fa45961088bac96b3b3b33/lua/lazyvim/config/init.lua#L433-L436) | `<Enter>`, `<Ctrl-y>` | `<Ctrl-Space>` | server, path, snippets, buffer | `friendly-snippets` | after 200 ms | `*` | nothing in the config; blink's own plugin file does it |
| [kickstart.nvim](https://github.com/nvim-lua/kickstart.nvim/blob/33f589f6116566c8d520f34a5528331f51134a4f/init.lua#L875-L934) | `<Ctrl-y>` | `<Ctrl-Space>` | server, path, snippets | LuaSnip | only on `<Ctrl-Space>` | `1.*`, and the Lua matcher, so nothing to download | nothing in the config |
| [adibhanna](https://github.com/adibhanna/nvim/blob/1655660b1e58c7016634848f324f5afc1d31b44e/lua/plugins/coding.lua#L7-L68) | `<Ctrl-y>` | `<Ctrl-Space>` | LazyDev, server, path, buffer, snippets | built-in | after 500 ms | `*`, locked at [v1.10.2](https://github.com/adibhanna/nvim/blob/1655660b1e58c7016634848f324f5afc1d31b44e/lazy-lock.json#L4) | nothing in the config |
| [craftzdog](https://github.com/craftzdog/dotfiles-public/blob/ed7cb3975f471ee505f1a5126d72fbba062df84d/dot_config/nvim/lua/craftzdog/plugins/editor.lua#L1-L64), the devas.life article | `<Enter>`; his `<Ctrl-y>` line is written `c-y`, which is not a key name | `<Ctrl-Space>` | blink's default four | built-in | after 200 ms | [`^1`](https://github.com/craftzdog/dotfiles-public/blob/ed7cb3975f471ee505f1a5126d72fbba062df84d/dot_config/nvim/lua/craftzdog/plugins/init.lua#L21) | [calls `get_lsp_capabilities`](https://github.com/craftzdog/dotfiles-public/blob/ed7cb3975f471ee505f1a5126d72fbba062df84d/dot_config/nvim/lua/craftzdog/plugins/lsp.lua#L24-L33) |
| Sylvan Franklin, "Rewriting my config so it's super based" | `<Ctrl-y>` in [part 1](https://github.com/sylvanfranklin/.config/blob/12fb572a2768bd0557e7beddf71871d8e5d9ce96/nvim/init.lua#L28-L36); [today](https://github.com/sylvanfranklin/.config/blob/8b7dfa1ac67956f6ff035106adeff48d104ff46b/nvim/init.lua#L286-L321) `<Enter>` | none in part 1; today `<Ctrl-Space>` | server only | his own snippet files today | Neovim's `popup` | no blink | no blink: Neovim's own completion |
| **This config** | `<Enter>`, `<Ctrl-y>` | `<Ctrl-Space>`, which macOS takes | server, path, buffer; only path in prose, nothing in commit messages | none | after 200 ms | `1.*`, branch `v1` | blink's own plugin file |

The video author does not use blink at all. His channel is Vimothee, and his repository is [sylvanfranklin/.config](https://github.com/sylvanfranklin/.config). I matched the video to commit `12fb572` by its date, its 53 lines and its plugin list. In part 2 the completion code is gone and he triggers it by hand, on purpose, "to memorize the APIs better". So he is the source for the no-plugin option below, not for blink.

## Where they disagree, and what I follow

- **Accept key.** LazyVim and craftzdog accept with `<Enter>`. Jakob, kickstart and adibhanna keep blink's `<Ctrl-y>`. I follow LazyVim: [ADR 0001](0001-selection-keys-follow-lazyvim.md) says I take the LazyVim key when there is one, and `<Enter>` is my VSCode habit. LazyVim also keeps `<Ctrl-y>`, so both work.
- **Version pin.** LazyVim and adibhanna write `*`, the others write `1.*`. In `lazy.nvim`, `*` means the latest stable release. Jakob says in the video that `*` builds the development version; that is not what the `lazy.nvim` documentation says. Today `*` and `1.*` both give v1.10.2. When 2.0 is tagged, `*` moves to it. Version 2 needs Neovim 0.12, a second plugin (`blink.lib`) and changed options (the upgrade guide, `UPGRADE.md` in [the main branch at commit 450825b](https://github.com/saghen/blink.cmp/tree/450825b13c2a0053ce045c7401593e55343aa8db)). So I pin `1.*` and move on purpose. I also set `branch = 'v1'`, which none of the sources do. On a slow network the checkout of the tag can fail after the clone, and then the folder stays on the branch it cloned. On `main`, which is version 2, the next `:` stopped with `blink.cmp v2 requires "saghen/blink.lib"`.
- **Snippets.** Most sources add `friendly-snippets` or LuaSnip. I add none. The `snippets` source without a collection offers nothing, and servers still send their own snippets: in Lua, `if y then` and `<Enter>` gave `then … end`.
- **Documentation window.** Four of the five blink configs open it by themselves, as VSCode does. I take LazyVim's 200 ms.
- **How servers learn about blink.** Jakob and craftzdog pass blink's capabilities to each server by hand. On Neovim 0.11 and later, blink's [own plugin file](https://github.com/saghen/blink.cmp/blob/78336bc89ee5365633bcf754d93df01678b5c08f/plugin/blink-cmp.lua) sets them for every server when it loads. Jakob's transcript says Neovim does not support these features without blink. On 0.13 that is mostly no longer true: Neovim's own capabilities differ from blink's in five fields (see "What I assumed"). So `lua/config/lsp.lua` stays as it is.
- **Extra sources.** Jakob adds emoji and SQL, adibhanna LazyDev. I have no SQL or emoji need today. Conjure can offer completion from a running nREPL through blink's built-in `omni` source. Still, `clojure-lsp` already gives the names in my files. I have also not tested whether that call makes typing wait for the nREPL server.

## The accept key is a matter of taste

No test can tell which key my fingers prefer. The default is `<Enter>`, and each alternative is one line in `lua/plugins/blink-cmp.lua`:

| I want | Replace the `keymap` line with |
|---|---|
| `<Enter>` accepts (today) | `keymap = { preset = 'enter', ['<C-y>'] = { 'select_and_accept' } },` |
| `<Tab>` accepts, as in VSCode | `keymap = { preset = 'super-tab' },` |
| Only `<Ctrl-y>` accepts, as in Neovim's own menu | `keymap = { preset = 'default' },` |
| `<Enter>` accepts only after I move to an item | keep the `keymap` line, add `list = { selection = { preselect = false } },` inside `completion` |

The last row matters because of one case I hit while testing. The first item is selected as soon as the menu opens. If I type a word that is already complete, such as `text`, and press `<Enter>`, blink accepts `text` and the line does not break. The second `<Enter>` makes the new line. VSCode behaves the same way.

## Without a plugin

Neovim 0.13 has two kinds of completion of its own, and the video author lives with them:

- [`vim.lsp.completion.enable(… { autotrigger = true })`](https://github.com/neovim/neovim/blob/v0.13.0/runtime/doc/lsp.txt) opens the menu with server items, but only after a character the server names, such as `.`. To open it on every key, the help page suggests changing the server's trigger characters, which the author does for one server.
- [`'autocomplete'`](https://github.com/neovim/neovim/blob/v0.13.0/runtime/doc/options.txt) opens the menu on every key, from the sources in `'complete'`, with a time limit so that slow sources do not block typing.

| | Neovim only | blink.cmp |
|---|---|---|
| Install, download, update | nothing | one plugin and a 1.9 MB matcher |
| Menu while typing | yes, with about ten lines of setup | yes |
| Accept key | `<Ctrl-y>`; `<Enter>` needs my own mapping | a preset, one line |
| Typos (`fromat` finds `format`) | no; `fuzzy` in `'completeopt'` needs the letters in order | yes, by its documentation; I did not try it |
| Documentation window | `popup` in `'completeopt'` | yes, with its own delay |
| Signature help | `<Ctrl-s>` by hand | opens on `(` and `,` |
| Command line | `'wildmenu'` | blink's menu, plus ghost text |

I read the Neovim side in the help pages of 0.13.0 and did not try it. blink gives more for one plugin. The plain option is the way back if blink ever gets in my way, and the cost of that move is about ten lines.

## How the download works

The fuzzy matcher is a small library written in Rust. blink downloads it from the release on GitHub the first time it starts, so nobody needs Rust on the machine. Without it, blink falls back to a slower matcher written in Lua.

```mermaid
---
title: Adding blink.cmp, from the first start to the first menu
---
sequenceDiagram
    participant E as Editing Neovim
    participant I as Installer Neovim (no window)
    participant G as GitHub
    E->>I: start it, because blink.cmp is missing
    Note over E: typing continues
    I->>G: clone branch v1, check out tag v1.10.2
    I-->>E: exit code 0, "Restart Neovim to use them"
    Note over E: I restart, then press i
    E->>G: download the matcher for macOS arm64
    G-->>E: library and checksum, or an error
    E->>E: start blink with the Rust or the Lua matcher
```

Not shown: a plugin update with `U` in `:Lazy`, which downloads the matcher of the new version at the next start.

The installer never loads blink, because blink loads at the first key in Insert mode. So the download runs in the editing Neovim, in the background. When it fails, blink's own warnings are two long lines, and in my test Neovim stopped at `Press ENTER` until I pressed it. So the function `setup()` in `lua/plugins/blink-cmp.lua` checks the download first and shows one line:

```
blink.cmp: the fast matcher did not download, so completion is slower. Restart Neovim to try again.
```

Completion still works after that line, with the Lua matcher.

## What I assumed

If completion breaks, or an agent has to search for a cause, start with this table. Each row was true on 2026-12-28, unless it says otherwise.

| Assumption | How I know | How to check again | If it is wrong |
|---|---|---|---|
| Release 1.x stays the stable line; 2.0 is not tagged | read: the tags of blink.cmp end at v1.10.2 (2026-04-04); `main` warns about breaking changes | `git ls-remote --tags https://github.com/saghen/blink.cmp` | read the upgrade guide, then move to `2.*` on purpose |
| `setup()` may call two inner modules of blink: `blink.cmp.config` and `blink.cmp.fuzzy.download` | read in v1.10.2; version 2 adds a public `download()` | after an update, start Neovim without network and look for the one-line message | delete `setup` and `config = setup`; blink then shows its own warnings |
| It does not matter much which capabilities a server gets | observed: Neovim 0.13 and blink differ only in `commitCharactersSupport`, `preselectSupport`, `insertTextMode` and the resolve list | `:lua =vim.lsp.get_clients()[1].capabilities.textDocument.completion` | load blink before the servers, or set the capabilities in `lua/config/lsp.lua` |
| A server that starts before the first Insert key gets Neovim's capabilities, not blink's | observed: `clojure_lsp` had `commitCharactersSupport = true`, `lua_ls` and `terraformls` had `false` | the same command, once before and once after pressing `i` | as in the row above |
| Clojure gets no `()` after a function name | read: Clojure is on blink's list of languages without auto brackets; observed: accepting `greet` gave `(greet` | accept a function in a `.clj` file | add `clojure` to `completion.accept.auto_brackets.blocked_filetypes` |
| The Snacks picker and Oil get no menu | observed: no menu in either; read: blink turns itself off in `prompt` buffers, which the picker input is | type in `<Space><Space>`, and rename a file after `-` | set `enabled` in the options to skip those file types |
| A failed checkout of the tag leaves working 1.x code | read: tag v1.10.2 is on the `v1` branch, and that branch has the same options; observed: a clone of `v1` whose checkout timed out was on `v1` | `git -C ~/.local/share/nvim/lazy/blink.cmp rev-parse --abbrev-ref HEAD` gives `v1` | remove `branch`, and fix a broken folder with `I` in `:Lazy` |
| My themes need only two new colours | measured in Celestial, Mayukai and Velvet | `tools/check.py --only nvim`, which has rows for the `BlinkCmp` groups | add the failing group to `palette.lua` |

## Consequences

- **`<Enter>` in Insert mode accepts while the menu is open.** With the menu closed, or after `<Ctrl-e>`, it makes a new line, as before. In Normal and Visual mode `<Enter>` still selects syntax.
- **`<Ctrl-Space>` does nothing on my Mac yet**, as in [ADR 0001](0001-selection-keys-follow-lazyvim.md). I rarely need it, because the menu and the documentation window both open by themselves.
- **Undo.** In Lua, the first `u` removes the accepted text and the second removes what I typed. When the item is a snippet, as terraform-ls sends, one `u` removes both, because blink leaves undo to the snippet engine.
- **Signature help opens on `(` and `,`, not right after I accept a function.** To open it at any time, press `<Ctrl-k>`.
- **The command line has blink's menu.** After `:`, `<Tab>` opens it, and faint ghost text shows the rest of the first match. Search with `/` works as before.
- **Two colour groups changed in my themes.** Kanagawa gave the menu border the colour of a search match, and the line in the documentation window the brightest text colour. Both now use the window border colour. Plain Kanagawa keeps its author's colours: a blue menu, and the bright line.
- **A slow network can leave the plugin half installed.** GitHub was slow during my tests. Twice the installer stopped at its 120 s limit: once in the checkout of the tag, once while the clone fetched the files. Both times the message named `blink.cmp` and the log. The second time the folder had no files, `:Lazy` listed blink as "Not Installed", and `I` in `:Lazy` installed it in 4 s once the network was back. Typing was never blocked.
- Start time did not change: 38.9 ms before and 38.5 ms after, median of 10 starts each. Loading blink costs 9 ms once, at the first Insert key.

## How it was checked

In Neovim 0.13.0 on macOS arm64, without Rust, in a real terminal with key presses and captures of the screen:

- I tested the menu with server items in Lua, Clojure and Terraform, and accept, close, next and previous. I also tested the documentation window, signature help, Markdown, plain text and `<Enter>` with no item chosen.
- Beyond the menu itself, I tested the command line, search, the Snacks picker, an Oil rename, undo, and the Normal and Visual mode keys of ADR 0001.
- For the install, I tested the first start with the plugin missing, two installs that GitHub made fail, the recovery with `I`, a failed download through a proxy on a closed port, and a good download. I also measured start time, and looked at the menu and the documentation window in all four themes.
- I only read the other configs, blink's documentation, the version 2 upgrade guide and Neovim's own completion.
- I did not test a plugin update that downloads a new matcher, a slow network that hangs instead of failing, or the `omni` source with Conjure.

## How to undo it

Delete `lua/plugins/blink-cmp.lua`, the two `BlinkCmp` lines in `lua/themes/palette.lua` and the `blink.cmp` line in `lazy-lock.json`, then run `:Lazy clean`. Nothing else depends on blink, so this takes a minute.

For Neovim's own completion instead, add the ten lines from [`:help lsp-completion`](https://github.com/neovim/neovim/blob/v0.13.0/runtime/doc/lsp.txt) to `lua/config/lsp.lua`.

## Revisit when

- blink.cmp tags 2.0. Read the upgrade guide and drop `setup()` in favour of the public `download()`.
- I press `<Enter>` twice more often than I accept with it. Then try `preselect = false` or `<Tab>`.
- I want snippets of my own. Then add a collection and put `snippets` back into `sources.default`.
- I use Conjure every day. Then test the `omni` source for Clojure.
