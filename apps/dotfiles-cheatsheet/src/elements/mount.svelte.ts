import { flushSync, mount } from 'svelte';
import type { Change } from '../state/store';
import { state as initialStoreState } from '../state/store';
import type { State } from '../state/types';
import App from './App.svelte';

export function mountApp(target: HTMLElement) {
  const store = $state<{ state: State; notice: string }>({
    state: initialStoreState,
    notice: '',
  });

  mount(App, { target, props: { store } });

  return function sync(change: Change) {
    flushSync(() => {
      store.state = change.state;
      store.notice = change.notice;
    });
  };
}
