<script lang="ts">
  import type { Match } from './MatchBox.svelte';
  import { TEST_IDS } from './test-ids';

  let { matches }: { matches: Match[] } = $props();
</script>

<div id="other-hits" data-testid={TEST_IDS.otherHitsBar} class="other-hits" hidden={!matches.length}>
  {#if matches.length}
    <span>Also matches on </span>
    {#each matches as { sheet: s, rows } (s.id)}
      <button
        type="button"
        class="other-hits-btn"
        data-switch-sheet={s.id}
        data-testid={TEST_IDS.otherHitsSwitch(s.id)}
      >
        {s.name} ({rows.length})
      </button>
    {/each}
  {/if}
</div>
