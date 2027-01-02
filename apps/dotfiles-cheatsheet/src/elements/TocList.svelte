<script lang="ts">
  import type { Sheet } from '../data/types';
  import { TEST_IDS } from './test-ids';

  let {
    id,
    counts,
    sheet,
    desktop = false,
  }: {
    id: string;
    counts: Record<string, number>;
    sheet: Sheet;
    desktop?: boolean;
  } = $props();

  let groupItems = $derived(
    sheet.groups
      .slice(1)
      .map(([g, label]) => ({ jump: sheet.sectionPrefix + g, label, n: counts[g] || 0 }))
      .filter((x) => x.n > 0),
  );
</script>

<ul class="toc-list" {id}>
  {#each groupItems as item (item.jump)}
    <li>
      <a href="#{item.jump}" data-jump={item.jump} data-testid={desktop ? TEST_IDS.tocLink(item.jump) : undefined}>
        <span>{item.label}</span>
        <span class="toc-count">{item.n}</span>
      </a>
    </li>
  {/each}
  {#if groupItems.length > 0}
    <li class="toc-sep" aria-hidden="true"></li>
  {/if}
  {#if !sheet.extra}
    <li>
      <a href="#grammar" data-jump="grammar" data-testid={desktop ? TEST_IDS.tocLink('grammar') : undefined}>
        <span>How keys combine</span>
      </a>
    </li>
  {/if}
  <li>
    <a href="#week-panel" data-jump="week-panel" data-testid={desktop ? TEST_IDS.tocLink('week-panel') : undefined}>
      <span>{sheet.weekTitle}</span>
    </a>
  </li>
</ul>
