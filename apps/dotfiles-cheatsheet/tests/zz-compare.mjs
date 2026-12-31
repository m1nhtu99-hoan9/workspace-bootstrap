import { chromium } from '@playwright/test';
import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';
const pages = { old: pathToFileURL(resolve('../../dotfiles/nvim/docs/cheatsheet.html')).href, new: pathToFileURL(resolve('dist/index.html')).href };
const sizes = [[1440, 900], [1100, 900], [720, 900], [720, 500], [390, 844]];
const views = ['', '#sheet=lazygit', '#sheet=herdr', '#sheet=ghostty',
  '#open=code-definition', '#sheet=lazygit&open=lg-rec-fix-last', '#open=STORY_herdr', '#open=STORY_ghostty',
  '#q=split', '#sheet=lazygit&q=stash', '#sheet=herdr&q=pane', '#sheet=ghostty&q=word', '#q=stash&group=move', '#h-git', '#grammar'];
const b = await chromium.launch();
const ctx = await b.newContext({ reducedMotion: 'reduce' });
const page = await ctx.newPage();
const errors = [], requests = [];
page.on('pageerror', e => errors.push(e.message));
page.on('request', r => { if (!r.url().startsWith('file:') && !r.url().startsWith('data:')) requests.push(r.url()); });
await ctx.setOffline(true);
const snap = () => page.evaluate(() => {
  const boxes = {};
  for (const sel of ['.bar', 'h1', '.sheet-tabs', '#sheet-intro', '.toc-rail', '#finder', '#q', '#groups', '.row-tools', '#other-hits', '#keys', '.side', '#grammar', '#week-panel', '.foot', '.story', '.empty', '.group h2', '#keys table', '#keys tbody tr', '#keys kbd', '.story-btn', '.toc-list a'])
    [...document.querySelectorAll(sel)].forEach((n, i) => { const r = n.getBoundingClientRect(); boxes[sel + ' ' + i] = [r.x, r.y, r.width, r.height]; });
  const style = [...document.querySelectorAll('body, h1, .sheet-tab, #q, #keys th, #keys td, kbd, .tag, .btn, .story, .choice span, mark, .undo-note, .untested-label')]
    .map(n => { const s = getComputedStyle(n); return [s.color, s.backgroundColor, s.borderTopColor, s.borderTopStyle, s.borderTopWidth, s.fontSize, s.fontWeight, s.fontFamily, s.boxShadow, s.outlineStyle].join('|'); });
  return { text: document.body.innerText, boxes, style, y: scrollY, h: document.documentElement.scrollHeight, hash: location.hash, focus: document.activeElement?.tagName };
});
await page.goto(pages.new);
const stories = await page.evaluate(() => 0);
const manifest = JSON.parse((await import('node:fs')).readFileSync('data.manifest.json', 'utf8'));
let diffs = 0, checked = 0;
for (const [w, h] of sizes) {
  await page.setViewportSize({ width: w, height: h });
  for (let view of views) {
    view = view.replace(/STORY_(\w+)/, (_, s) => Object.keys(manifest.sheets[s].stories)[0]);
    const got = {};
    for (const [name, url] of Object.entries(pages)) {
      await page.goto('about:blank');
      await page.goto(url + view);
      await page.waitForTimeout(150);
      got[name] = await snap();
      if (w === 1440 || w === 390 || w === 720) await page.screenshot({ path: `${process.env.TMPDIR}/shots/${w}x${h}-${views.findIndex(v => v.split('=')[0] === view.split('=')[0] && v.slice(0, 9) === view.slice(0, 9))}${view.replace(/\W+/g, '_')}-${name}.png` });
    }
    checked++;
    const out = [];
    const { old: a, new: n } = got;
    for (const k of ['text', 'hash', 'focus']) if (a[k] !== n[k]) { let i = 0; while (a[k][i] === n[k][i]) i++; out.push(`${k}: old «${a[k].slice(i - 30, i + 60)}» new «${n[k].slice(i - 30, i + 60)}»`); }
    for (const k of ['y', 'h']) if (Math.abs(a[k] - n[k]) > 2) out.push(`${k}: ${a[k]} -> ${n[k]}`);
    const keys = new Set([...Object.keys(a.boxes), ...Object.keys(n.boxes)]);
    const moved = [...keys].filter(k => !a.boxes[k] || !n.boxes[k] || a.boxes[k].some((v, i) => Math.abs(v - n.boxes[k][i]) > 2));
    if (moved.length) out.push(`${moved.length} boxes: ${moved.slice(0, 3).map(k => `${k} ${a.boxes[k]?.map(Math.round)} -> ${n.boxes[k]?.map(Math.round)}`).join('; ')}`);
    const st = a.style.findIndex((v, i) => v !== n.style[i]);
    if (st >= 0 || a.style.length !== n.style.length) out.push(`style ${st}: ${a.style[st]} -> ${n.style[st]}`);
    if (out.length) { diffs++; if (diffs <= 8) console.log(`${w}x${h} ${view}\n  ` + out.join('\n  ')); }
  }
}
console.log({ checked, diffs, errors: errors.slice(0, 3), requests: requests.slice(0, 3) });
await b.close();
