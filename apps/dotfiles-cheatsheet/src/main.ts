import type { SheetId } from './data/schema';
import { mountApp } from './elements/mount.svelte.ts';
import { ensureNotUnderSticky, motion, scrollAfterNav, scrollToSection, syncStickyOffset, updateActiveToc } from './elements/scroll';
import { goTo, setOpen } from './navigate';
import { dispatch, onChange, state } from './state/store';

const target = (e: Event) => e.target as Element;
const modified = (e: MouseEvent) => e.metaKey || e.ctrlKey || e.shiftKey || e.altKey;
const drawer = () => document.getElementById('toc-drawer') as HTMLDetailsElement | null;

const sync = mountApp(document.getElementById('app')!);
onChange(sync);

document.addEventListener('click', (e) => {
  const sw = target(e).closest<HTMLElement>('[data-switch-sheet]');
  if (!sw || modified(e)) return;
  e.preventDefault();
  dispatch({ type: 'sheet', sheet: sw.dataset.switchSheet as SheetId });
  window.scrollTo({ top: 0, behavior: motion() });
});

document.addEventListener('click', (e) => {
  const jump = target(e).closest<HTMLElement>('a[data-jump]');
  if (!jump || modified(e) || e.button !== 0) return;
  e.preventDefault();
  dispatch({ type: 'section', id: jump.dataset.jump! });
  scrollToSection(jump.dataset.jump!, { focus: true });
});

document.addEventListener('click', (e) => {
  const d = drawer();
  if (d?.open && !d.contains(target(e))) d.open = false;
});
document.addEventListener('keydown', (e) => {
  const d = drawer();
  if (e.key !== 'Escape' || !d?.open) return;
  e.preventDefault();
  d.open = false;
  d.querySelector('summary')?.focus();
});

document.addEventListener('click', (e) => {
  const keys = document.getElementById('keys');
  if (!keys?.contains(target(e))) return;
  const see = target(e).closest<HTMLElement>('[data-see]');
  if (see) return goTo(see.dataset.see!);
  const close = target(e).closest<HTMLElement>('[data-close]');
  if (close) return setOpen('', close.dataset.close!);
  const tr = target(e).closest<HTMLElement>('tr.has-story');
  if (!tr) return;
  if (!target(e).closest('.story-btn')) {
    if (target(e).closest('a, button, input')) return;
    if (String(window.getSelection())) return;
  }
  const id = tr.dataset.story!;
  setOpen(state.open === id ? '' : id, id);
});

document.addEventListener('keydown', (e) => {
  if (e.key !== 'Escape' || !state.open || e.defaultPrevented) return;
  const at = document.activeElement;
  const keys = document.getElementById('keys');
  if (at !== document.body && !keys?.contains(at)) return;
  e.preventDefault();
  setOpen('', state.open);
});

document.addEventListener('focusin', (e) => {
  const finder = document.getElementById('finder');
  if (finder?.contains(target(e))) return;
  if (['keys', 'grammar', 'week-panel'].some((id) => document.getElementById(id)?.contains(target(e)))) {
    ensureNotUnderSticky(target(e));
  }
});

document.addEventListener('keydown', (e) => {
  const at = document.activeElement as HTMLInputElement | null;
  const typing = at && /^(INPUT|TEXTAREA|SELECT)$/.test(at.tagName) && at.type !== 'radio' && at.type !== 'checkbox';
  if (e.key !== '/' || typing || e.metaKey || e.ctrlKey || e.altKey) return;
  e.preventDefault();
  const q = document.getElementById('q') as HTMLInputElement | null;
  q?.focus();
  q?.select();
});

const onHistory = () => {
  dispatch({ type: 'hash', raw: location.hash.slice(1) });
  scrollAfterNav(state);
};
window.addEventListener('hashchange', onHistory);
window.addEventListener('popstate', onHistory);

window.addEventListener('resize', () => {
  syncStickyOffset();
  updateActiveToc();
}, { passive: true });

let scrollFrame = 0;
window.addEventListener('scroll', () => {
  scrollFrame ||= requestAnimationFrame(() => {
    scrollFrame = 0;
    updateActiveToc();
  });
}, { passive: true });

dispatch({ type: 'hash', raw: location.hash.slice(1) });
scrollAfterNav(state, { instant: true });
window.addEventListener('load', () => {
  if (state.section || state.open) requestAnimationFrame(() => scrollAfterNav(state, { instant: true }));
}, { once: true });
