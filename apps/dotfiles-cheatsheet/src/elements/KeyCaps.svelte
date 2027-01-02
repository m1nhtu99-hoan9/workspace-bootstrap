<script lang="ts">
  import type { Sheet } from '../data/types';
  import { keyPartsExtra, keyPartsNvim } from '../state/key-format';
  import Highlight from './Highlight.svelte';

  let { keys, words, sheet }: { keys: string; words: string[]; sheet: Sheet } = $props();

  let parts = $derived(sheet.extra ? keyPartsExtra(keys, sheet.flatKeys) : keyPartsNvim(keys));
</script>

<span class="keys">{#each parts as part}<kbd class={[sheet.extra && 'mac', part.mod && 'mod'].filter(Boolean).join(' ')}><Highlight text={part.text} {words} /></kbd>{/each}</span>
