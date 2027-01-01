# 0010: Use the native TypeScript server and the project's formatter

- Status: In use since 2026-12-28. I said yes to the setup, and I have not reviewed this record yet
- Scope: `.ts` and `.tsx` in Neovim, with Node or Bun. No new Neovim plugin.

## Decision

Use TypeScript 7.1.2's native language server. Install the standalone executable as `tsc-lsp`, so the editor does not pick up a project's `tsc` by accident. Keep the project's own `tsc` for builds and CI. Use Conform to format only when the project has opted in with a formatter config.

## What I ran

I tested an npm project on TypeScript 6.0.3, a Bun project on 7.1.2 with `bun:test`, two npm workspace packages on 7.1.2 that import each other, and a React `.tsx` file in the npm project. The fixtures contain 11 source files and 42 lines in total, excluding dependency declarations. The machine was an Apple `M5 Pro`, macOS 27.3 arm64, with 48 GiB of memory. Neovim was 0.13.0.

Each server passed all eight probes on all four fixtures: cross-file definition and references, rename from the declaration with edits in both files, document symbols, hover, a diagnostic after an unsaved edit, completion with an import edit, and a quick fix with an import edit.

| Server | First usable definition, ms: Node / Bun / workspace / TSX | Server-tree RSS, MiB: same order | TypeScript used |
|---|---|---|---|
| Native TypeScript 7.1.2 | 36 / 35 / 28 / 35 | 92 / 92 / 58 / 94 | The installed 7.1.2 executable |
| Oxc `tsrs` 7.1.0, native executable | 22 / 23 / 16 / 20 | 81 / 79 / 48 / 82 | The Rust port, which reports 7.1.2 compatibility |
| `typescript-language-server` 6.1.0 | 534 / 633 / 392 / 535 | 732 / 734 / 603 / 752 | Workspace `tsserver` 6.0.3, or the 6.0.3 path supplied for TS 7 projects |
| `vtsls` 0.3.0 | 559 / 612 / 367 / 570 | 744 / 719 / 596 / 743 | Workspace `tsserver` 6.0.3 with auto-use enabled; bundled 5.9.3 where TS 7 did not ship `tsserver.js` |

Each cell is the median of three fresh server processes for that fixture: 48 runs. Time starts before process launch and ends when the server first returns a definition in the right file. The probe polls after an incomplete answer. RSS is the sum of resident memory across the server and its children after the requests, not peak or private memory. Shared pages can count more than once. File caches were not flushed and other work was running. Small projects cannot tell us how the servers behave with large dependency graphs, generated declarations, or TypeScript language-service plugins.

The Rust port was faster and smaller here. Still, I choose Microsoft's executable because it is the same implementation as upstream `tsc`. One small fixture per case cannot establish what happens when the two implementations disagree. Both Node wrappers are useful when the editor must use an older project's exact `tsserver`. Neither was needed to get the requested features here.

## What runs, and which version I see

On Apple Silicon, use the [official 7.1.2 release](https://github.com/microsoft/TypeScript/releases/tag/v7.1.2):

```sh
mise use -g 'github:microsoft/TypeScript[asset_pattern=typescript-darwin-arm64.tgz,strip_components=1,bin_path=lib,rename_exe=tsc-lsp]@7.1.2'
tsc-lsp --version
```

I ran `mise use -g` with the four `MISE_*_DIR` paths redirected to scratch space. The command added only the TypeScript tool. It installed a Mach-O arm64 executable with its standard library declarations. The isolated project reported Node 22.22.2, the existing Node executable stayed at 24.21.0, and the server process contained neither Node nor Bun. With no `node` on `PATH`, the same executable answered Bun-project requests and Neovim opened the declaration of `bun:test` from `bun-types/test.d.ts`. The Bun fixture installed `@types/bun` and set `compilerOptions.types` to `["bun"]`.

The distinction is the executable, not the name. The npm `typescript` launcher failed with `env: node: No such file or directory` on that same `PATH`. Explicitly launching the npm wrapper with `bun run --bun` worked, but the script installed by mise's npm backend used a different shell shim. The native release avoids both launchers. The normal `vtsls`, `typescript-language-server` and `tsrs` npm launchers also failed without Node. The direct `tsrs` executable worked.

The editor reads the project's `tsconfig.json` and dependencies, but uses the installed TypeScript 7.1.2 implementation and built-in library files. The Node fixture kept TypeScript 6.0.3 in `node_modules`. In a separate version-skew case, TypeScript 6 accepted `moduleResolution: "node10"` with `ignoreDeprecations: "6.0"`. TypeScript 7 rejected `node10` as a removed option. Trust the project's type-check command when the versions differ. Revisit the choice if an older project needs exact editor parity.

## What happens on save

| Project owns | Editor save | Lint command |
|---|---|---|
| ESLint and Prettier | Prettier, with a Prettier config or a `prettier` field in `package.json` | `eslint .`, with a TypeScript parser and a compatible TypeScript version. Tested ESLint 10.17.0 with `typescript-eslint` 8.77.0 and TS 6.0.3. The parser's declared peer range excludes TS 7.1.2. |
| Biome | `biome format`, with a Biome config | `biome lint .` |
| Oxc | `oxfmt`, with an explicit Oxfmt config. `vite.config.ts` alone is not enough. | `oxlint .` |
| No formatter config | Save and `<Space>cf` leave TS and TSX unchanged, even with formatters present. | Whatever the project already uses. |

If more than one configured formatter is available, the order is Biome, Oxfmt, Prettier. Project-local commands take precedence over copies on `PATH`. A save waits up to 3 seconds for the formatter, as in LazyVim. The old limit was 500 ms, which was enough for Prettier in a tiny project. With the new limit, a formatter that needs 1.2 seconds also finishes. Save never runs lint fixes, organize imports or the server's formatter. Any npm wrapper that needs Node still needs Node for formatting; a Bun-only project can use a native formatter executable. The three lint commands each flagged `==` on the fixture. The formatters changed layout and quotes without rewriting `==`.

## What I assume, and how to check it again

| Assumption | How I know | Check again |
|---|---|---|
| The server needs no project runtime | Terminal sessions under Node 22.22.2 and Bun-only `PATH`; process listing showed only `tsc-lsp`. | Run `command -v node`, `tsc-lsp --version` and `:checkhealth vim.lsp`. Jump from `bun:test` to its declaration. |
| The workspace can share one server root | Both packages resolved through the npm workspace lockfile, and rename changed the declaration and consumer. | Open a consumer and its dependency. Run `:checkhealth vim.lsp`, then `gd` and `grn` from the declaration. |
| A modeline or file type alone does not opt in to formatting | A real `:write` left `.ts` unchanged without a config, including with a live TypeScript formatter and a plain Vite config. | Put a formatter on `PATH`, save a deliberately uneven file with and without its config, and compare bytes. `:ConformInfo` names the available formatter. |
| A tiny-project win will transfer to larger projects | Not established. | Open a larger workspace. Check first completion, rename latency, memory and any project plugin or declaration behaviour CI depends on. |

The test projects and the raw timings were temporary, so repeat a check in a small project of your own. Press `gd`, `grr`, `grn`, `gO`, `K` and `gra`. Accept a missing import with `<Ctrl-y>`, change a type without saving, and verify `:write` against the project's formatter.

## How to undo it

Revert the commit that added this record in my dotfiles repository, then copy the config back with its sync tool. That restores the old Prettier-only mapping and removes the TypeScript server recipe. Remove the program with `mise unuse -g github:microsoft/TypeScript`. Leave Node, Bun and project dependencies alone. No plugin uninstall or project migration is needed.
