export type KeyPart = { text: string; mod: boolean };

/** "<Ctrl-w>]" -> [Ctrl-w] []] */
export function keyPartsNvim(keys: string): KeyPart[] {
  return keys.split(/(<[^<>]+>)/).filter(Boolean).map(p => (
    /^<.+>$/.test(p) && p.length > 2 ? { text: p.slice(1, -1), mod: true } : { text: p, mod: false }
  ));
}

const MAC_MOD_ORDER = ['Ctrl', 'Option', 'Shift', 'Command'];
const MAC_MOD_SYM: Record<string, string> = { Ctrl: '⌃', Option: '⌥', Shift: '⇧', Command: '⌘' };
const MAC_KEY_SYM: Record<string, string> = { Left: '←', Right: '→', Up: '↑', Down: '↓', Backspace: '⌫', Enter: '↩', Esc: '⎋', Space: 'Space' };

export function formatMacChord(raw: string): string {
  const mods: string[] = [];
  let rest = raw.slice(1, -1);
  // The final key may itself be "-" or "=", so modifiers come off the front only.
  for (let m; (m = rest.match(/^(Ctrl|Option|Shift|Command)-(.+)$/)); rest = m[2]!) mods.push(m[1]!);
  const ordered = MAC_MOD_ORDER.filter(m => mods.includes(m)).map(m => MAC_MOD_SYM[m]).join('');
  let key = MAC_KEY_SYM[rest] || rest;
  if (/^[a-z]$/.test(key) && ordered) key = key.toUpperCase();
  return ordered + key;
}

/** `flat`: a run of single presses, as in lazygit, where no press is a prefix. */
export function keyPartsExtra(keys: string, flat = false): KeyPart[] {
  const tokens = keys.trim().split(/\s+/).filter(Boolean);
  return tokens.map((tok, i) => ({
    text: /^<.+>$/.test(tok) && tok.length > 2 ? formatMacChord(tok) : tok,
    mod: !flat && tokens.length > 1 && i === 0,
  }));
}
