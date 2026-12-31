import type { Source } from '../data/schema';
import type { Row, Sheet, Story } from '../data/types';
import { el, highlight, renderKeys, richText } from './dom';
import { TEST_IDS } from './test-ids';

function shortWebLabel(url: string) {
  try {
    const u = new URL(url);
    const tail = u.pathname.split('/').filter(Boolean).slice(-2).join('/');
    return u.hostname.replace(/^www\./, '') + (tail ? '/' + tail : '');
  } catch { return url; }
}

const LABEL: Record<Exclude<Source['kind'], 'help' | 'check' | 'herdrDocs' | 'web'>, string> = {
  config: 'This config, ', herdrConfig: 'herdr config, ', ghosttyKeys: 'Ghostty keys, ', manual: 'Manual, ', run: 'Seen in ',
  lazygitKeys: 'Default keys, ', lazygitConfig: 'Your lazygit config, ',
};

const external = (href: string, label: string) => el('a', { href, target: '_blank', rel: 'noopener noreferrer' }, label);

function sourceItem({ kind, ref, quote }: Source) {
  const q = el('q', null, quote);
  switch (kind) {
    case 'help': return el('li', null, el('code', null, ':help ' + ref), ' ', q);
    case 'check': return el('li', null, 'The key check on this config printed ', q);
    case 'herdrDocs': return el('li', null, external(ref, 'herdr docs: ' + ref.split('/').pop()!.replace(/\.mdx$/, '')), ' ', q);
    case 'web': return el('li', null, external(ref, shortWebLabel(ref)), ' ', q);
    default: return el('li', null, LABEL[kind], el('code', null, ref), ' ', q);
  }
}

const untestedLabel = () => el('span', { class: 'untested-label' }, 'Untested');

export function untestedNote(text: string, words: string[]) {
  return highlight(el('p', { class: 'untested-note' }, untestedLabel()), text, words);
}

export function storyRow(r: Row, story: Story, words: string[], sheet: Sheet) {
  const box = el('div', { class: 'story', id: 'story-' + r.id, role: 'region', 'aria-labelledby': 'btn-' + r.id, 'data-testid': TEST_IDS.storyPanel(r.id) });
  if (story.text) box.append(richText(el('p', { class: 'story-text' }), story.text, words));
  if (story.moved) {
    box.append(el('dl', { class: 'moved' }, ...story.moved.flatMap(({ label, text }) => [
      el('dt', null, label),
      richText(el('dd', { class: label === 'Untested' ? 'untested' : '' }, label === 'Untested' ? untestedLabel() : null), text, words),
    ])));
  }
  if (story.steps) {
    box.append(el('ol', { class: 'steps' }, ...story.steps.map(s => richText(
      el('li', null, el('span', { class: 'step-panel' }, s.panel), renderKeys(s.keys, words, sheet)), s.does, words))));
  }
  if (story.untested) box.append(untestedNote(story.untested, words));
  const meta = el('div', { class: 'story-meta' });
  if (story.see.length) {
    const list = el('ul', { class: 'see' });
    for (const id of story.see) {
      const other = sheet.rows.find(x => x.id === id)!;
      const b = el('button', { type: 'button', class: 'see-btn', 'data-see': id, 'data-testid': TEST_IDS.storySee(id) },
        renderKeys(other.keys, [], sheet), other.task);
      list.append(el('li', null, b));
    }
    meta.append(el('div', null, el('h3', null, 'Goes with'), list));
  }
  if (story.moved && !story.sources.length) {
    meta.append(el('div', null, el('h3', null, 'Source'), el('ul', { class: 'sources' }, el('li', null, 'The words of this row, moved here from the table.'))));
  }
  meta.append(el('div', null, el('h3', null, story.sources.length > 1 ? 'Sources' : 'Source'), el('ul', { class: 'sources' }, ...story.sources.map(sourceItem))));
  const close = el('button', { type: 'button', class: 'btn', 'data-close': r.id, 'data-testid': TEST_IDS.storyClose(r.id) }, 'Close story');
  meta.append(el('div', { class: 'story-foot' }, close, el('span', { class: 'small' }, 'or press Esc')));
  box.append(meta);
  return el('tr', { class: 'story-row' }, el('td', { colspan: '4' }, box));
}
