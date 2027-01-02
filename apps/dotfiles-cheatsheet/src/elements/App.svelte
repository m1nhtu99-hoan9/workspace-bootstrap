<script lang="ts">
  import { SHEETS, SHEET_ORDER } from '../data/index';
  import { sheetHits } from '../state/reducer';
  import { matchRows, wordsOf } from '../state/search';
  import { dispatch } from '../state/store';
  import type { State } from '../state/types';
  import Finder from './Finder.svelte';
  import Grammar from './Grammar.svelte';
  import KeyTable from './KeyTable.svelte';
  import type { Match } from './MatchBox.svelte';
  import OtherHits from './OtherHits.svelte';
  import { syncStickyOffset, updateActiveToc } from './scroll';
  import Tabs from './Tabs.svelte';
  import { TEST_IDS } from './test-ids';
  import TocList from './TocList.svelte';
  import WeekPanel from './WeekPanel.svelte';

  let { store }: { store: { state: State; notice: string } } = $props();

  let s = $derived(store.state);
  let notice = $derived(store.notice);
  let sheet = $derived(SHEETS[s.sheet]);
  let words = $derived(wordsOf(s.q));
  let shown = $derived(matchRows(words, sheet, s));

  let others: Match[] = $derived(
    words.length
      ? SHEET_ORDER.filter((id) => id !== s.sheet)
          .map((id) => ({ sheet: SHEETS[id], rows: sheetHits(s, id, words).map((h) => h.row) }))
          .filter((x) => x.rows.length > 0)
      : [],
  );

  let counts = $derived.by(() => {
    const out: Record<string, number> = {};
    for (const [g] of sheet.groups.slice(1)) {
      out[g] = shown.filter((h) => h.row.group === g).length;
    }
    return out;
  });

  function clearAll() {
    dispatch({ type: 'clear' });
    document.getElementById('q')?.focus();
  }

  $effect(() => {
    document.body.dataset.sheet = sheet.id;
    document.title = `${sheet.name}: keys by task`;
  });

  $effect(() => {
    // Re-sync sticky offset and active TOC whenever the rendered sections change.
    void sheet.id;
    void shown.length;
    syncStickyOffset();
    updateActiveToc();
  });

  $effect(() => {
    const finder = document.getElementById('finder');
    if (!finder) return;
    const ro = new ResizeObserver(syncStickyOffset);
    ro.observe(finder);
    return () => ro.disconnect();
  });
</script>

<a class="skip" href="#keys">Skip to the keys</a>

<header class="bar">
  <div class="container bar-inner">
    <div class="bar-head">
      <h1>Keys by task</h1>
      <Tabs state={s} {words} />
      <div class="bar-actions">
        <details class="toc-drawer" id="toc-drawer" data-testid={TEST_IDS.tocDrawer}>
          <summary>On this page</summary>
          <nav class="toc-drawer-panel" aria-label="On this page (compact)">
            <TocList id="toc-list-mobile" {counts} {sheet} />
          </nav>
        </details>
        <a class="bar-link" id="grammar-jump" href="#grammar" data-jump="grammar" hidden={sheet.extra}>
          How keys combine
        </a>
      </div>
    </div>
    <p class="bar-sub" id="sheet-intro">
      {#if sheet.introHtml}
        {@html sheet.introHtml}
      {:else}
        {sheet.introText}
      {/if}
    </p>
  </div>
</header>

<!-- svelte-ignore a11y_no_noninteractive_element_to_interactive_role -->
<main class="container layout" id="sheet-panel" role="tabpanel" aria-labelledby="tab-{s.sheet}">
  <nav class="toc-rail" data-testid={TEST_IDS.tocDesktop} aria-label="On this page">
    <p class="toc-eyebrow">On this page</p>
    <TocList id="toc-list-desktop" {counts} {sheet} desktop={true} />
  </nav>

  <div class="primary">
    <Finder state={s} {sheet} {shown} {notice} onClear={clearAll} />
    <OtherHits matches={shown.length ? others : []} />
    <KeyTable state={s} {sheet} {words} {shown} {others} onClear={clearAll} />
  </div>

  <aside class="side" aria-label="Learning">
    <Grammar hidden={sheet.extra} />
    <WeekPanel {sheet} />
  </aside>
</main>

<footer class="foot">
  <div class="container" id="foot-copy">
    {#each sheet.footer as text, i}
      <p id={i === 0 ? 'checked' : undefined}>{text}</p>
    {/each}
  </div>
</footer>
