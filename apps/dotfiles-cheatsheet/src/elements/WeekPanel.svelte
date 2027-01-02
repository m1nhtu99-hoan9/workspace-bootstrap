<script lang="ts">
  import type { Sheet } from '../data/types';
  import KeyCaps from './KeyCaps.svelte';
  import LinkIcon from './LinkIcon.svelte';
  import { TEST_IDS } from './test-ids';

  let { sheet }: { sheet: Sheet } = $props();

  let firstRows = $derived(
    sheet.first
      ? sheet.first.map((id) => sheet.rows.find((r) => r.id === id)!)
      : sheet.rows.filter((r) => r.week),
  );
</script>

<section class="panel" id="week-panel" data-testid={TEST_IDS.weekPanel} aria-labelledby="week-h" tabindex="-1">
  <h2 id="week-h">
    <a class="sec-link" href="#week-panel" data-jump="week-panel" aria-label="Link to First week">
      <LinkIcon />
      <span id="week-title-text">{sheet.weekTitle}</span>
    </a>
  </h2>
  <ol class="week-list" id="week-list">
    {#each firstRows as r (r.id)}
      <li>
        <KeyCaps keys={r.keys} words={[]} {sheet} />{' '}{r.task}{#if sheet.places}<span class="place">{' '}{sheet.name} · {sheet.places[r.group]}</span>{/if}
      </li>
    {/each}
  </ol>
</section>
