# Neovim tests

Write a test only when one of these holds. Otherwise the config itself is the record.
- Plugins work together: a key that two of them want; windows with the tree and Oil; Oil with lazygit.
- A real trap that the config does not show and that costs work or time: the wrong repository, lost unsaved text, a prompt that blocks typing, a stale theme cache.
- Never test a declared key, option or colour, and never mock a plugin. A test name is a sentence a user understands.

Which file: the table at the top of [helpers.lua](helpers.lua).

Run one file: `python3 tools/check.py --only nvim:git`. All files: `--only nvim`.

Run one test inside Neovim, started in the repository root: `:lua require('mini.test').setup()`, put the cursor in the test, then `:lua MiniTest.run_at_location()`. The cheatsheet test needs `check.py`.
