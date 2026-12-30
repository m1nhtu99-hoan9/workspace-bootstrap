# 0001: Selection keys follow LazyVim

- Status: Accepted, 2026-12-26
- Scope: the keys that grow and shrink a selection by syntax, in `lua/plugins/nvim-treesitter.lua`

## Decision

`<Ctrl-Space>` selects the piece of syntax under the cursor, and each further press grows the selection to the next larger piece. `<Backspace>` shrinks it. These are the keys of [LazyVim](https://github.com/LazyVim/LazyVim/blob/83468be35062d06896c233d90d2f1c1cd24d84f3/lua/lazyvim/plugins/editor.lua#L43-L52).

`<Enter>` stays as a second key for `<Ctrl-Space>`, because macOS can take Ctrl+Space before Neovim sees it.

When I have to choose a key in the future and LazyVim already has one for the same job, I take the LazyVim key.

## Context

Treesitter keeps a syntax tree of each file. Growing a selection moves to the parent in that tree, so the same two keys work in every language with a parser. With the cursor on `price` in this Clojure form:

```clojure
(reduce + (map #(* rate (:price %)) paid))
```

each press selects `price`, `:price`, `(:price %)`, `#(* rate (:price %))`, `(map … paid)` and then the whole form. With the cursor on `name` in the Terraform line `Name = upper(var.name)`, each press selects `name`, `.name`, `var.name`, `upper(var.name)` and then the whole line.

Neovim 0.12 has this built in as [`an` and `in`](https://github.com/neovim/neovim/blob/5885a30e1e1225349079e7a1c4a3848aa8e43e42/runtime/doc/treesitter.txt#L610-L624) in Visual mode. My keys are only aliases for these two.

There is no standard key. I looked at three groups on 2026-12-26:

- **LazyVim** uses `<Ctrl-Space>` and `<Backspace>`.
- **Public configs:** in a sample of 11, two use `<Enter>` and `<Backspace>`: [icholy](https://github.com/icholy/dotfiles/blob/0fb486fe5d39fd489352d677baeca0b8c7d6ee90/private_dot_config/nvim/init.lua#L783-L785) and [disrupted](https://github.com/disrupted/dotfiles/blob/8ff02b68df56a20ea85e48d19b5b1e0c646e1eb5/.config/nvim/init.lua#L613-L620). Eleven configs are too few to say what most people do.
- **Two video courses** disagree. [Neovim from Scratch, part 2](https://www.youtube.com/watch?v=E4qXZv34NQQ) uses `<Enter>` and `<Backspace>`. [Understanding Neovim, part 5](https://www.youtube.com/watch?v=ff0GYrK3nT0) uses `<Space>ss`, `<Space>si` and `<Space>sd`.

I am close to a beginner with Neovim. When I search for help, more guides and configs follow LazyVim than any choice of my own. That is my reason, and I did not measure it.

## Options

| Keys | For | Against |
|---|---|---|
| `<Ctrl-Space>`, `<Backspace>` | LazyVim uses them. One press for each step | macOS uses Ctrl+Space to switch keyboards |
| `<Enter>`, `<Backspace>` | One press for each step. Works on my Mac today | Hides the normal `<Enter>`, which goes to the next line. `j` does nearly the same |
| `<Ctrl-Enter>` | Free in Neovim | LazyVim does not use it, and many terminals send it as a plain `<Enter>` |
| `<Cmd-Enter>` | Easy to press on a Mac | My terminal, Ghostty, uses it for full screen, so Neovim does not get it |
| `<Space><Enter>`, `<Space><Backspace>` | Hides nothing | Two presses for each step. Growing three times takes six presses instead of three |

## Consequences

- **On my Mac, `<Ctrl-Space>` does nothing in Neovim yet.** It switches between macOS input sources. To free it, open System Settings, Keyboard, Keyboard Shortcuts, Input Sources, and untick "Select the previous input source" or give it another shortcut. Until then `<Enter>` does the job.
- The keys exist only in normal file buffers. `<Enter>` keeps its own job in the quickfix list and in the command-line window (`q:`).
- A number works as a count: `3<Enter>` grows three levels at once.
- [`mini.ai`](https://github.com/nvim-mini/mini.ai/tree/813d10a43d5d4eda4816e6a27eb6bf6250f75ea8) breaks these keys with its default setup, because it takes over `an` and `in`. Set `around_next`, `inside_next`, `around_last` and `inside_last` to `''` in its `mappings`.
- LazyVim also accepts `<Ctrl-Space>` after an operator such as `d`, through the plugin `flash.nvim`. I do not have that.

## How it was checked

In Neovim 0.12.5 on macOS, an agent pressed the keys in Clojure, Terraform, Python and TypeScript files and compared the selected text. `<Ctrl-Space>` was sent by a program, straight to the terminal pane. That shows Neovim receives the key, and not that macOS lets it through.

## Revisit when

- Ctrl+Space is free on my Mac and I no longer press `<Enter>` to select. Then remove `<Enter>` from the loop in `nvim-treesitter.lua`, and the normal `<Enter>` comes back.
- LazyVim changes its keys.
- A completion plugin wants `<Ctrl-Space>`. Many use it in Insert mode, and my keys exist only in Normal and Visual mode, so both can live together.
