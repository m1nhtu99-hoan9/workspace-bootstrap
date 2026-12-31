// Cheatsheet contract suite: story quotes, repo herdr/Ghostty keys, and docs/AGENTS.md browser flows.
import assert from 'node:assert/strict';
import { execFileSync, spawn } from 'node:child_process';
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import test from 'node:test';
import { pathToFileURL } from 'node:url';

const ROOT = resolve(process.env.CHECK_REPO || process.cwd());
const NVIM = join(ROOT, 'dotfiles/nvim');
const PAGE = join(NVIM, 'docs/cheatsheet.html');
const HTML = readFileSync(PAGE, 'utf8');
const plain = t => t.replace(/[|*]/g, '').replace(/\s+/g, ' ');

function findBin(cands) {
  for (const b of cands) {
    if (!b) continue;
    if (b.includes('/')) { if (existsSync(b)) return b; continue; }
    try { return execFileSync('which', [b], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim() || null; } catch {}
  }
  return null;
}

test('stories: quotes match exact help topics or config files', () => {
  const rt = process.env.CHECK_VIMRUNTIME
    || execFileSync('nvim', ['--clean', '--headless', '+lua io.write(vim.env.VIMRUNTIME)', '+qa'], { encoding: 'utf8' });
  const sl = (a, b) => HTML.slice(HTML.indexOf(a), HTML.indexOf(b, HTML.indexOf(a)) + b.length);
  const { KEYS, STORIES } = new Function(`${sl('const KEYS = [', '\n];')}\n${sl('const STORIES = {', '\n};')}\nreturn { KEYS, STORIES };`)();
  const tags = new Map(readFileSync(`${rt}/doc/tags`, 'utf8').split('\n').map(l => l.split('\t').slice(0, 2)));
  function section(topic) {
    const lines = readFileSync(`${rt}/doc/${tags.get(topic)}`, 'utf8').split('\n');
    if (tags.get(topic) === `${topic}.txt`) return lines.join('\n');
    const start = lines.findIndex(l => l.split(/\s+/).includes(`*${topic}*`));
    const ruler = lines[start - 1]?.match(/^(={10,}|-{10,})/)?.[0].slice(0, 10);
    let end = start + 1;
    for (let seen = false; end < lines.length; end++) {
      const tag = /(^|\s)\*[^\s*]+\*(\s|$)/.test(lines[end]);
      if (ruler ? lines[end].startsWith(ruler) || lines[end].startsWith('==========') : tag && seen) break;
      if (!tag && lines[end].trim()) seen = true;
    }
    return lines.slice(start, end).join('\n');
  }
  const ids = new Set(KEYS.map(r => r.id)), bad = [];
  if (ids.size !== KEYS.length) bad.push('duplicate id');
  for (const [id, st] of Object.entries(STORIES)) {
    if (!ids.has(id)) bad.push(`${id}: orphan`);
    for (const o of st.see ?? []) if (!ids.has(o)) bad.push(`${id}: missing ${o}`);
    for (const s of st.sources) {
      if (s.check) continue;
      if (s.help && !tags.has(s.help)) { bad.push(`${id}: no topic ${s.help}`); continue; }
      const txt = s.help ? section(s.help) : readFileSync(`${NVIM}/${s.config}`, 'utf8');
      if (!plain(txt).includes(plain(s.quote))) bad.push(`${id}: missing quote in ${s.help ?? s.config}`);
    }
  }
  assert.ok(HTML.includes('<noscript>'), 'missing <noscript>');
  assert.deepEqual(bad, []);
});

test('terminal keys: herdr and Ghostty match repo dotfiles', () => {
  const m = HTML.match(/\/\/ EXTRA_SHEETS:BEGIN([\s\S]*?)\/\/ EXTRA_SHEETS:END/);
  assert.ok(m, 'missing EXTRA_SHEETS');
  const sheets = new Function(`${m[1]}; return { herdr: HERDR, ghostty: GHOSTTY };`)();
  const hBin = findBin(['herdr']), gBin = findBin(['/Applications/Ghostty.app/Contents/MacOS/ghostty', 'ghostty']);
  if (!hBin) console.log('SKIP: herdr --default-config (herdr missing)');
  if (!gBin) console.log('SKIP: ghostty +list-keybinds (ghostty missing)');
  const local = {
    'herdr-mine.toml': readFileSync(join(ROOT, 'dotfiles/herdr/config.toml'), 'utf8'),
    'ghostty-mine.txt': readFileSync(join(ROOT, 'dotfiles/ghostty/config.ghostty'), 'utf8'),
    ...(hBin ? { 'herdr-default-config.toml': execFileSync(hBin, ['--default-config'], { encoding: 'utf8' }) } : {}),
    ...(gBin ? { 'ghostty-default-keys.txt': execFileSync(gBin, ['+list-keybinds', '--default'], { encoding: 'utf8' }) } : {}),
  };
  const MAP = { ctrl: 'ctrl', option: 'alt', command: 'super', shift: 'shift', left: 'arrow_left', '-': 'minus' };
  const bind = (sh, ks) => {
    const [a, b] = ks.split(' ');
    const ch = k => {
      const s = k.replace(/^<(.+)>$/, '$1');
      const ps = s.endsWith('-') ? [...s.slice(0, -1).split('-').filter(Boolean), '-'] : s.split('-');
      return ps.map(p => (sh === 'ghostty' && p === '-' ? '-' : MAP[p.toLowerCase()] ?? p)).join('+').toLowerCase();
    };
    if (!b || a !== '<Ctrl-b>') return ch(a);
    return b === '<Ctrl-b>' ? 'prefix = "ctrl+b"' : 'prefix+' + (/^[A-Z]$/.test(b) ? 'shift+' : '') + ch(b);
  };
  const bad = [];
  for (const [name, sh] of Object.entries(sheets)) {
    const ids = new Set(sh.KEYS.map(r => r.id));
    if (ids.size !== sh.KEYS.length) bad.push(`${name}: dup id`);
    for (const id of [...sh.first, ...Object.keys(sh.STORIES), ...Object.values(sh.STORIES).flatMap(s => s.see ?? [])]) {
      if (!ids.has(id)) bad.push(`${name}: missing ${id}`);
    }
    const chk = (w, srcs) => {
      for (const s of srcs) {
        const k = s.herdrConfig ?? s.ghosttyKeys;
        if (local[k] && !local[k].replace(/\s+/g, ' ').includes(s.quote.replace(/\s+/g, ' '))) bad.push(`${w}: not in ${k}`);
      }
    };
    chk(`${name} intro`, sh.introSources);
    for (const [id, st] of Object.entries(sh.STORIES)) chk(`${name} ${id}`, st.sources);
    for (const row of sh.KEYS) {
      chk(`${name} ${row.id}`, row.sources);
      const want = bind(name, row.keys);
      if (!row.sources.some(s => (s.herdrConfig || s.ghosttyKeys) && s.quote.toLowerCase().includes(want))) bad.push(`${name} ${row.id}: missing ${want}`);
    }
  }
  assert.deepEqual(bad, []);
});

test('lazygit: each key on the sheet is the key lazygit uses for that action', t => {
  const bin = findBin(['lazygit']);
  if (!bin) return t.skip('lazygit missing');
  const plainKey = raw => {
    const k = raw.trim().replace(/^(['"])(.*)\1$/, '$2');
    return { '<space>': 'Space', '<enter>': 'Enter', '<esc>': 'Esc' }[k] ?? k.replace(/^<c(?:trl)?[-+](.)>$/, '<Ctrl-$1>');
  };
  // lazygit prints each action with one key, a [list] of keys, or "- key" lines below it.
  const keysOf = new Map();
  let panel, action;
  for (const line of execFileSync(bin, ['--config'], { encoding: 'utf8' }).split('\nkeybinding:')[1].split('\n')) {
    const [, indent, name, value] = line.match(/^( {4}| {8})(\w+):\s*(.*)$/) ?? [];
    if (indent?.length === 4) panel = name;
    else if (name) keysOf.set(action = `${panel}.${name}`, value.replace(/^\[|\]$/g, '').split(', ').filter(Boolean).map(plainKey));
    else if (/^ {12}- /.test(line)) keysOf.get(action).push(plainKey(line.slice(14)));
  }
  for (const [, key] of readFileSync(join(ROOT, 'dotfiles/lazygit/config.yml'), 'utf8').matchAll(/^ {2}- key: '(.+)'$/gm)) {
    keysOf.set(`custom:${key}`, [plainKey(key)]);
  }

  const sheet = new Function(`${HTML.match(/\/\/ EXTRA_SHEETS:BEGIN([\s\S]*?)\/\/ EXTRA_SHEETS:END/)[1]}; return LAZYGIT;`)();
  const wrong = sheet.KEYS.filter(row => row.group !== 'recipes').flatMap(row => {
    if (!row.binds?.length) return [`${row.task}: names no lazygit action`];
    return row.binds.filter(name => !keysOf.get(name)?.some(k => row.keys.split(' ').includes(k)))
      .map(name => `${row.task}: the sheet says ${row.keys}, lazygit says ${keysOf.get(name) ?? 'nothing'}`);
  });
  assert.deepEqual(wrong, []);
});

test('browser: docs/AGENTS.md contract in one Chrome run', { skip: process.env.CHECK_FAST === '1' }, async () => {
  const chrome = findBin([
    process.env.CHROME_BIN, '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
    'google-chrome', 'google-chrome-stable', 'chromium', 'chromium-browser',
  ]);
  assert.ok(chrome, 'no Chrome/Chromium binary found');

  // What each filter must leave on the screen, read from the page's data and not from its filter code.
  const block = (a, b) => HTML.slice(HTML.indexOf(a), HTML.indexOf(b, HTML.indexOf(a)) + b.length);
  const nv = new Function(`${block('const KEYS = [', '\n];')}\n${block('const STORIES = {', '\n};')}\nreturn { KEYS, STORIES };`)();
  const extra = new Function(`${HTML.match(/\/\/ EXTRA_SHEETS:BEGIN([\s\S]*?)\/\/ EXTRA_SHEETS:END/)[1]}; return { lazygit: LAZYGIT, herdr: HERDR, ghostty: GHOSTTY };`)();
  const sheets = Object.fromEntries(Object.entries({ nvim: nv, ...extra }).map(([name, sh]) => {
    const ids = keep => sh.KEYS.filter(keep).map(r => r.id).sort();
    const boxes = { week: ids(r => sh.first ? sh.first.includes(r.id) : r.week), story: ids(r => sh.STORIES[r.id]) };
    if (name === 'nvim') boxes.noserver = ids(r => !r.server);
    if (name === 'lazygit') delete boxes.story; // every row there opens a story
    // lazygit offers only its panel boxes, and each box keeps the keys that work in any panel.
    const offered = name === 'lazygit' ? ['status', 'files', 'branches', 'commits', 'stash', 'diff'] : sh.KEYS.map(r => r.group);
    return [name, { boxes, groups: Object.fromEntries(offered.map(g => [g, ids(o => o.group === g || (name === 'lazygit' && o.group === 'any'))])) }];
  }));

  async function runInBrowser(page, sheets) {
    const lines = [];
    const open = async (u, w, h) => {
      const f = document.createElement('iframe');
      f.style.cssText = `border:0;width:${w}px;height:${h}px`;
      f.src = u;
      document.body.append(f);
      await new Promise(done => { f.onload = done; });
      return f;
    };
    const links = ['#h-edit', '#h-git', '#h-windows', '#h-herdr-panes', '#h-ghostty-sends', '#open=code-definition', '#sheet=herdr&open=pane-move', '#h-lazygit-commits'];
    for (const [w, h] of [[1440, 900], [720, 900], [720, 500], [390, 844]]) {
      await Promise.all(links.map(async lk => {
        const f = await open(page + lk, w, h), d = f.contentDocument, sec = lk.startsWith('#h-');
        let good = false, gap = NaN, mk = '';
        for (let t = 0; t < 15000; t += 50) {
          await new Promise(r => setTimeout(r, 50));
          const tg = sec ? d.querySelector(lk) : d.querySelector('#keys [aria-expanded="true"]');
          const fn = d.querySelector('.finder');
          const st = f.contentWindow.getComputedStyle(fn).position === 'sticky' ? fn.getBoundingClientRect().bottom : 0;
          gap = tg ? Math.round(tg.getBoundingClientRect().top - st) : NaN;
          const want = sec ? lk : tg && '#' + tg.closest('.group').querySelector('h2[id]').id;
          mk = d.querySelector('.toc-list a[aria-current="location"]')?.hash;
          good = (sec ? gap >= 8 && gap <= 40 : gap >= 0 && gap + st < h) && mk === want;
          if (good) break;
        }
        if (!good) lines.push(`landing ${w}x${h} ${lk}: ${gap}px toc=${mk}`);
        if (d.documentElement.scrollWidth > d.documentElement.clientWidth) lines.push(`overflow ${w}x${h} ${lk}`);
        f.remove();
      }));
    }

    let f, d;
    const $ = s => d.querySelector(s) || (() => { throw new Error(`missing ${s}`); })();
    const seen = s => [...d.querySelectorAll(s)].filter(n => n.checkVisibility());
    const eq = (w, a, b) => { if (JSON.stringify(a) !== JSON.stringify(b)) throw new Error(`${w}: ${JSON.stringify(a)} != ${JSON.stringify(b)}`); };
    const bx = () => seen('.row-tools input:checked').map(n => n.id);
    const ha = () => f.contentWindow.location.hash;
    const vw = () => ({
      sh: $('[role="tab"][aria-selected="true"]').dataset.sheet, q: $('#q').value,
      g: $('input[name="group"]:checked').value, bx: bx(),
      op: seen('#keys [aria-expanded="true"]').map(n => n.id),
      rs: seen('#keys tr[id^="key-"]').map(n => n.id), ha: ha(),
    });
    const ck = s => { $(s).focus(); $(s).click(); };
    const tp = t => { $('#q').focus(); $('#q').select(); d.execCommand('insertText', false, t); eq('q', $('#q').value, t); };
    const ky = (el, k) => el.dispatchEvent(new f.contentWindow.KeyboardEvent('keydown', { key: k, bubbles: true, cancelable: true }));
    const esc = () => { $('#q').focus(); ky($('#q'), 'Escape'); };
    const go = async way => {
      const ac = new AbortController();
      return await new Promise((done, fail) => {
        f.contentWindow.addEventListener('hashchange', () => done('in'), { signal: ac.signal });
        addEventListener('popstate', () => done('out'), { signal: ac.signal });
        const tm = setTimeout(() => fail(new Error(way)), 20000);
        ac.signal.addEventListener('abort', () => clearTimeout(tm));
        f.contentWindow.history[way]();
      }).finally(() => ac.abort());
    };
    const ur = async fn => {
      const a = vw(); fn(); const b = vw();
      if (JSON.stringify(a) === JSON.stringify(b)) throw new Error('no-op');
      eq('back', await go('back'), 'in'); eq('b', vw(), a);
      eq('fwd', await go('forward'), 'in'); eq('f', vw(), b);
    };
    const run = async (nm, lk, fn) => {
      history.pushState(null, '');
      f = await open(page + lk, 1440, 900); d = f.contentDocument;
      try { await fn(); } catch (e) { lines.push(`${nm}: ${e.message}`); }
      f.remove();
    };

    await run('/, All, count, targets', '', () => {
      ky(d.body, '/');
      if (d.activeElement !== $('#q')) throw new Error('/ focus');
      if (!d.querySelector('.choices[data-all="true"]')) throw new Error('All data-all');
      if (!$('#count').textContent.includes(String(seen('#keys tr[id^="key-"]').length))) throw new Error('count');
      for (const el of seen('button, [role="tab"]')) {
        const r = el.getBoundingClientRect();
        if (r.width < 24 || r.height < 24) throw new Error(`target ${el.textContent.trim()}`);
      }
    });
    await run('tabs & controls', '', () => {
      $('#tab-nvim').focus(); ky($('#tab-nvim'), 'ArrowRight'); eq('sh', vw().sh, 'lazygit');
      if (!$('#grammar').hidden || seen('#noserver').length) throw new Error('lazygit controls');
      ky($('#tab-lazygit'), 'ArrowRight'); eq('sh', vw().sh, 'herdr');
      if (!$('#grammar').hidden || seen('#noserver').length) throw new Error('herdr controls');
      ky($('#tab-herdr'), 'ArrowRight'); eq('sh', vw().sh, 'ghostty');
      ky($('#tab-ghostty'), 'ArrowLeft'); eq('sh', vw().sh, 'herdr');
    });
    await run('filters', '', () => {
      const shown = () => seen('#keys tr[id^="key-"]').map(n => n.id.slice(4)).sort();
      for (const [name, sheet] of Object.entries(sheets)) {
        ck(`#tab-${name}`);
        const all = shown();
        for (const [box, ids] of Object.entries(sheet.boxes)) {
          ck(`#${box}`); eq(`${name} ${box}`, shown(), ids);
          ck(`#${box}`); eq(`${name} ${box} off`, shown(), all);
        }
        for (const box of seen('.row-tools input[type="checkbox"]').map(n => n.id)) {
          ck(`#${box}`);
          if (shown().length >= all.length) throw new Error(`${name} offers the filter ${box}, which hides nothing`);
          ck(`#${box}`);
        }
        if (name !== 'nvim' && $('#noserver').checkVisibility()) throw new Error(`${name} offers the server filter`);
        for (const [group, ids] of Object.entries(sheet.groups)) { ck(`input[name="group"][value="${group}"]`); eq(`${name} ${group}`, shown(), ids); }
      }
    });
    // A phone shows each row as a card: the task, its key at the right, and the other columns below with their names.
    for (const name of Object.keys(sheets)) {
      f = await open(`${page}#sheet=${name}`, 390, 844); d = f.contentDocument;
      try {
        const style = (n, part) => f.contentWindow.getComputedStyle(n, part);
        if (style($('.finder')).position === 'sticky') throw new Error('the search covers the rows');
        if ($('thead').getBoundingClientRect().width > 1) throw new Error('column heads show');
        if (d.documentElement.scrollWidth > 390) throw new Error('wider than the screen');
        const rows = seen('#keys tr[id^="key-"]');
        if (!rows.length) throw new Error('no rows');
        for (const row of rows) {
          const task = row.querySelector('th'), key = row.querySelector('td.k');
          const t = task.getBoundingClientRect(), k = key.getBoundingClientRect();
          if (!task.checkVisibility() || !key.checkVisibility() || !k.width || k.left < t.right || k.right > 390 || Math.abs(k.top - t.top) > 12) {
            throw new Error(`${row.id}: the key is not beside its task`);
          }
          for (const [cell, label] of [['td.vs:not(.blank)', 'VS Code'], ['td.rem', 'Remember']]) {
            const n = row.querySelector(cell);
            if (n?.textContent && (!n.checkVisibility() || !style(n, '::before').content.includes(label) || n.getBoundingClientRect().top < k.top + 8)) {
              throw new Error(`${row.id}: ${label}`);
            }
          }
        }
      } catch (e) { lines.push(`phone ${name}: ${e.message}`); }
      f.remove();
    }
    // Beside the terminal, in a short window, a key row shows without scrolling.
    f = await open(page, 720, 500); d = f.contentDocument;
    if (!(seen('#keys tr[id^="key-"]')[0]?.getBoundingClientRect().top < 480)) lines.push('720x500: no key row without scrolling');
    f.remove();
    // On a phone and beside a terminal, every lazygit panel fits the screen and can be hit with a finger.
    for (const [w, h] of [[390, 844], [720, 500]]) {
      for (const panel of ['all', 'status', 'files', 'branches', 'commits', 'stash', 'diff']) {
        f = await open(`${page}#sheet=lazygit&group=${panel}`, w, h); d = f.contentDocument;
        if (d.documentElement.scrollWidth > w) lines.push(`${w}x${h} ${panel}: wider than the screen`);
        for (const n of seen('.map .choice')) {
          const r = n.getBoundingClientRect();
          if (r.width < 24 || r.height < 24) lines.push(`${w}x${h} ${panel}: ${n.textContent} is too small to hit`);
        }
        f.remove();
      }
    }
    // When a filter hides every match, one button shows as many matches as it promises and keeps the search.
    for (const [lk, word] of [['#sheet=lazygit&group=commits', 'side by side'], ['#group=move', 'lazygit'], ['#sheet=herdr&group=panes', 'sidebar']]) {
      await run(`hidden matches ${lk} ${word}`, lk, async () => {
        tp(word);
        const promised = Number($('[data-unfilter]').textContent.match(/\d+/)[0]);
        await ur(() => ck('[data-unfilter]'));
        eq('rows', seen('#keys tr[id^="key-"]').length, promised); eq('q', $('#q').value, word);
      });
    }
    // Before I press a key that can cost me work, the row says so without a click, and says what undo can do.
    await run('dangerous lazygit keys', '#sheet=lazygit', () => {
      const rows = (panel, key) => seen('#keys tr[id^="key-"]').filter(n => n.closest('.group').querySelector('h2').textContent.trim() === panel
        && [...n.querySelectorAll('td.k kbd')].map(k => k.textContent).join(' ') === key);
      const says = (panel, key, ...words) => {
        const found = rows(panel, key);
        if (!found.length) throw new Error(`no row for ${key} in ${panel}`);
        for (const n of found) for (const w of words) if (!w.test(n.innerText)) throw new Error(`${key} in ${panel} does not say ${w}`);
      };
      for (const [panel, key] of [['Files', 'd'], ['Files', 'D'], ['Branches', 'd'], ['Commits', 'c'], ['Stash', 'd'], ['Diff and staging', 'd']]) {
        says(panel, key, /throws away work/i, /\bz\b/);
      }
      for (const [panel, key] of [['Files', 'A'], ['Commits', 'A'], ['Commits', 'S'], ['Commits', 's'], ['Commits', 'd']]) {
        says(panel, key, /rewrites history/i, /not pushed/);
      }
      for (const [panel, key] of [['Files', 'Space'], ['Files', 'c'], ['Commits', 'y']]) {
        if (rows(panel, key).some(n => /throws away work|rewrites history/i.test(n.innerText))) throw new Error(`${key} in ${panel} warns for nothing`);
      }
    });
    await run('words inside a closed story are found', '#sheet=lazygit', () => {
      if (d.body.innerText.includes('yank')) throw new Error('"yank" shows already: choose a word that only a story has');
      tp('yank');
      if (!seen('#keys tr[id^="key-"]').some(n => n.innerText.includes('Copy commit hash'))) throw new Error('the copy key is not found');
    });
    // Each sheet hints at words of its own, and each of them finds a key.
    for (const name of Object.keys(sheets)) await run(`hint ${name}`, `#sheet=${name}`, () => {
      const words = $('#q').placeholder.split(', ');
      if (words.length < 3) throw new Error(`hint "${$('#q').placeholder}"`);
      for (const w of words) { tp(w); if (!seen('#keys tr[id^="key-"]').length) throw new Error(`"${w}" finds nothing`); }
    });
    await run('grammar', '', () => {
      const a = $('#combo').textContent;
      d.querySelector('#verbs input:not(:checked)').click();
      const b = $('#combo').textContent;
      if (b === a) throw new Error('verb combo');
      d.querySelector('#objects input:not(:checked)').click();
      if ($('#combo').textContent === b) throw new Error('object combo');
    });
    for (const [nm, box, w, ctrl] of [
      ['link', 'week', 'search', '.other-hits [data-switch-sheet="ghostty"]'],
      ['tab', 'story', 'downwards', '#tab-ghostty'],
      ['empty', 'week', 'downwards', '.cross-actions [data-switch-sheet="ghostty"]'],
    ]) await run(`offer ${nm}`, '', async () => {
      ck('#' + box); tp(w);
      const n = Number($(ctrl).textContent.match(/\d+/)[0]);
      await ur(() => ck(ctrl));
      eq('n', seen('#keys tr[id^="key-"]').length, n); eq('bx', bx(), []); eq('ha', ha(), `#sheet=ghostty&q=${w}`);
    });
    await run('filter stays', '', () => { ck('#week'); ck('#tab-ghostty'); eq('bx', bx(), ['week']); eq('ha', ha(), '#sheet=ghostty&week=1'); });
    for (const [w, want] of [['differently', [['differently', false]]], ['clicked', [['clicked', true]]], ['clicked differently', [['differently', false], ['clicked', true]]]]) {
      await run(`excerpt ${w}`, '#sheet=ghostty', () => {
        tp(w);
        eq('hits', seen('#key-gh-paste .story-hit').map(n => [[...n.querySelectorAll('mark')].map(m => m.textContent).join(' '), n.textContent.includes('Untested')]), want);
      });
    }
    for (const ctrl of ['input[name="group"][value="git"]', '#week', '#noserver', '#story']) {
      await run(`back ${ctrl}`, '', async () => { await ur(() => ck(ctrl)); if (d.activeElement !== $(ctrl)) throw new Error('focus'); });
    }
    await run('back two', '', async () => {
      const vs = [vw()];
      for (const b of ['#week', '#story']) { ck(b); vs.push(vw()); }
      for (const [w, i] of [['back', 1], ['back', 0], ['forward', 1], ['forward', 2]]) { eq(w, await go(w), 'in'); eq(w, vw(), vs[i]); }
    });
    for (const [nm, lk, act] of [
      ['Clear', '#q=split&week=1', () => ck('#clear')], ['empty Clear', '#q=nosuchkey', () => ck('.empty .btn')],
      ['Esc', '#q=split', esc], ['Goes-with', '#group=code&open=code-definition', () => ck('[data-see="move-back"]')],
    ]) await run(nm, lk, () => ur(act));
    await run('spaces', '', () => { $('#q').focus(); for (const ch of 'split window') d.execCommand('insertText', false, ch); eq('q', $('#q').value, 'split window'); eq('ha', ha(), '#q=split+window'); });
    await run('typing no entry', '', async () => { tp('split'); tp('window'); eq('b', await go('back'), 'out'); });
    await run('empty Esc', '#h-git', async () => { esc(); eq('ha', ha(), '#h-git'); eq('b', await go('back'), 'out'); });
    await run('story clears sec', '#h-git', () => { ck('#btn-code-definition'); eq('ha', ha(), '#open=code-definition'); });
    await run('see clears sec', '#open=code-definition&section=h-git', () => { ck('[data-see="move-back"]'); eq('ha', ha(), '#open=move-back'); });
    for (const w of ['#open=constructor', '#q=split&open=constructor', '#sheet=constructor', '#sheet=herdr&open=constructor', '#group=constructor']) {
      await run(w, w, () => { if (!vw().rs.length) throw new Error('empty'); eq('op', vw().op, []); });
    }
    await run('bookmark', '#q=split&week=1', () => { eq('q', $('#q').value, 'split'); eq('bx', bx(), ['week']); eq('ha', ha(), '#q=split&week=1'); });
    return lines;
  }

  const work = mkdtempSync(join(tmpdir(), 'cs-chrome-'));
  let browser;
  const result = await new Promise(done => {
    let tm;
    const fin = v => { clearTimeout(tm); done(v); };
    const srv = createServer((req, res) => {
      let b = '';
      req.on('data', c => { b += c; }).on('end', () => { res.end(); srv.close(); if (b) fin(JSON.parse(b)); });
    }).listen(0, '127.0.0.1', () => {
      const r = join(work, 'r.html'), a = `http://127.0.0.1:${srv.address().port}/`;
      writeFileSync(r, `<!doctype html><meta charset="utf-8"><body><script>(${runInBrowser})(${JSON.stringify(pathToFileURL(PAGE).href)},${JSON.stringify(sheets)}).catch(e=>['crash:'+e.message]).then(l=>fetch(${JSON.stringify(a)},{method:'POST',mode:'no-cors',body:JSON.stringify(l)}));</script>`);
      browser = spawn(chrome, ['--headless=new', '--no-sandbox', '--allow-file-access-from-files', `--user-data-dir=${join(work, 'p')}`, '--no-first-run', '--window-size=1600,1000', pathToFileURL(r).href], { stdio: 'ignore' });
    });
    tm = setTimeout(() => { srv.close(); fin(['Chrome timeout']); }, 100000);
  });
  await new Promise(done => { browser.on('exit', done); browser.kill(); });
  rmSync(work, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
  assert.deepEqual(result, []);
});
