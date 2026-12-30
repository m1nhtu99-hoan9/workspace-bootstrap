#!/usr/bin/env python3
"""Read-only behavioural code analysis over `git log`. Runs only `git log` / `git ls-files`.
Usage: xray_readonly.py REPO {hotspots|coupling|ownership|age} [--since YYYY-MM-DD] [--exclude REGEX]

Inspired by Adam Tornhill's *Your Code as a Crime Scene* and `code-maat` (the book's demonstrative companion
tool; the full commercial tool is CodeScene). Heuristic defaults mirror `code-maat` (min revs 5, min shared
revs 5, min coupling 30%, max changeset 30): starting points, not truths; output is data, not a verdict.

Uses stdlib Python instead of `code-maat` for zero JVM/uberjar/`cloc` dependencies, a single read-only command
with no temp files, and easy auditing — trading off rename tracking (`-M`), language-aware `cloc` LOC, and
deeper analyses (churn, fractal figures, communication graphs)."""
import argparse, re, subprocess, sys
from collections import Counter, defaultdict
from itertools import combinations

HDR = re.compile(r"^--(\w+)--(\d{4}-\d\d-\d\d)--(.*)$")

def git(repo, *a):
    return subprocess.run(["git", "-C", repo, *a], check=True, capture_output=True, text=True).stdout

def load(repo, since, exclude):
    commits_list = []
    args = ["log", "--no-merges", "--no-renames", "--numstat", "--date=short",
            "--pretty=format:--%h--%ad--%aN"] + ([f"--since={since}"] if since else [])
    cur, ex = None, re.compile(exclude) if exclude else None
    for line in git(repo, *args).splitlines():
        m = HDR.match(line)
        if m:
            h, d, a = m.groups()
            cur = {"hash": h, "date": d, "author": a, "files": {}}
            commits_list.append(cur)
        elif line.strip() and cur is not None:
            add, rem, path = line.split("\t", 2)
            if ex and ex.search(path):
                continue
            cur["files"][path] = (0 if add == "-" else int(add), 0 if rem == "-" else int(rem))
    return commits_list

def main():
    p = argparse.ArgumentParser()
    p.add_argument("repo"); p.add_argument("analysis", choices=["hotspots", "coupling", "ownership", "age"])
    p.add_argument("--since"); p.add_argument("--exclude", default=r"(^|/)(vendor|node_modules|dist)/|\.lock$|\.min\.")
    p.add_argument("--min-revs", type=int, default=5); p.add_argument("--min-shared", type=int, default=5)
    p.add_argument("--min-coupling", type=int, default=30); p.add_argument("--max-changeset", type=int, default=30)
    p.add_argument("--top", type=int, default=15)
    a = p.parse_args()
    commits_list = load(a.repo, a.since, a.exclude)
    revs = Counter(f for c in commits_list for f in c["files"])
    if a.analysis == "hotspots":
        size = {}
        for f in git(a.repo, "ls-files").splitlines():
            if f in revs:
                try: size[f] = sum(1 for _ in open(f"{a.repo}/{f}", errors="ignore"))
                except OSError: pass
        rows = sorted(((revs[f] * size[f], revs[f], size[f], f) for f in size if revs[f] >= 1), reverse=True)[:a.top]
        print("score\trevisions\tlines\tfile   (score = revisions x lines: a crude proxy, see doc)")
        for r in rows: print("\t".join(map(str, r)))
    elif a.analysis == "coupling":
        pair = Counter()
        for c in commits_list:
            fs = sorted(c["files"])
            if 1 < len(fs) <= a.max_changeset:
                pair.update(combinations(fs, 2))
        print("file_a\tfile_b\tshared\tdegree%   (degree = shared / average revisions)")
        out = []
        for (x, y), s in pair.items():
            if revs[x] >= a.min_revs and revs[y] >= a.min_revs and s >= a.min_shared:
                deg = round(100 * s / ((revs[x] + revs[y]) / 2))
                if deg >= a.min_coupling: out.append((deg, s, x, y))
        for deg, s, x, y in sorted(out, reverse=True)[:a.top]: print(f"{x}\t{y}\t{s}\t{deg}")
    elif a.analysis == "ownership":
        by = defaultdict(Counter)
        for c in commits_list:
            for f, (ad, rm) in c["files"].items(): by[f][c["author"]] += ad + rm
        print("file\tmain_author_share%\tauthors   (aggregate view: do not use to rank people)")
        for f, cnt in sorted(by.items(), key=lambda kv: -revs[kv[0]])[:a.top]:
            tot = sum(cnt.values()) or 1
            print(f"{f}\t{round(100*cnt.most_common(1)[0][1]/tot)}\t{len(cnt)}")
    else:
        last = {}
        for c in commits_list:
            for f in c["files"]: last.setdefault(f, c["date"])
        print("last_change\tfile   (oldest unchanged first)")
        for f, d in sorted(last.items(), key=lambda kv: kv[1])[:a.top]: print(f"{d}\t{f}")

if __name__ == "__main__":
    main()
