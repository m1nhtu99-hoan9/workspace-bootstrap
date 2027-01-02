<script lang="ts">
  import Highlight from './Highlight.svelte';

  let { text, words }: { text: string; words: string[] } = $props();

  let parts = $derived(text.split('`'));
</script>

{#each parts as part, i}{#if i % 2 === 1}<kbd><Highlight text={part} {words} /></kbd>{:else}<Highlight text={part} {words} />{/if}{/each}
