import type { State } from '../state/types';

export const motion = (): ScrollBehavior => (matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth');

export function stickyHeight() {
  const finder = document.getElementById('finder');
  if (!finder || getComputedStyle(finder).position !== 'sticky') return 0;
  return Math.ceil(finder.getBoundingClientRect().height);
}

export function syncStickyOffset() {
  const h = stickyHeight();
  document.documentElement.style.setProperty('--sticky-offset', (h > 0 ? h + 16 : 16) + 'px');
}

export function updateActiveToc() {
  const offset = Math.max(stickyHeight() + 36, window.innerHeight * 0.36); // the reader looks at the upper third
  const side = document.querySelector('.side');
  const sideSticky = side && getComputedStyle(side).position === 'sticky';
  const selector = sideSticky ? '#keys .group h2[id]' : '#keys .group h2[id], #grammar:not([hidden]), #week-panel';
  const targets = [...document.querySelectorAll(selector)];
  if (!targets.length) {
    for (const a of document.querySelectorAll<HTMLElement>('.toc-list a[data-jump]')) {
      a.removeAttribute('aria-current');
    }
    return;
  }
  let current = targets[0]!.id;
  for (const node of targets) {
    if (node.getBoundingClientRect().top <= offset) current = node.id;
  }
  for (const a of document.querySelectorAll<HTMLElement>('.toc-list a[data-jump]')) {
    if (a.dataset.jump === current) a.setAttribute('aria-current', 'location');
    else a.removeAttribute('aria-current');
  }
}

export function scrollToSection(id: string, { focus = true, instant = false } = {}) {
  const target = document.getElementById(id);
  if (!target) return;
  syncStickyOffset();
  const drawer = document.getElementById('toc-drawer') as HTMLDetailsElement | null;
  if (drawer) drawer.open = false;
  const top = target.getBoundingClientRect().top + window.scrollY - (stickyHeight() + 16);
  window.scrollTo({ top: Math.max(0, top), behavior: instant ? 'auto' : motion() });
  if (focus) (target.querySelector<HTMLElement>('.sec-link') ?? target).focus({ preventScroll: true });
  requestAnimationFrame(updateActiveToc);
}

export function ensureNotUnderSticky(node: Element) {
  const sh = stickyHeight();
  if (!sh) return;
  const { top } = node.getBoundingClientRect();
  if (top < sh + 8) window.scrollBy(0, top - (sh + 16));
}

export function scrollAfterNav(state: State, { instant = false } = {}) {
  if (state.section) scrollToSection(state.section, { focus: false, instant });
  else if (state.open) {
    const tr = document.getElementById('key-' + state.open);
    if (tr) window.scrollTo({ top: Math.max(0, tr.getBoundingClientRect().top + window.scrollY - (stickyHeight() + 24)), behavior: 'auto' });
  }
}
