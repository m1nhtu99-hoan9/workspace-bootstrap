import { SHEETS } from './data/index';
import { ensureNotUnderSticky, motion, stickyHeight } from './elements/scroll';
import { dispatch, state } from './state/store';

/** Opens or closes a story and keeps the clicked button where it was on screen. */
export function setOpen(id: string, from: string) {
  const before = document.getElementById('btn-' + from)?.getBoundingClientRect().top;
  dispatch({ type: 'open', id });
  const btn = document.getElementById('btn-' + from);
  if (!btn) return;
  if (before !== undefined) window.scrollBy(0, btn.getBoundingClientRect().top - before);
  btn.focus({ preventScroll: true });
  ensureNotUnderSticky(btn);
}

export function goTo(id: string) {
  dispatch({ type: 'goTo', id });
  const target = SHEETS[state.sheet].stories[id]
    ? document.getElementById('btn-' + id)
    : document.querySelector<HTMLElement>(`#key-${id} th`);
  if (!target) return;
  target.focus({ preventScroll: true });
  const desiredTop = Math.max(stickyHeight() + 24, window.innerHeight * 0.35);
  window.scrollBy({ top: target.closest('tr')!.getBoundingClientRect().top - desiredTop, behavior: motion() });
}
