import type { Row, Sheet } from '../data/types';
import { RISK_LABEL, snippet, type Hit } from '../state/search';
import { el, highlight, renderKeys, richText } from './dom';
import { storyRow, untestedNote } from './story';
import { TEST_IDS } from './test-ids';

const MODE_LABEL: Record<string, string> = { i: 'while typing', x: 'with a selection', o: 'after a verb' };

function taskCell({ row: r, plainWord, untestedWord }: Hit, words: string[], sheet: Sheet, open: boolean) {
  const story = sheet.stories[r.id];
  const task = el('th', { scope: 'row', tabindex: '-1' });
  if (story) {
    const btn = el('button', { type: 'button', class: 'story-btn', id: 'btn-' + r.id, 'aria-expanded': String(open), 'aria-controls': 'story-' + r.id, 'data-testid': TEST_IDS.storyToggle(r.id) });
    highlight(btn.appendChild(el('span', { class: 'task' })), r.task, words);
    btn.append(el('span', { class: 'cue' }, 'story'));
    task.append(btn);
  } else {
    highlight(task, r.task, words);
  }
  const tags = el('span', { class: 'tags' });
  if (r.risk) tags.append(el('span', { class: 'tag risk' }, RISK_LABEL[r.risk]));
  if (r.week) tags.append(el('span', { class: 'tag week' }, 'this week'));
  if (r.server) tags.append(el('span', { class: 'tag server' }, 'server: Lua, Clojure, Terraform, TypeScript'));
  if (r.lang === 'clojure') tags.append(el('span', { class: 'tag clojure' }, 'Clojure only'));
  if (r.mode && MODE_LABEL[r.mode]) tags.append(el('span', { class: 'tag mode' }, MODE_LABEL[r.mode]!));
  if (tags.childNodes.length) task.append(tags);

  if (!open && story && plainWord) {
    task.append(richText(el('p', { class: 'story-hit' }, el('b', null, 'In its story: ')), snippet(story.plain, plainWord), words));
  }
  if (!open && story?.untested && untestedWord) {
    task.append(richText(el('p', { class: 'story-hit' }, el('b', null, 'In its story: '), el('span', { class: 'untested-label' }, 'Untested')),
      snippet(story.untested, untestedWord), words));
  }
  return task;
}

/** The third column: a memory aid on the other sheets, the VS Code key on Neovim. */
function thirdCell(r: Row, words: string[], sheet: Sheet) {
  if (sheet.extra) {
    // A row that shows one line keeps its memory aid in its story.
    const cell = el('td', { class: 'rem' });
    return r.remember && !r.line ? highlight(cell, r.remember, words) : cell;
  }
  const cell = el('td', { class: 'vs' + (r.vscode ? '' : ' blank') });
  if (r.vscode) highlight(cell, r.vscode, words); else cell.append(el('span', { class: 'none' }, 'none'));
  return cell;
}

function noteCell(r: Row, words: string[]) {
  const note = el('td', { class: 'note' });
  if (r.line) {
    highlight(note, r.line, words);
    note.append(el('p', { class: 'undo-note' }, el('span', { class: 'none' }, ''))); // keeps the row's bottom spacing equal to the others
  } else if (r.link) {
    // The words in the note that name the other sheet are the link to it.
    const [before = '', rest = ''] = r.note!.split(r.link.text);
    const a = el('a', { class: 'note-link', href: '#sheet=' + r.link.sheet, 'data-switch-sheet': r.link.sheet });
    highlight(note, before, words);
    note.append(highlight(a, r.link.text, words));
    highlight(note, rest, words);
  } else if (r.note) highlight(note, r.note, words);
  // A row with a line already shows its undo sentence as that line; the note would print it twice.
  if (r.undo && !r.line) note.append(highlight(el('p', { class: 'undo-note' }), r.undo, words));
  if (r.untested) note.append(untestedNote(r.untested, words));
  return note;
}

export function rowNodes(hit: Hit, words: string[], sheet: Sheet, openId: string): HTMLElement[] {
  const r = hit.row;
  const story = sheet.stories[r.id];
  const open = openId === r.id;
  const cls = [story ? 'has-story' : '', open ? 'is-open' : ''].filter(Boolean).join(' ');
  const tr = el('tr', { id: 'key-' + r.id, ...(cls ? { class: cls } : {}), ...(story ? { 'data-story': r.id } : {}), 'data-testid': TEST_IDS.keyRow(r.id) },
    taskCell(hit, words, sheet, open), el('td', { class: r.risk ? 'k is-risk' : 'k' }, renderKeys(r.keys, words, sheet)),
    thirdCell(r, words, sheet), noteCell(r, words));
  return open && story ? [tr, storyRow(r, story, words, sheet)] : [tr];
}
