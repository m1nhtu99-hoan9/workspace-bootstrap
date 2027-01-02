<script lang="ts">
  import type { Source } from '../data/schema';
  import type { Row, Sheet, Story } from '../data/types';
  import Highlight from './Highlight.svelte';
  import KeyCaps from './KeyCaps.svelte';
  import RichText from './RichText.svelte';
  import { TEST_IDS } from './test-ids';

  let {
    row: r,
    story,
    words,
    sheet,
  }: {
    row: Row;
    story: Story;
    words: string[];
    sheet: Sheet;
  } = $props();

  const LABEL: Record<Exclude<Source['kind'], 'help' | 'check' | 'herdrDocs' | 'web'>, string> = {
    config: 'This config, ',
    herdrConfig: 'herdr config, ',
    ghosttyKeys: 'Ghostty keys, ',
    manual: 'Manual, ',
    run: 'Seen in ',
    lazygitKeys: 'Default keys, ',
    lazygitConfig: 'Your lazygit config, ',
  };

  function shortWebLabel(url: string) {
    try {
      const u = new URL(url);
      const tail = u.pathname.split('/').filter(Boolean).slice(-2).join('/');
      return u.hostname.replace(/^www\./, '') + (tail ? '/' + tail : '');
    } catch {
      return url;
    }
  }
  let seeRows = $derived(story.see.map((id) => sheet.rows.find((x) => x.id === id)!));
</script>

<tr class="story-row">
  <td colspan={4}>
    <div
      class="story"
      id="story-{r.id}"
      role="region"
      aria-labelledby="btn-{r.id}"
      data-testid={TEST_IDS.storyPanel(r.id)}
    >
      {#if story.text}
        <p class="story-text"><RichText text={story.text} {words} /></p>
      {/if}

      {#if story.moved}
        <dl class="moved">
          {#each story.moved as item}
            <dt>{item.label}</dt>
            <dd class={item.label === 'Untested' ? 'untested' : ''}>
              {#if item.label === 'Untested'}<span class="untested-label">Untested</span>{/if}<RichText text={item.text} {words} />
            </dd>
          {/each}
        </dl>
      {/if}

      {#if story.steps}
        <ol class="steps">
          {#each story.steps as step}
            <li>
              <span class="step-panel">{step.panel}</span><KeyCaps keys={step.keys} {words} {sheet} /><RichText text={step.does} {words} />
            </li>
          {/each}
        </ol>
      {/if}

      {#if story.untested}
        <p class="untested-note">
          <span class="untested-label">Untested</span><Highlight text={story.untested} {words} />
        </p>
      {/if}

      <div class="story-meta">
        {#if story.see.length}
          <div>
            <h3>Goes with</h3>
            <ul class="see">
              {#each seeRows as other (other.id)}
                <li>
                  <button type="button" class="see-btn" data-see={other.id} data-testid={TEST_IDS.storySee(other.id)}>
                    <KeyCaps keys={other.keys} words={[]} {sheet} />{other.task}
                  </button>
                </li>
              {/each}
            </ul>
          </div>
        {/if}

        {#if story.moved && !story.sources.length}
          <div>
            <h3>Source</h3>
            <ul class="sources">
              <li>The words of this row, moved here from the table.</li>
            </ul>
          </div>
        {/if}

        <div>
          <h3>{story.sources.length > 1 ? 'Sources' : 'Source'}</h3>
          <ul class="sources">
            {#each story.sources as src}
              <li>
                {#if src.kind === 'help'}
                  <code>:help {src.ref}</code>{' '}<q>{src.quote}</q>
                {:else if src.kind === 'check'}
                  The key check on this config printed <q>{src.quote}</q>
                {:else if src.kind === 'herdrDocs'}
                  <a href={src.ref} target="_blank" rel="noopener noreferrer">herdr docs: {src.ref.split('/').pop()!.replace(/\.mdx$/, '')}</a>{' '}<q>{src.quote}</q>
                {:else if src.kind === 'web'}
                  <a href={src.ref} target="_blank" rel="noopener noreferrer">{shortWebLabel(src.ref)}</a>{' '}<q>{src.quote}</q>
                {:else}
                  {LABEL[src.kind]}<code>{src.ref}</code>{' '}<q>{src.quote}</q>
                {/if}
              </li>
            {/each}
          </ul>
        </div>

        <div class="story-foot">
          <button type="button" class="btn" data-close={r.id} data-testid={TEST_IDS.storyClose(r.id)}>
            Close story
          </button>
          <span class="small">or press Esc</span>
        </div>
      </div>
    </div>
  </td>
</tr>
