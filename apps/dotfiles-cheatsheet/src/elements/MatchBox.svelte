<script module lang="ts">
  import type { Row, Sheet } from '../data/types';

  export type Match = { sheet: Sheet; rows: Row[] };
</script>

<script lang="ts">
  import type { Snippet } from 'svelte';
  import { RISK_LABEL } from '../state/search';
  import Highlight from './Highlight.svelte';
  import KeyCaps from './KeyCaps.svelte';

  let {
    title,
    matches,
    words,
    here,
    actions,
  }: {
    title: string;
    matches: Match[];
    words: string[];
    here: boolean;
    actions: Snippet;
  } = $props();

  let items = $derived(
    matches.flatMap(({ sheet: s, rows }) =>
      rows.slice(0, 4).map((r) => {
        const place = (s.places ? s.places[r.group] : s.groupTitles[r.group])!;
        return {
          key: `${s.id}:${r.id}`,
          sheet: s,
          row: r,
          tag: here ? place : s.places ? `${s.name} · ${place}` : s.name,
        };
      }),
    ),
  );
</script>

<div class={here ? 'cross-box found-here' : 'cross-box'}>
  <h2>{title}</h2>
  <ul class="cross-list">
    {#each items as item (item.key)}
      <li class="cross-item">
        <span class="cross-meta">
          <span class="cross-sheet-tag">{item.tag}</span>
          <KeyCaps keys={item.row.keys} {words} sheet={item.sheet} />
          {#if item.row.risk}
            <span class="tag risk">{RISK_LABEL[item.row.risk]}</span>
          {/if}
          <span><Highlight text={item.row.task} {words} /></span>
        </span>
      </li>
    {/each}
  </ul>
  <div class="cross-actions">
    {@render actions()}
  </div>
</div>
