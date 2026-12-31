import type { SheetId } from './data/schema';
import { $ } from './elements/dom';
import { initGrammar } from './elements/grammar';
import { ensureNotUnderSticky, motion, scrollAfterNav, scrollToSection, syncStickyOffset, updateActiveToc } from './elements/scroll';
import { initTabs } from './elements/tabs';
import { clearAll } from './elements/table';
import { goTo, setOpen } from './navigate';
import { render } from './render';
import { dispatch, onChange, state } from './state/store';

const target = (e: Event) => e.target as Element;
const modified = (e: MouseEvent) => e.metaKey || e.ctrlKey || e.shiftKey || e.altKey;
const drawer = () => $<HTMLDetailsElement>('toc-drawer');

onChange(render);
initGrammar();
initTabs();

document.addEventListener('click', e => {
  const sw = target(e).closest<HTMLElement>('[data-switch-sheet]');
  if (!sw || modified(e)) return;
  e.preventDefault();
  dispatch({ type: 'sheet', sheet: sw.dataset.switchSheet as SheetId });
  window.scrollTo({ top: 0, behavior: motion() });
});

$<HTMLInputElement>('q').addEventListener('input', e => dispatch({ type: 'search', q: (e.target as HTMLInputElement).value.trim() }));
$('q').addEventListener('keydown', e => {
  if (e.key !== 'Escape') return;
  e.preventDefault();
  dispatch({ type: 'escapeSearch' });
});
for (const name of ['week', 'noserver', 'story'] as const) {
  $(name).addEventListener('change', e => dispatch({ type: 'filter', key: name, value: (e.target as HTMLInputElement).checked }));
}

document.addEventListener('click', e => {
  const jump = target(e).closest<HTMLElement>('a[data-jump]');
  if (!jump || modified(e) || e.button !== 0) return;
  e.preventDefault();
  dispatch({ type: 'section', id: jump.dataset.jump! });
  scrollToSection(jump.dataset.jump!, { focus: true });
});

document.addEventListener('click', e => {
  if (drawer().open && !drawer().contains(target(e))) drawer().open = false;
});
document.addEventListener('keydown', e => {
  if (e.key !== 'Escape' || !drawer().open) return;
  e.preventDefault();
  drawer().open = false;
  drawer().querySelector('summary')!.focus();
});

$('keys').addEventListener('click', e => {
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

document.addEventListener('keydown', e => {
  if (e.key !== 'Escape' || !state.open || e.defaultPrevented) return;
  const at = document.activeElement;
  if (at !== document.body && !$('keys').contains(at)) return;
  e.preventDefault();
  setOpen('', state.open);
});

document.addEventListener('focusin', e => {
  if ($('finder').contains(target(e))) return;
  if (['keys', 'grammar', 'week-panel'].some(id => $(id).contains(target(e)))) ensureNotUnderSticky(target(e));
});

$('clear').addEventListener('click', clearAll);
document.addEventListener('keydown', e => {
  const at = document.activeElement as HTMLInputElement;
  const typing = /^(INPUT|TEXTAREA|SELECT)$/.test(at.tagName) && at.type !== 'radio' && at.type !== 'checkbox';
  if (e.key !== '/' || typing || e.metaKey || e.ctrlKey || e.altKey) return;
  e.preventDefault();
  $<HTMLInputElement>('q').focus();
  $<HTMLInputElement>('q').select();
});

const onHistory = () => { dispatch({ type: 'hash', raw: location.hash.slice(1) }); scrollAfterNav(state); };
window.addEventListener('hashchange', onHistory);
window.addEventListener('popstate', onHistory);

new ResizeObserver(syncStickyOffset).observe($('finder'));
window.addEventListener('resize', () => { syncStickyOffset(); updateActiveToc(); }, { passive: true });
let scrollFrame = 0;
window.addEventListener('scroll', () => {
  scrollFrame ||= requestAnimationFrame(() => { scrollFrame = 0; updateActiveToc(); });
}, { passive: true });

dispatch({ type: 'hash', raw: location.hash.slice(1) });
scrollAfterNav(state, { instant: true });
window.addEventListener('load', () => {
  if (state.section || state.open) requestAnimationFrame(() => scrollAfterNav(state, { instant: true }));
}, { once: true });
