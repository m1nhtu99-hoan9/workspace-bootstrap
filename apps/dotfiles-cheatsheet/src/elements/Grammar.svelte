<script lang="ts">
  import { GRAMMAR } from '../data/grammar';
  import LinkIcon from './LinkIcon.svelte';
  import { TEST_IDS } from './test-ids';

  let { hidden }: { hidden: boolean } = $props();

  let verbKey = $state('c');
  let objectKey = $state('iw');

  let v = $derived(GRAMMAR.verbs.find((x) => x.key === verbKey)!);
  let o = $derived(GRAMMAR.objects.find((x) => x.key === objectKey)!);
  let extra = $derived(
    v.key === 'gc' || v.key === '>'
      ? 'Comment and indent work on whole lines, so the object picks the lines.'
      : 'Then press . to do the same again somewhere else.',
  );
</script>

<section class="panel" id="grammar" data-testid={TEST_IDS.grammarPanel} aria-labelledby="grammar-h" tabindex="-1" {hidden}>
  <h2 id="grammar-h">
    <a class="sec-link" href="#grammar" data-jump="grammar" aria-label="Link to How keys combine">
      <LinkIcon />
      <span>How keys combine</span>
    </a>
  </h2>
  <p>Most edits are a verb, then an object: <kbd>c</kbd> change plus <kbd>iw</kbd> inside word is <kbd>ciw</kbd>. Learn six verbs and eight objects and you know 48 edits. Press a verb twice for the whole line: <kbd>dd</kbd>, <kbd>yy</kbd>, <kbd>gcc</kbd>.</p>
  <fieldset>
    <legend>Verb</legend>
    <div class="choices" id="verbs">
      {#each GRAMMAR.verbs as item (item.key)}
        <label class="choice">
          <input type="radio" name="verb" value={item.key} checked={verbKey === item.key} onchange={() => (verbKey = item.key)} />
          <span>{item.key}</span>
        </label>
      {/each}
    </div>
  </fieldset>
  <fieldset>
    <legend>Object</legend>
    <div class="choices" id="objects">
      {#each GRAMMAR.objects as item (item.key)}
        <label class="choice">
          <input type="radio" name="object" value={item.key} checked={objectKey === item.key} onchange={() => (objectKey = item.key)} />
          <span>{item.key}</span>
        </label>
      {/each}
    </div>
  </fieldset>
  <div class="result" aria-live="polite" id="combo" data-testid={TEST_IDS.grammarCombo}>
    <span class="big">{v.key}{o.key}</span>
    <p>{v.say} {o.say}.</p>
    <span class="small">{extra}</span>
  </div>
</section>
