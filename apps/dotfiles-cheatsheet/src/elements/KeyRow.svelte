<script lang="ts">
  import type { Sheet } from '../data/types';
  import { RISK_LABEL, snippet, type Hit } from '../state/search';
  import Highlight from './Highlight.svelte';
  import KeyCaps from './KeyCaps.svelte';
  import RichText from './RichText.svelte';
  import StoryRow from './StoryRow.svelte';
  import { TEST_IDS } from './test-ids';

  const MODE_LABEL: Record<string, string> = {
    i: 'while typing',
    x: 'with a selection',
    o: 'after a verb',
  };

  let {
    hit,
    words,
    sheet,
    openId,
  }: {
    hit: Hit;
    words: string[];
    sheet: Sheet;
    openId: string;
  } = $props();

  let r = $derived(hit.row);
  let story = $derived(sheet.stories[r.id]);
  let open = $derived(openId === r.id);
  let rowClass = $derived([story ? 'has-story' : '', open ? 'is-open' : ''].filter(Boolean).join(' ') || undefined);
  let hasTags = $derived(
    Boolean(r.risk || r.week || r.server || r.lang === 'clojure' || (r.mode && MODE_LABEL[r.mode])),
  );
  let linkParts = $derived.by(() => {
    if (!r.link || !r.note) return null;
    const [before = '', rest = ''] = r.note.split(r.link.text);
    return { before, rest, link: r.link };
  });
  let hasNote = $derived(Boolean(r.line || linkParts || r.note || r.undo || r.untested));
</script>

<tr
  id="key-{r.id}"
  class={rowClass}
  data-story={story ? r.id : undefined}
  data-testid={TEST_IDS.keyRow(r.id)}
>
  <th scope="row" tabindex={-1}>
    {#if story}
      <button
        type="button"
        class="story-btn"
        id="btn-{r.id}"
        aria-expanded={open}
        aria-controls="story-{r.id}"
        data-testid={TEST_IDS.storyToggle(r.id)}
      >
        <span class="task"><Highlight text={r.task} {words} /></span><span class="cue">story</span>
      </button>
    {:else}
      <Highlight text={r.task} {words} />
    {/if}

    {#if hasTags}
      <span class="tags">
        {#if r.risk}<span class="tag risk">{RISK_LABEL[r.risk]}</span>{/if}
        {#if r.week}<span class="tag week">this week</span>{/if}
        {#if r.server}<span class="tag server">server: Lua, Clojure, Terraform, TypeScript</span>{/if}
        {#if r.lang === 'clojure'}<span class="tag clojure">Clojure only</span>{/if}
        {#if r.mode && MODE_LABEL[r.mode]}<span class="tag mode">{MODE_LABEL[r.mode]}</span>{/if}
      </span>
    {/if}

    {#if !open && story && hit.plainWord}
      <p class="story-hit">
        <b>In its story:</b>{' '}<RichText text={snippet(story.plain, hit.plainWord)} {words} />
      </p>
    {/if}
    {#if !open && story?.untested && hit.untestedWord}
      <p class="story-hit">
        <b>In its story:</b>{' '}<span class="untested-label">Untested</span><RichText text={snippet(story.untested, hit.untestedWord)} {words} />
      </p>
    {/if}
  </th>

  <td class={r.risk ? 'k is-risk' : 'k'}>
    <KeyCaps keys={r.keys} {words} {sheet} />
  </td>

  {#if sheet.extra}
    <td class="rem">
      {#if r.remember && !r.line}
        <Highlight text={r.remember} {words} />
      {/if}
    </td>
  {:else}
    <td class={r.vscode ? 'vs' : 'vs blank'}>
      {#if r.vscode}
        <Highlight text={r.vscode} {words} />
      {:else}
        <span class="none">none</span>
      {/if}
    </td>
  {/if}

  <td class={hasNote ? 'note' : 'note is-empty'}>
    {#if hasNote}
      {#if r.line}
        <Highlight text={r.line} {words} />
        <p class="undo-note"><span class="none"></span></p>
      {:else if linkParts}
        <Highlight text={linkParts.before} {words} /><a
          class="note-link"
          href="#sheet={linkParts.link.sheet}"
          data-switch-sheet={linkParts.link.sheet}
        ><Highlight text={linkParts.link.text} {words} /></a><Highlight text={linkParts.rest} {words} />
      {:else if r.note}
        <Highlight text={r.note} {words} />
      {/if}

      {#if r.undo && !r.line}
        <p class="undo-note"><Highlight text={r.undo} {words} /></p>
      {/if}
      {#if r.untested}
        <p class="untested-note">
          <span class="untested-label">Untested</span><Highlight text={r.untested} {words} />
        </p>
      {/if}
    {/if}
  </td>
</tr>

{#if open && story}
  <StoryRow row={r} {story} {words} {sheet} />
{/if}
