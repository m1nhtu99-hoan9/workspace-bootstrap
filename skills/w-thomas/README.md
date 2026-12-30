# w-thomas setup

So you want to run `w-thomas` on a fresh machine. The skill pairs a compiled Lean 4 scorer (`w-thomas-score`) with a thin Python compatibility launcher at `evals/score.py`.

## Fresh-machine install

1. Install `elan`, the Lean 4 toolchain manager. Prefer `mise` first, then Homebrew if `mise` does not provide `elan`:

   ```sh
   mise use -g elan || brew install elan-init
   ```

2. Build the native binary:

   ```sh
   cd "$HOME/repos/thomas-workspace/scorer/w-thomas-lean"
   lake build
   ```

3. Link the binary onto `PATH` and into the skill directory:

   ```sh
   mkdir -p "$HOME/.local/bin"
   ln -sfn "$HOME/repos/thomas-workspace/scorer/w-thomas-lean/.lake/build/bin/w-thomas-score" "$HOME/.local/bin/w-thomas-score"
   ln -sfn "$HOME/.local/bin/w-thomas-score" "$HOME/repos/thomas-workspace/skills/w-thomas/evals/w-thomas-score"
   ```

4. Symlink `$HOME/repos/thomas-workspace/skills/w-thomas` into each installed agent harness skills directory on your machine:

   ```sh
   ln -sfn "$HOME/repos/thomas-workspace/skills/w-thomas" "$HOME/.claude/skills/w-thomas"
   ln -sfn "$HOME/repos/thomas-workspace/skills/w-thomas" "$HOME/.cursor/skills/w-thomas"
   ln -sfn "$HOME/repos/thomas-workspace/skills/w-thomas" "$HOME/.gemini/config/skills/w-thomas"
   ```

   Repeat that pattern for any other local harness skills directory.

## Verify the install

Run three commands after setup or any rule edit:

```sh
w-thomas-score --version
w-thomas-score --check-docs "$HOME/repos/thomas-workspace/skills/w-thomas"
python3 -I "$HOME/repos/thomas-workspace/skills/w-thomas/evals/test_score.py"
```

- Version check prints `w-thomas-score 2.1.1rc1` and exits `0`.
- Doc check verifies that every Hohpe move, AntiSlop rule, and VoiceWins override in `SKILL.md` and `references/anti-slop.md` matches the Lean specification (`WThomas.Spec`).
- Running the full test suite exercises the native binary, the `evals/score.py` compatibility launcher, every package hygiene rule, and the complete 140-case evaluation corpus in `evals/cases.jsonl`.
