# Neovim stopped me from typing: 27 December 2026

| What I see | Cause | Fix or recovery | Status |
|---|---|---|---|
| Saving shows `module 'vim.lsp.client' not found`. | An old process needs a deleted runtime folder: Neovim's bundled support files. | Save buffers, then restart; quit Neovim before upgrading it. | Mechanism reproduced independently; historical attribution inferred. |
| A new plugin opens the installer before I can type. | Startup waits for a missing plugin's download. | Install in a second Neovim without a window. | Applied; driver reports terminal checks. First launch still waits. |
| Only some new files delay typing. | Two requests install the same missing parser: a language grammar used for highlighting. | Reuse one install task instead of requesting another. | Reproduced; config correction applied. |
| "Plugins installed" appears after a failed build. | A plugin folder exists even when checkout or build fails. | Read recorded task failures and the child process's exit status. | Five cases reported correct; silent command failure remains open. |
| An error appears beside the installer and keys seem ignored. | Neovim waits for Enter, not for a download. | Press Enter; then `q` closes the `lazy.nvim` window. | Reproduced with actual terminal input. |
| Every fresh start reports `unexpected symbol near '<eof>'`. | The persistence spec ended with `},` instead of `}`. | Remove the final comma. | Reproduced before repair; repaired spec now parses. |
| Lua saves leave formatting unchanged. | The `stylua` formatter had no default version selected in mise. | Select a version; inspect `:ConformInfo`. | Driver reports corrected save checks. |
| Two Neovims started together show `E739`. | Both create the same cold cache directory. | Avoid simultaneous cold-cache starts; isolate caches when testing. | Reproduced; no general concurrency fix claimed. |

Each section says what was observed, what was only reported and what is inferred. "The driver" is the coding-agent session that applied the changes, and `lazy.nvim` is the plugin manager. Code snippets are paraphrased, with `...` where code is cut.

## Saving after an upgrade failed to format

A second agent investigated the save error on its own. Homebrew had installed `0.13.0`, but the open editors were still running `0.12.5_1`. So the old runtime was gone, although both editors still expected it to be there.

An autocommand is a function run on an editor event. The `BufWritePre` autocommand runs before saving; its formatting fallback requested a language-server client and needed an unloaded Lua module.

The independent experiment removed only a copied runtime after startup. The same module error appeared, and keeping the runtime in place gave clean saves. The file was still written, so only the formatting failed.

**Recovery:** save your open buffers and restart. The old editors' runtime path is inferred from the program files the operating system still had loaded and from the traceback. Nobody read it directly.

## Installing a new plugin without blocking the editing window

A headless Neovim has no editor window. The final config starts one in the background with the environment variable `NVIM_INSTALL_PLUGINS=1`. That second process does the slow downloading and building, while the editing Neovim skips every absent plugin and stays free for you to type.

The first attempted fix deferred `lazy.nvim`'s own install command in the editing process. Typing worked, but no clone started. The `cond` setting, a function that says whether a plugin is active, had already removed the absent plugins from the install command's list. The child process avoids that.

```mermaid
---
title: New plugin installation, process sequence
---
sequenceDiagram
    participant E as Editing Neovim
    participant C as Headless Neovim
    participant T as Plugin tasks
    E->>E: Record absent plugins and skip loading them
    E->>C: Start asynchronously with install flag
    Note over E: Normal typing continues
    C->>T: Run ordinary startup installation
    T-->>C: Return recorded task results
    C-->>E: Exit with success or failure
    E->>E: Show result and ask for restart on success
```
Not shown: the first download of `lazy.nvim` itself (the bootstrap), which still blocks, and failure-log details.

Find `is_ready`, `install_missing`, `report_and_quit` and `show_result` in `lua/config/lazy.lua`. The `VeryLazy` autocommand starts the child after startup. A successful background install needs another restart before the editing process uses the new plugin.

## Reusing the parser task

The event loop runs callbacks and handles input and completed jobs. Neovim's `vim.wait` keeps background events running while it waits for a condition, but your typing stays queued.

When a second request found the same language installing, the parser library called `vim.wait(60000)`. So the outer `:await(callback)` was innocent. It only registered a callback, and the wait sat deeper inside the library.

```lua
local installs = {}
local startup_task = treesitter.install(parsers)
for _, lang in ipairs(parsers) do installs[lang] = startup_task end
...
if parser_is_missing(lang) then
  installs[lang] = installs[lang] or treesitter.install(lang) -- Reuse the running task.
  installs[lang]:await(vim.schedule_wrap(attach))
end
```
Find the plugin's `config` function and `FileType` callback in `lua/plugins/nvim-treesitter.lua`; upstream, find `install_lang` in `nvim-treesitter/install.lua`.

The original isolated run kept the buffer at `x = 1` while typed text waited. A library experiment used a coroutine, a function that can pause and let other work run, and showed `PROBEx = 1` immediately. The driver chose the config-level task reuse above instead of patching a managed plugin. The driver reports testing that final path with a slow parser download.

## Reporting a real install failure

The first child-process implementation checked only whether the plugin folder existed. An advisor model, reviewing the driver's work, asked whether a failed build could still leave that folder. It could. The success message was wrong.

```lua
for _, plugin in ipairs(lazy.plugins()) do
  for _, task in ipairs(plugin._.tasks or {}) do
    if task:has_errors() then record_failure(plugin, task) end -- Inspect work, not folders.
  end
end
...
exit_with_status_and_write_failure_log()
```
Find `report_and_quit` and `show_result` in `lua/config/lazy.lua`; upstream, find `Task:spawn` in `lazy/manage/task/init.lua`.

With `headless.process=false`, command output lands in the task log instead of only being streamed. Otherwise a failed shell command can leave no recorded error. The driver reports five correct results: a failed clone, a wrong commit, a Lua build error, a failing build command and a good install. Typing worked in all five.

For an error, inspect `~/.local/state/nvim/plugin-install.log`. After fixing the cause, open `:Lazy`, select the plugin, then use `I` to install, `U` to update or `gb` to rebuild.

**Known gap, source inspection only:** even with that setting, a failed command with no output records no error. The final config can still announce success for that case.

## Recognising the Enter prompt

The terminal experiment kept the `lazy.nvim` floating window open, let a parser download fail underneath it, and then read the screen: the bottom line said `Press ENTER or type command to continue`.

The reported mode was `r`, the message prompt, even though Neovim's programming interface returned `blocking=false`. Press Enter. Normal mode comes back, and `q` then closes the floating window. A completely hidden prompt was not reproduced.

## Repairing the persistence syntax

The persistence plugin saves editor sessions. A plugin spec is a Lua table describing a plugin. A comma between table fields is legal; a comma after the returned table is not.

The broken spec never reached installation. Removing that one comma removed the startup Enter prompt in the isolated comparison, and the current `lua/plugins/persistence.lua` ends with `}`.

## Lua formatting on save did not run

A mise shim is a launcher that chooses an installed tool version. The `stylua` launcher was there. A default version was not.

The driver selected `stylua@2.7.0` and reports real format-on-save checks. To check yourself, run `:ConformInfo`, save a badly formatted file and look at what was written.

## Separating the concurrent-cache error

Two isolated Neovims started together with a new, empty Lua cache reproduced `E739: Cannot create directory`. Separate caches removed the error in two comparisons.

Other simultaneous starts returned booleans where Lua modules were expected; partial cache writes are an inference. The parser task table belongs to one process and does not lock shared caches or plugin downloads.

## Repeat the investigation

- [ ] Name the visible failure: no typing, an Enter prompt, a formatting error or wrong file bytes.
- [ ] Copy config and plugins. Point the four `XDG_*_HOME` variables (config, data, state, cache) into a scratch folder. Never attach to an editor somebody is using.
- [ ] Record the executable version, runtime availability and exact error before changing code.
- [ ] Trace the event and the function that waits. Do not infer blocking from an API name.
- [ ] Use a real terminal. Type a marker during a bounded stall; inspect the buffer before and after completion.
- [ ] Change one condition, repeat, and record whether the symptom disappears.
- [ ] Test failed clone, failed checkout, failed build and success separately. Check the message as well as typing and disk contents.

## Still unproven

Which historical freeze actually happened remains inferred. The mechanisms were reproduced, not the original screen. The hang experiments ranked the duplicate parser first; the driver's closing report put the new-plugin download first.

A full install on a brand-new machine did not finish within the driver's 200-second limit, although a second start worked. GitHub was slow, and the old config stalled the same way. The first bootstrap still blocks.

The silent build-command failure is untested. Two editors installing at the same time were not protected from each other until 28 December, see the next section. An older Terraform build failure did not come back in testing. Terraform files still use the parser for HashiCorp Configuration Language (HCL).

## Two installers deleted each other's downloads: 28 December 2026

`:Lazy` showed three failed plugins. For `rainbow-delimiters.nvim` the error was `could not open '…/tmp_pack_zTxH4L' for reading: No such file or directory`. For two plugins that were already installed, it was `Process was killed because it reached the timeout`.

**Cause, reproduced:** when a download is unfinished, `lazy.nvim` deletes the folder and starts again. It does not check whether another Neovim is still downloading into that folder. A second agent ran two installers at once and got the same error. My install probably collided with one that the coding agent ran, but no log shows which processes they were.

**The two timeouts, reproduced:** the update checker downloads from every plugin in the background and gives up after two minutes. Both plugins stayed complete.

**The fix in `lua/config/lazy.lua`:**

- Only one background installer runs at a time. `lockf`, a tool that comes with macOS, holds a lock, and macOS frees it even after a crash.
- A plugin counts as installed only when its download is complete. A broken folder is downloaded again at the next start.
- Each git command gets five minutes, and the automatic update checker is off.

| Case | Old config | New config |
|---|---|---|
| Two Neovims start with one missing plugin | both download it | one downloads it, the other says so |
| The installer is killed halfway | "Plugins installed", and it stays broken | "Plugin install failed", and the next start repairs it |

**Not covered:** `:Lazy` itself does not take the lock, so I do not press `I` or `U` while plugins install in the background. The second agent wrote a version that covers this too. It needed about 230 more lines and replaced internal functions of `lazy.nvim`, so I left it out. On Linux, `lockf` is missing and `flock` would take its place.
