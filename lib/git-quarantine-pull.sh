#!/bin/bash
# git-quarantine-pull.sh BUNDLE REPO BASE NAME: HEAD of a hostile bundle becomes REPO's refs/sandboxes/NAME.
set -euo pipefail
bundle=$1 repo=$2 base=$3 name=$4
limit=$((400 * 1024 * 1024))
safe=(-c core.hooksPath=/dev/null -c core.quotePath=true -c fetch.fsckObjects=true -c transfer.fsckObjects=true
    -c fetch.recurseSubmodules=no -c fetch.prune=false -c gc.auto=0 -c maintenance.auto=false)
printable() { LC_ALL=C tr -c '\n -~' '?'; }
stage=$(mktemp -d /tmp/abx-stage.XXXXXX)
trap 'rm -rf "$stage"' EXIT

git "${safe[@]}" clone -q --bare --shared "$repo" "$stage"
git -C "$stage" "${safe[@]}" fetch -q --no-tags "$bundle" HEAD:refs/inbox/result 2>&1 | printable >&2
# Without --no-object-names the ids would be counted with their paths.
size=$(git -C "$stage" rev-list --objects --no-object-names "$base..refs/inbox/result" |
    git -C "$stage" cat-file --batch-check='%(objectsize)' | awk '{ total += $1 } END { printf "%.0f", total }')
((size <= limit)) || { echo "refused: $size bytes unpacked, the limit is $limit" >&2; exit 1; }

# Every file of every new commit, so a file that a later commit removed is listed too.
git -C "$stage" "${safe[@]}" log -m --raw --no-renames --format= "$base..refs/inbox/result" | awk -F'\t' '
    { split($1, mode, " "); print "changed: " $2 }
    mode[2] == "120000" { print "AUDIT: symlink " $2 }
    mode[2] == "160000" { print "AUDIT: submodule " $2 }' | sort -u | printable
git -C "$repo" "${safe[@]}" fetch -q --no-tags --no-write-fetch-head --no-recurse-submodules \
    "$stage" "refs/inbox/result:refs/sandboxes/$name" 2>&1 | printable >&2
printf 'Imported. Review with:\n  git -C %q log -p --stat %s..refs/sandboxes/%s\n' "$repo" "$base" "$name"
