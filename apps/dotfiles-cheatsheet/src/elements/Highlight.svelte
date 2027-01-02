<script lang="ts">
  import { markRanges } from '../state/search';

  let { text, words }: { text: string; words: string[] } = $props();

  let parts = $derived.by(() => {
    const out: { text: string; mark: boolean }[] = [];
    let pos = 0;
    for (const [s, e] of markRanges(text, words)) {
      if (s > pos) out.push({ text: text.slice(pos, s), mark: false });
      out.push({ text: text.slice(s, e), mark: true });
      pos = e;
    }
    if (pos < text.length) out.push({ text: text.slice(pos), mark: false });
    return out;
  });
</script>

{#each parts as part}{#if part.mark}<mark>{part.text}</mark>{:else}{part.text}{/if}{/each}
