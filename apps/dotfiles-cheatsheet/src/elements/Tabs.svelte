<script lang="ts">
  import { SHEETS, SHEET_ORDER } from '../data/index';
  import type { SheetId } from '../data/schema';
  import { sheetHits } from '../state/reducer';
  import { dispatch } from '../state/store';
  import type { State } from '../state/types';
  import { TEST_IDS } from './test-ids';

  let { state: s, words }: { state: State; words: string[] } = $props();
  let buttons: HTMLButtonElement[] = [];

  let tabs = $derived(
    SHEET_ORDER.map((sid) => ({
      sid,
      name: SHEETS[sid].name,
      active: sid === s.sheet,
      hits: words.length ? sheetHits(s, sid, words).length : null,
    })),
  );

  function open(sid: SheetId) {
    dispatch({ type: 'sheet', sheet: sid });
  }

  function onKeydown(idx: number, e: KeyboardEvent) {
    const last = SHEET_ORDER.length - 1;
    const moves: Record<string, number> = {
      ArrowRight: (idx + 1) % SHEET_ORDER.length,
      ArrowLeft: (idx + last) % SHEET_ORDER.length,
      Home: 0,
      End: last,
    };
    const nextIdx = moves[e.key];
    if (nextIdx === undefined) return;
    e.preventDefault();
    buttons[nextIdx]?.focus();
    open(SHEET_ORDER[nextIdx]!);
  }
</script>

<div class="sheet-tabs" data-testid={TEST_IDS.sheetTabs} role="tablist" aria-label="Cheatsheet">
  {#each tabs as tab, idx (tab.sid)}
    <button
      bind:this={buttons[idx]}
      type="button"
      class="sheet-tab"
      role="tab"
      id="tab-{tab.sid}"
      data-testid={TEST_IDS.sheetTab(tab.sid)}
      data-sheet={tab.sid}
      aria-selected={tab.active}
      aria-controls="sheet-panel"
      tabindex={tab.active ? 0 : -1}
      onclick={() => open(tab.sid)}
      onkeydown={(e) => onKeydown(idx, e)}
    >
      {tab.name}
      {#if tab.hits !== null}
        <span
          class={['tab-badge', tab.hits === 0 && 'zero']}
          aria-label="{tab.hits} matches"
          data-testid={TEST_IDS.tabBadge(tab.sid)}
        >
          {tab.hits}
        </span>
      {/if}
    </button>
  {/each}
</div>
