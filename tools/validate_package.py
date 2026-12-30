#!/usr/bin/env python3
"""Offline self-check for the package. No network, no agent. Exit 1 on any failure."""
import json, os, re, sys, glob
sys.dont_write_bytecode = True
R = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')) + '/'
fails, notes = [], []
def bad(m): fails.append(m)

# 1. AGENTS.md short
n = len(open(R + 'AGENTS.md').read().splitlines())
notes.append(f"AGENTS.md lines: {n}")
if n >= 160: bad(f"AGENTS.md has {n} lines (limit 160; move detail into a playbook)")

# 2. every doc has a Load-when line and a Status line near the top
for f in sorted(glob.glob(R + 'playbooks/*.md')):
    head = '\n'.join(open(f).read().splitlines()[:12])
    if '**Load when:**' not in head: bad(f"{os.path.basename(f)}: no 'Load when' line in first 12 lines")
    if '**Status:**' not in head and os.path.basename(f) != 'glossary.md': bad(f"{os.path.basename(f)}: no Status line")

# 3. INDEX covers every doc/handout/eval; referenced paths exist
index = open(R + 'AGENTS.md').read()  # the playbook list in AGENTS.md is the index
for f in sorted(glob.glob(R + 'playbooks/*.md')) + sorted(glob.glob(R + 'playbooks/handouts/*.md')):
    rel = os.path.relpath(f, R)
    if rel.startswith('playbooks/handouts/'):
        if os.path.basename(f).replace('.md', '') not in index: bad(f"INDEX does not mention {rel}")
    elif rel not in index: bad(f"AGENTS.md playbook list missing {rel}")
paths = 0
for f in glob.glob(R + '*.md') + glob.glob(R + 'playbooks/*.md') + glob.glob(R + 'playbooks/handouts/*.md'):
    for m in re.finditer(r"`((?:playbooks|evals|tools|examples|skills)/[A-Za-z0-9_./-]+?)`", open(f).read()):
        p = m.group(1).rstrip('.,')
        if '<' in p or '*' in p: continue
        paths += 1
        if not (os.path.exists(R + p)): bad(f"{os.path.relpath(f, R)}: missing path {p}")
notes.append(f"path references checked: {paths}")

# 4. evals: 5/5, regex compile, samples behave
tot = 0
for f in sorted(glob.glob(R + 'evals/*.json')):
    d = json.load(open(f)); name = os.path.basename(f)
    if len(d['should_trigger']) != 5 or len(d['should_not_trigger']) != 5: bad(f"{name}: need 5+5 cases")
    for grp in ('should_trigger', 'should_not_trigger'):
        for c in d[grp]:
            tot += 1
            def run(sample):
                ok = True
                for a in c['asserts']:
                    try: hit = re.search(a['pattern'], sample, re.I | re.S) is not None
                    except re.error as e: bad(f"{name}:{c['id']} bad regex {a['pattern']}: {e}"); return None
                    if (a['type'] == 'match' and not hit) or (a['type'] == 'absent' and hit): ok = False
                return ok
            g, b = run(c['good_sample']), run(c['bad_sample'])
            if g is False: bad(f"{name}:{c['id']} good_sample fails its own asserts")
            if b is True: bad(f"{name}:{c['id']} bad_sample passes (asserts too weak)")
notes.append(f"eval cases self-tested: {tot} in {len(glob.glob(R + 'evals/*.json'))} files")
for f in glob.glob(R + 'evals/*.json'):
    if re.search(r'tdd|mutation test|test-driven', open(f).read().split('"should_trigger"')[0], re.I): bad(f"{f}: testing style named in eval header")

# 5. glossary: flags, duplicates, counts
g = open(R + 'playbooks/glossary.md').read()
terms = re.findall(r"^- \*\*(.+?)\*\* \[(V|G)[^\]]*\]", g, re.M)
names = [t for t, _ in terms]
dups = {x for x in names if names.count(x) > 1}
if dups: bad(f"glossary duplicate terms: {sorted(dups)}")
nv, ng = sum(1 for _, s in terms if s == 'V'), sum(1 for _, s in terms if s == 'G')
notes.append(f"glossary entries {len(terms)} (V {nv}, G {ng})")
blocks = re.split(r"(?m)^(?=- \*\*)", g)
for b in blocks:
    if re.match(r"- \*\*.+?\*\* \[(V|G)", b) and 'Source:' not in b and 'Entries that need' not in b: bad("glossary entry without Source: " + b[:60])
for claim, val in (("190", len(terms)), ("172", nv), ("18", ng)):
    pass
for fn, pats in (('playbooks/handouts/thomas.md', [f"{len(terms)} entries", f"{nv} verified", f"{ng} need checking"]),):
    t = open(R + fn).read()
    for p in pats:
        if p not in t: bad(f"{fn}: claim '{p}' does not match glossary counts")
idx = json.load(open(R + 'tools/glossary_index.json'))
if len(idx) != len(terms): bad("glossary_index.json out of date: regenerate tools/glossary_index.json")

# 6. package must not reference unlabeled TDD mandates
for f in glob.glob(R + 'AGENTS.md') + glob.glob(R + 'playbooks/thinking-partner-mode.md'):
    t = open(f).read()
    if re.search(r"red-green-refactor when tests exist|write characterization tests before", t, re.I): bad(f"{f}: old TDD-mandating rule still present")

# 7. relative Markdown links across tracked .md files must resolve
md_files = []
for dp, dn, fn in os.walk(R):
    dn[:] = [d for d in dn if d not in ('.git', 'node_modules')]
    for f in fn:
        if f.endswith('.md'):
            md_files.append(os.path.join(dp, f))
link_re = re.compile(r'(?<!\!)\[[^\]]+\]\(([^)\s]+)(?:\s+"[^"]*")?\)')
for mf in sorted(md_files):
    txt = open(mf, encoding='utf-8').read()
    in_fence = False
    for lineno, line in enumerate(txt.splitlines(), 1):
        if line.lstrip().startswith('```'):
            in_fence = not in_fence
            continue
        if in_fence:
            continue
        for m in link_re.finditer(line):
            raw = m.group(1)
            if raw.startswith(('http://', 'https://', 'mailto:', '#', '<')):
                continue
            target = raw.split('#', 1)[0].split('?', 1)[0]
            if not target:
                continue
            resolved = os.path.normpath(os.path.join(os.path.dirname(mf), target))
            if not os.path.exists(resolved):
                rel = os.path.relpath(mf, R)
                bad(f"dead markdown link: {rel}:{lineno} -> {raw}")
notes.append(f"markdown files link-checked: {len(md_files)}")

# 8. doc size report
for f in sorted(glob.glob(R + 'playbooks/*.md')): notes.append(f"{os.path.basename(f)}: {len(open(f).read().splitlines())} lines")
print('\n'.join(notes))
if fails:
    print('\nFAILURES:\n- ' + '\n- '.join(fails)); sys.exit(1)
print('\nOK: all checks passed')
