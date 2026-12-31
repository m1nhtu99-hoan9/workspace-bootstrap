import type { Sheet } from '../data/types';
import { keyPartsExtra, keyPartsNvim } from '../state/key-format';
import { markRanges } from '../state/search';

export const $ = <T extends HTMLElement = HTMLElement>(id: string) => document.getElementById(id) as T;

type Kid = Node | string | null;

export function el<K extends keyof HTMLElementTagNameMap>(tag: K, attrs: Record<string, string> | null = null, ...kids: Kid[]) {
  const n = document.createElement(tag);
  for (const [name, v] of Object.entries(attrs ?? {})) {
    if (name === 'class') n.className = v; else n.setAttribute(name, v);
  }
  for (const kid of kids) if (kid != null) n.append(kid);
  return n;
}

export function linkIcon() {
  const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  svg.setAttribute('class', 'sec-icon');
  svg.setAttribute('aria-hidden', 'true');
  svg.setAttribute('focusable', 'false');
  const use = document.createElementNS('http://www.w3.org/2000/svg', 'use');
  use.setAttribute('href', '#fa-link');
  svg.append(use);
  return svg;
}

export function highlight<T extends Node & ParentNode>(node: T, text: string, words: string[]): T {
  let pos = 0;
  for (const [s, e] of markRanges(text, words)) {
    node.append(text.slice(pos, s), el('mark', null, text.slice(s, e)));
    pos = e;
  }
  node.append(text.slice(pos));
  return node;
}

/** A part in backticks is a key and shows as one. */
export function richText<T extends HTMLElement>(node: T, text: string, words: string[]): T {
  text.split('`').forEach((part, i) => {
    if (i % 2) node.append(highlight(el('kbd'), part, words)); else highlight(node, part, words);
  });
  return node;
}

export function renderKeys(keys: string, words: string[], sheet: Sheet) {
  const box = el('span', { class: 'keys' });
  for (const part of sheet.extra ? keyPartsExtra(keys, sheet.flatKeys) : keyPartsNvim(keys)) {
    const cls = [sheet.extra && 'mac', part.mod && 'mod'].filter(Boolean).join(' ');
    box.append(highlight(el('kbd', { class: cls }), part.text, words));
  }
  return box;
}
