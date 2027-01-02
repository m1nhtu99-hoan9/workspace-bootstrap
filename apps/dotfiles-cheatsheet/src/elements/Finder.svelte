<script lang="ts">
  import type { Sheet } from '../data/types';
  import { groupChoices, storyFilterHelps } from '../state/lookup';
  import type { Hit } from '../state/search';
  import { dispatch } from '../state/store';
  import { hasFilters, type State } from '../state/types';
  import { TEST_IDS } from './test-ids';

  let {
    state: s,
    sheet,
    shown,
    notice,
    onClear,
  }: {
    state: State;
    sheet: Sheet;
    shown: Hit[];
    notice: string;
    onClear: () => void;
  } = $props();

  let searchEl: HTMLInputElement | undefined = $state();

  // Keep outer spaces intact while the user types the next word.
  $effect(() => {
    if (!searchEl) return;
    if (!s.q || searchEl.value.trim() !== s.q) searchEl.value = s.q;
  });

  let summaryText = $derived(sheet.summary?.[s.group] || '');
  let items = $derived(
    sheet.map
      ? [
          { value: sheet.groups[0]![0], label: sheet.groups[0]![1], num: null as string | null },
          ...sheet.map.map(([id, num, name]) => ({ value: id, label: name, num })),
        ]
      : groupChoices(sheet).map(([value, label]) => ({ value, label, num: null as string | null })),
  );

  let scope = $derived.by(() => {
    const out: string[] = [];
    if (s.q) out.push(`for “${s.q}”`);
    if (s.group !== 'all') {
      out.push(`in ${sheet.groupTitles[s.group]}${sheet.shared ? ' and ' + sheet.groupTitles[sheet.shared] : ''}`);
    }
    if (s.week) out.push('to learn this week');
    if (s.noserver) out.push('without a server');
    if (s.story) out.push('with a story');
    return out;
  });

  let viaStory = $derived(shown.filter((h) => h.storyOnly).length);
</script>

<section class="finder" id="finder" data-testid={TEST_IDS.finder} aria-label="Find a key">
  <div class="search">
    <label for="q">What do you want to do?</label>
    <div class="search-row">
      <input
        bind:this={searchEl}
        id="q"
        data-testid={TEST_IDS.searchInput}
        name="q"
        type="search"
        autocomplete="off"
        spellcheck="false"
        aria-describedby="q-hint"
        placeholder={sheet.hint}
        oninput={(e) => dispatch({ type: 'search', q: e.currentTarget.value.trim() })}
        onkeydown={(e) => {
          if (e.key !== 'Escape') return;
          e.preventDefault();
          dispatch({ type: 'escapeSearch' });
        }}
      />
      <span class="hint" id="q-hint">Press <kbd>/</kbd> to search, <kbd class="mod">Esc</kbd> to clear</span>
    </div>
  </div>

  <fieldset id="group-set" class={sheet.map ? 'map-set' : undefined}>
    <legend id="group-legend">{sheet.map ? 'Panel' : 'Group'}</legend>
    <div
      class={['choices', sheet.map && 'map']}
      id="groups"
      data-testid={TEST_IDS.groupChoices}
      data-all={String(s.group === 'all')}
    >
      {#each items as item, idx (item.value)}
        <label
          class={item.value === 'all' ? 'choice choice-all' : 'choice'}
          data-box={item.value}
          data-testid={TEST_IDS.groupChoice(item.value)}
        >
          <input
            type="radio"
            name="group"
            value={item.value}
            checked={s.group === item.value}
            onchange={() => dispatch({ type: 'filter', key: 'group', value: item.value })}
          />
          <span>{#if item.num !== null}<b class="mapnum">{item.num}</b>{/if}{item.label}</span>
        </label>
        {#if idx === 0}
          <span class="choice-sep" aria-hidden="true"></span>
        {/if}
      {/each}
    </div>
  </fieldset>

  <p class="panel-summary" id="panel-summary" data-testid={TEST_IDS.panelSummary} hidden={!summaryText}>
    {summaryText}
  </p>

  <div class="row-tools">
    <label class="check">
      <input
        type="checkbox"
        id="week"
        data-testid={TEST_IDS.filterWeek}
        checked={s.week}
        onchange={(e) => dispatch({ type: 'filter', key: 'week', value: e.currentTarget.checked })}
      /> Learn this week
    </label>
    <label class="check" id="noserver-wrap" hidden={sheet.extra}>
      <input
        type="checkbox"
        id="noserver"
        data-testid={TEST_IDS.filterNoServer}
        checked={s.noserver}
        onchange={(e) => dispatch({ type: 'filter', key: 'noserver', value: e.currentTarget.checked })}
      /> Hide keys that need a language server
    </label>
    <label class="check" id="story-wrap" hidden={!storyFilterHelps(sheet)}>
      <input
        type="checkbox"
        id="story"
        data-testid={TEST_IDS.filterStory}
        checked={s.story}
        onchange={(e) => dispatch({ type: 'filter', key: 'story', value: e.currentTarget.checked })}
      /> Only keys with a story
    </label>
    <button type="button" class="btn" id="clear" data-testid={TEST_IDS.clearFilters} disabled={!hasFilters(s)} onclick={onClear}>
      Clear
    </button>
    <p class="status" id="count" data-testid={TEST_IDS.resultCount} aria-live="polite">
      <strong>{shown.length} of {sheet.rows.length}</strong>{' '}keys{scope.length ? ' ' + scope.join(', ') : ''}{viaStory ? `, ${viaStory} found by words in their story` : ''}{notice ? `. ${notice}` : ''}
    </p>
  </div>
</section>
