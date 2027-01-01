# dotfiles-cheatsheet

The key cheatsheet as typed data and small modules, built into one offline HTML file. This is the only
page now: change keys here, then run `bun run manifest`, which refuses a bad row, an unknown group or a
link to nothing, and commit `data.manifest.json` with the change.

## Install and bookmark

```sh
bun run install-page
```

It builds, then puts the page at `~/.local/share/dotfiles-cheatsheet/index.html` and prints the `file://`
address. Bookmark that address once; the bookmark keeps working when you run the command again after a
change. A browser does not expand `$HOME`, so to see the address again, print the real path:

```sh
echo "file://$HOME/.local/share/dotfiles-cheatsheet/index.html"
```

The page lives outside `~/.config/nvim` on purpose: `tools/dotfiles-sync.py push nvim` deletes what the
repository does not have, and a built file is not in the repository.

## Run, build, test

Bun 1.4.4. Node 24 for the type checker and the browser tests.

```sh
bun install --frozen-lockfile
bun run dev                 # serve index.html while you work
bun run build               # dist/index.html, opens from disk
bun run typecheck
bun run test                # the unit tests: search, address, key text
bunx playwright install chromium
bun run test:e2e            # the browser tests, against the built file, so build first
bun run install-page        # build, install, print the file:// address
```

## Add a key

Copy a row in `src/data/sheets/nvim.ts` and give it a new id:

```ts
{ id: 'move-word-next', group: 'move', task: 'Next word', keys: 'w', vscode: '⌥→', week: true, note: 'b goes back one word, e goes to the end of the word.' },
```

A story goes under the same id in `nvim-stories.ts`. The other sheets keep rows and stories in one file each.
Then run `bun run manifest`, which refuses a bad row, an unknown group or a link to nothing, and commit
`data.manifest.json` with the change.

## Where things are

- `src/data/`: schema (Zod, not shipped in the page), sheets, grammar.
- `src/state/`: reducer, address, search, key text. No document needed.
- `src/elements/`: the parts of the page. `src/main.ts` wires the events.
- `src/styles/`: the styles of the old page, split by section.
- `VIEW_SPEC.md`: the interaction contract.

## The manifest and its hash

`data.manifest.json` holds all the data for tools that have no Bun. Its `sourcesHash` tells whether it is
current. Python's standard library recomputes it, from the repository root: every `.ts` file under `src/data`,
in order of its path relative to the project; for each, path, NUL, content, NUL; SHA-256.

```python
import hashlib, pathlib
root = pathlib.Path("apps/dotfiles-cheatsheet")
h = hashlib.sha256()
for p in sorted(x.relative_to(root).as_posix() for x in root.glob("src/data/**/*.ts")):
    h.update(p.encode() + b"\0" + (root / p).read_bytes() + b"\0")
print(h.hexdigest())
```
