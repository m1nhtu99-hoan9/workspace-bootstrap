#!/bin/bash
# git-quarantine-pull.sh BUNDLE REPO BASE NAME [SECONDS]: HEAD of a hostile bundle becomes REPO's refs/sandboxes/NAME.
set -euo pipefail
bundle=$1 repo=$2 base=$3 name=$4
# Unpacking happens before the size check, so each git process gets this much CPU time, its threads together.
ulimit -t "${5:-60}"
limit=$((400 * 1024 * 1024))
# No settings of the user or the system. Those of the repository still count in the last fetch.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
safe=(-c core.hooksPath=/dev/null -c fetch.fsckObjects=true -c fetch.writeCommitGraph=false -c maintenance.auto=false)
printable() { LC_ALL=C tr -c '\n -~' '?'; }
stage=$(mktemp -d "/tmp/abx-stage.$name.XXXXXX")
trap 'rm -rf "$stage"' EXIT

git "${safe[@]}" clone -q --bare --shared "$repo" "$stage"
git -C "$stage" "${safe[@]}" fetch -q --no-tags "$bundle" HEAD:refs/inbox/result 2>&1 | printable >&2 ||
    { echo 'refused: the bundle did not unpack, or took too much CPU time' >&2; exit 1; }
# Without --no-object-names the ids would be counted with their paths.
size=$(git -C "$stage" rev-list --objects --no-object-names "$base..refs/inbox/result" |
    git -C "$stage" cat-file --batch-check='%(objectsize)' | awk '{ total += $1 } END { printf "%.0f", total }')
((size <= limit)) || { echo "refused: $size bytes unpacked, the limit is $limit" >&2; exit 1; }

# Every file of every new commit, so a file that a later commit removed is listed too.
git -C "$stage" "${safe[@]}" log -m --root --raw --no-renames --format= "$base..refs/inbox/result" | awk -F'\t' '
    { split($1, mode, " "); print "changed: " $2 }
    mode[2] == "120000" { print "AUDIT: symlink " $2 }
    mode[2] == "160000" { print "AUDIT: submodule " $2 }' | sort -u | printable |
    awk '{ used += length($0) + 1 } used <= 65536 { print }
        END { if (used > 65536) print "The list is cut at 64 KiB. Review the whole diff." }'
git -C "$repo" "${safe[@]}" fetch -q --no-tags --no-write-fetch-head --no-recurse-submodules \
    "$stage" "refs/inbox/result:refs/sandboxes/$name" 2>&1 | printable >&2
printf 'Imported. Review with:\n  git -C %q log -p --stat -m %s..refs/sandboxes/%s\n' "$repo" "$base" "$name"
