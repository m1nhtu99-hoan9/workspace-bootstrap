import { normalize, reduce } from './reducer';
import { initialState, type Action, type State } from './types';
import { hashForState } from './url';

export type Change = { state: State; notice: string; sheetChanged: boolean };

export let state: State = initialState();
let draw: (change: Change) => void = () => {};
let drawn = false;

export const onChange = (listener: (change: Change) => void) => { draw = listener; };

/** The only place that sets `state`. It draws the page, then writes the address. */
export function dispatch(action: Action) {
  const prev = state, prevHash = hashForState(prev);
  const { state: rawNext, push, notice = '' } = reduce(prev, action);
  const next = normalize(rawNext), nextHash = hashForState(next);
  const sheetChanged = !drawn || next.sheet !== prev.sheet;
  state = next;
  draw({ state, notice, sheetChanged });
  drawn = true;
  if (action.type !== 'hash') {
    const url = nextHash || (location.pathname + location.search);
    const cur = location.hash || (location.pathname + location.search);
    if (push && nextHash !== prevHash && url !== cur) history.pushState(null, '', url);
    else if (url !== cur) history.replaceState(null, '', url);
  }
}
