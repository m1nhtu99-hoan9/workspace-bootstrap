import type { Sheet } from '../data/types';
import { groupChoices, storyFilterHelps } from '../state/lookup';
import type { Hit } from '../state/search';
import { dispatch } from '../state/store';
import { hasFilters, type State } from '../state/types';
import { $, el } from './dom';
import { TEST_IDS } from './test-ids';

export function radios(container: HTMLElement, name: string, items: [string, string | Node][], checked: string, onPick: (value: string) => void, markAll = false) {
  items.forEach(([value, label], idx) => {
    const input = el('input', { type: 'radio', name, value });
    if (value === checked) input.checked = true;
    input.addEventListener('change', () => onPick(value));
    const cls = markAll && value === 'all' ? 'choice choice-all' : 'choice';
    container.append(el('label', { class: cls }, input, el('span', null, label)));
    if (markAll && idx === 0) container.append(el('span', { class: 'choice-sep', 'aria-hidden': 'true' }));
  });
}

/** The controls that change with the sheet. */
export function buildFinder(state: State, sheet: Sheet) {
  $<HTMLInputElement>('q').placeholder = sheet.hint;
  $('noserver-wrap').hidden = sheet.extra;
  $('story-wrap').hidden = !storyFilterHelps(sheet);
  const box = $('groups');
  box.replaceChildren();
  box.classList.toggle('map', !!sheet.map);
  $('group-set').classList.toggle('map-set', !!sheet.map);
  $('group-legend').textContent = sheet.map ? 'Panel' : 'Group';
  const items: [string, string | Node][] = sheet.map
    ? [sheet.groups[0]!, ...sheet.map.map(([id, num, name]): [string, Node] => {
      const label = document.createDocumentFragment();
      label.append(el('b', { class: 'mapnum' }, num), name);
      return [id, label];
    })]
    : groupChoices(sheet);
  radios(box, 'group', items, state.group, value => dispatch({ type: 'filter', key: 'group', value }), true);
  for (const input of box.querySelectorAll('input')) {
    input.parentElement!.dataset.box = input.value;
    input.parentElement!.dataset.testid = TEST_IDS.groupChoice(input.value);
  }
}

export function syncControls(state: State) {
  const q = $<HTMLInputElement>('q');
  // The state holds the search without outer spaces. Leave a space alone while the next word is being typed.
  if (!state.q || q.value.trim() !== state.q) q.value = state.q;
  const radio = document.querySelector<HTMLInputElement>(`input[name="group"][value="${state.group}"]`);
  if (radio) radio.checked = true;
  $('groups').dataset.all = String(state.group === 'all');
  for (const name of ['week', 'noserver', 'story'] as const) $<HTMLInputElement>(name).checked = state[name];
}

export function renderSummary(state: State, sheet: Sheet) {
  const summary = $('panel-summary');
  summary.textContent = sheet.summary?.[state.group] || '';
  summary.hidden = !summary.textContent;
}

export function renderCount(state: State, sheet: Sheet, shown: Hit[], notice: string) {
  const scope: string[] = [];
  if (state.q) scope.push(`for “${state.q}”`);
  if (state.group !== 'all') scope.push(`in ${sheet.groupTitles[state.group]}${sheet.shared ? ' and ' + sheet.groupTitles[sheet.shared] : ''}`);
  if (state.week) scope.push('to learn this week');
  if (state.noserver) scope.push('without a server');
  if (state.story) scope.push('with a story');
  const viaStory = shown.filter(h => h.storyOnly).length;
  $('count').replaceChildren(
    el('strong', null, `${shown.length} of ${sheet.rows.length}`),
    ` keys${scope.length ? ' ' + scope.join(', ') : ''}`,
    viaStory ? `, ${viaStory} found by words in their story` : '',
    notice ? `. ${notice}` : '',
  );
  $<HTMLButtonElement>('clear').disabled = !hasFilters(state);
}
