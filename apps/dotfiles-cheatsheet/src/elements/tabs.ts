import { SHEET_ORDER } from '../data/index';
import type { SheetId } from '../data/schema';
import { sheetHits } from '../state/reducer';
import { dispatch } from '../state/store';
import type { State } from '../state/types';
import { $, el } from './dom';
import { TEST_IDS } from './test-ids';

export function selectTab(sheet: SheetId) {
  $('sheet-panel').setAttribute('aria-labelledby', 'tab-' + sheet);
  for (const btn of document.querySelectorAll<HTMLElement>('.sheet-tab')) {
    const active = btn.dataset.sheet === sheet;
    btn.setAttribute('aria-selected', String(active));
    btn.tabIndex = active ? 0 : -1;
  }
}

export function renderBadges(state: State, words: string[]) {
  for (const sid of SHEET_ORDER) {
    const btn = $('tab-' + sid);
    btn.querySelector('.tab-badge')?.remove();
    if (!words.length) continue;
    const n = sheetHits(state, sid, words).length;
    btn.append(el('span', { class: 'tab-badge' + (n ? '' : ' zero'), 'aria-label': `${n} matches`, 'data-testid': TEST_IDS.tabBadge(sid) }, String(n)));
  }
}

export function initTabs() {
  const buttons = [...document.querySelectorAll<HTMLButtonElement>('.sheet-tab')];
  const open = (btn: HTMLButtonElement) => dispatch({ type: 'sheet', sheet: btn.dataset.sheet as SheetId });
  buttons.forEach((btn, idx) => {
    btn.addEventListener('click', () => open(btn));
    btn.addEventListener('keydown', e => {
      const last = buttons.length - 1;
      const moves: Record<string, number> = { ArrowRight: (idx + 1) % buttons.length, ArrowLeft: (idx + last) % buttons.length, Home: 0, End: last };
      const next = moves[e.key];
      if (next === undefined) return;
      e.preventDefault();
      buttons[next]!.focus();
      open(buttons[next]!);
    });
  });
}
