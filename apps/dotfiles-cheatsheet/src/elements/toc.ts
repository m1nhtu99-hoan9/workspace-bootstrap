import type { Sheet } from '../data/types';
import { $, el } from './dom';
import { updateActiveToc } from './scroll';
import { TEST_IDS } from './test-ids';

export function renderToc(counts: Record<string, number>, sheet: Sheet) {
  for (const id of ['toc-list-desktop', 'toc-list-mobile']) {
    const ul = $(id);
    ul.replaceChildren();
    const link = (jump: string, label: string, n?: number) => ul.append(el('li', null,
      el('a', { href: '#' + jump, 'data-jump': jump, ...(id === 'toc-list-desktop' ? { 'data-testid': TEST_IDS.tocLink(jump) } : {}) },
        el('span', null, label), n ? el('span', { class: 'toc-count' }, String(n)) : null)));
    let anyGroup = false;
    for (const [g, label] of sheet.groups.slice(1)) {
      const n = counts[g] || 0;
      if (!n) continue;
      anyGroup = true;
      link(sheet.sectionPrefix + g, label, n);
    }
    if (anyGroup) ul.append(el('li', { class: 'toc-sep', 'aria-hidden': 'true' }));
    if (!sheet.extra) link('grammar', 'How keys combine');
    link('week-panel', sheet.weekTitle);
  }
  updateActiveToc();
}
