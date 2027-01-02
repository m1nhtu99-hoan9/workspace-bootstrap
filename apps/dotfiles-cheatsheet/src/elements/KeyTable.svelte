<script lang="ts">
  import type { Sheet } from '../data/types';
  import { sheetHits } from '../state/reducer';
  import type { Hit } from '../state/search';
  import { dispatch } from '../state/store';
  import type { State } from '../state/types';
  import KeyRow from './KeyRow.svelte';
  import LinkIcon from './LinkIcon.svelte';
  import MatchBox, { type Match } from './MatchBox.svelte';
  import { TEST_IDS } from './test-ids';

  let {
    state: s,
    sheet,
    words,
    shown,
    others,
    onClear,
  }: {
    state: State;
    sheet: Sheet;
    words: string[];
    shown: Hit[];
    others: Match[];
    onClear: () => void;
  } = $props();

  const countText = (n: number) => `${n} ${n === 1 ? 'match' : 'matches'}`;

  let hidden = $derived(
    !shown.length && words.length ? sheetHits(s, sheet.id, words).map((h) => h.row) : [],
  );

  let emptyWhat = $derived(
    s.q ? `No key matches “${s.q}” on ${sheet.name}` : `No key matches these filters on ${sheet.name}`,
  );

  let onlyGroup = $derived(s.group !== 'all' && !s.week && !s.noserver && !s.story);
  let hiddenWhere = $derived(onlyGroup ? `in ${sheet.groupTitles[s.group]}` : 'with these filters');
  let hiddenEvery = $derived(onlyGroup ? `in ${sheet.groups[0]![1]}` : 'without filters');

  let othersSummary = $derived(others.map((x) => `${x.rows.length} on ${x.sheet.name}`).join(' and '));
  let othersOne = $derived(others.length === 1 && others[0]!.rows.length === 1);

  type ViewGroup = { view: string | undefined; hits: Hit[] };

  let sections = $derived.by(() => {
    const out: { g: string; hid: string; title: string; bodies: ViewGroup[] }[] = [];
    for (const [g] of sheet.groups.slice(1)) {
      const hits = shown.filter((h) => h.row.group === g);
      if (!hits.length) continue;
      const sorted = hits.toSorted((a, b) => Number(!!a.row.view) - Number(!!b.row.view));
      const bodies: ViewGroup[] = [];
      for (const h of sorted) {
        const last = bodies.at(-1);
        if (!last || last.view !== h.row.view) {
          bodies.push({ view: h.row.view, hits: [h] });
        } else {
          last.hits.push(h);
        }
      }
      out.push({ g, hid: sheet.sectionPrefix + g, title: sheet.groupTitles[g]!, bodies });
    }
    return out;
  });

  function unfilter() {
    dispatch({ type: 'unfilter' });
    document.getElementById('q')?.focus();
  }
</script>

<section
  id="keys"
  class={sheet.extra ? `sheet-extra sheet-${sheet.id}` : 'sheet-nvim'}
  aria-label="Keys"
  tabindex="-1"
>
  {#if !shown.length}
    <div class="empty" data-testid={TEST_IDS.emptyState}>
      {#if hidden.length}
        <MatchBox
          title={`No key matches “${s.q}” ${hiddenWhere}, but ${sheet.name} has ${countText(hidden.length)} elsewhere:`}
          matches={[{ sheet, rows: hidden }]}
          {words}
          here={true}
        >
          {#snippet actions()}
            <button
              type="button"
              class="btn btn-accent"
              data-unfilter=""
              data-testid={TEST_IDS.unfilterBtn}
              onclick={unfilter}
            >
              Show {countText(hidden.length)} {hiddenEvery}
            </button>
          {/snippet}
        </MatchBox>
      {/if}

      {#if others.length}
        <MatchBox
          title={hidden.length ? `Also ${othersSummary}:` : `${emptyWhat}, but there ${othersOne ? 'is' : 'are'} ${othersSummary}:`}
          matches={others}
          {words}
          here={false}
        >
          {#snippet actions()}
            {#each others as { sheet: otherSheet, rows } (otherSheet.id)}
              <button
                type="button"
                class="btn btn-accent"
                data-switch-sheet={otherSheet.id}
                data-testid={TEST_IDS.crossSwitchBtn(otherSheet.id)}
              >
                Show {countText(rows.length)} on {otherSheet.name}
              </button>
            {/each}
          {/snippet}
        </MatchBox>
      {/if}

      {#if !hidden.length && !others.length}
        {#if sheet.extra}
          <p>{emptyWhat}. Try a shorter word, or clear the search and filters.</p>
        {:else}
          <p>{emptyWhat}. Try a shorter word, a VS Code key such as ⌘P, or press <kbd class="mod">Space</kbd> <kbd>sk</kbd> in Neovim to search every key.</p>
        {/if}
      {/if}

      <button type="button" class="btn" onclick={onClear}>Clear the search and filters</button>
    </div>
  {/if}

  {#each sections as sec (sec.hid)}
    <section class="group" aria-labelledby={sec.hid} data-testid={TEST_IDS.keySection(sec.g)}>
      <h2 id={sec.hid}>
        <a class="sec-link" href="#{sec.hid}" data-jump={sec.hid} aria-label="Link to {sec.title}">
          <LinkIcon />
          <span>{sec.title}</span>
        </a>
      </h2>
      <table>
        <thead>
          <tr>
            <th scope="col">Task</th>
            <th scope="col">Key</th>
            <th scope="col">{sheet.extra ? 'Remember' : 'VS Code'}</th>
            <th scope="col">Note</th>
          </tr>
        </thead>
        {#each sec.bodies as body}
          <tbody>
            {#if body.view}
              <tr class="view-row">
                <th colspan={4} scope="colgroup">{body.view}</th>
              </tr>
            {/if}
            {#each body.hits as hit (hit.row.id)}
              <KeyRow {hit} {words} {sheet} openId={s.open} />
            {/each}
          </tbody>
        {/each}
      </table>
    </section>
  {/each}

  {#if sheet.leftOut}
    <p class="left-out">{sheet.leftOut}</p>
  {/if}
</section>
