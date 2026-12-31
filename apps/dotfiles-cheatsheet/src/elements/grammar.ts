import { GRAMMAR } from '../data/grammar';
import { $, el } from './dom';
import { radios } from './finder';

const picked = (name: 'verb' | 'object') => document.querySelector<HTMLInputElement>(`input[name="${name}"]:checked`)!.value;

function renderCombo() {
  const v = GRAMMAR.verbs.find(x => x.key === picked('verb'))!;
  const o = GRAMMAR.objects.find(x => x.key === picked('object'))!;
  const extra = (v.key === 'gc' || v.key === '>') ? 'Comment and indent work on whole lines, so the object picks the lines.' : 'Then press . to do the same again somewhere else.';
  $('combo').replaceChildren(
    el('span', { class: 'big' }, v.key + o.key),
    el('p', null, `${v.say} ${o.say}.`),
    el('span', { class: 'small' }, extra));
}

export function initGrammar() {
  radios($('verbs'), 'verb', GRAMMAR.verbs.map(x => [x.key, x.key]), 'c', renderCombo);
  radios($('objects'), 'object', GRAMMAR.objects.map(x => [x.key, x.key]), 'iw', renderCombo);
  renderCombo();
}
