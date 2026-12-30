#!/bin/sh
# Link this repo's skills into each agent harness and build the w-thomas scorer.
# Safe to rerun. Refuses to replace an existing skill that points somewhere else unless FORCE=1,
# so a machine's live skills are never swapped silently.
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)

link() { # link <target> <link-path>
  if [ -e "$2" ] || [ -L "$2" ]; then
    current=$(readlink "$2" || true)
    if [ "$current" = "$1" ]; then echo "ok      $2"; return; fi
    if [ "${FORCE:-0}" != 1 ]; then echo "skip    $2 -> $current (rerun with FORCE=1 to replace)"; return; fi
  fi
  mkdir -p "$(dirname "$2")"; ln -sfn "$1" "$2"; echo "linked  $2"
}

for skill in w-thomas w-engineering-design; do
  for dir in "$HOME/.claude/skills" "$HOME/.cursor/skills" "$HOME/.agents/skills"; do
    link "$ROOT/skills/$skill" "$dir/$skill"
  done
done

if command -v lake >/dev/null 2>&1; then
  (cd "$ROOT/scorer/w-thomas-lean" && lake build)
  link "$ROOT/scorer/w-thomas-lean/.lake/build/bin/w-thomas-score" "$ROOT/skills/w-thomas/evals/w-thomas-score"
  link "$ROOT/scorer/w-thomas-lean/.lake/build/bin/w-thomas-score" "$HOME/.local/bin/w-thomas-score"
else
  echo "lake not found: install elan (mise use -g elan || brew install elan-init), then rerun."
fi

git -C "$ROOT" config core.hooksPath .githooks
[ -f "${THOMAS_WS_DENYLIST:-$HOME/.config/thomas-workspace/denylist.txt}" ] \
  || echo "warning: no private denylist; the pre-commit leak scan will warn and check nothing until you create one."
