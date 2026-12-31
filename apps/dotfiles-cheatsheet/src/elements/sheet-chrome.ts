import type { Sheet } from '../data/types';
import { $, el, renderKeys } from './dom';

/** The words around the keys: title, introduction, first week and footer. */
export function renderSheetChrome(sheet: Sheet) {
  document.body.dataset.sheet = sheet.id;
  document.title = `${sheet.name}: keys by task`;
  const intro = $('sheet-intro');
  if (sheet.introHtml) intro.innerHTML = sheet.introHtml;
  else intro.textContent = sheet.introText!;
  $('grammar').hidden = sheet.extra;
  $('grammar-jump').hidden = sheet.extra;
  $('week-title-text').textContent = sheet.weekTitle;
  const list = $('week-list');
  list.replaceChildren();
  const first = sheet.first
    ? sheet.first.map(id => sheet.rows.find(r => r.id === id)!)
    : sheet.rows.filter(r => r.week);
  for (const r of first) {
    list.append(el('li', null, renderKeys(r.keys, [], sheet), ' ', r.task,
      sheet.places ? el('span', { class: 'place' }, ` ${sheet.name} · ${sheet.places[r.group]}`) : null));
  }
  $('foot-copy').replaceChildren(...sheet.footer.map((text, i) => el('p', i === 0 ? { id: 'checked' } : null, text)));
}
