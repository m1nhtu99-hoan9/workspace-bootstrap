import type { Source } from './schema';

// Words and data for the herdr and Ghostty keys. No layout, no CSS.
// tools/check.py in my dotfiles repository checks the keys against herdr, Ghostty and my two configs.
//
// Three kinds of statement, never mixed:
//   fact        note, story text. Backed by `sources`, each with the exact words of the source.
//   memory aid  remember. Made up for this page. It is not herdr's or Ghostty's reason for the key.
//   inference   untested. Expected, but nobody tried it in the reader's setup.
// `tried` means that the key was sent to a throwaway herdr 0.9.0 and did what the row says. The names are only labels.
//
// Keys use the page format: <Ctrl-b> w is a prefix chord.
// `also` lists other key forms named in a row's note.
// Only story text uses backticks, as on today's page: a part in backticks is a key and shows as one.
// GROUPS gives the group titles. `origin` is 'default' for herdr and Ghostty defaults.

const DOCS = 'https://raw.githubusercontent.com/herdrdev/herdr/v0.9.0/docs/next/website/src/content/docs/';
const CODE = 'https://github.com/herdrdev/herdr/blob/v0.9.0/src/';
export const REFERENCE = 'https://raw.githubusercontent.com/herdrdev/herdr/v0.9.0/docs/next/website/src/data/config-reference.json';

const source = (kind: Source['kind'], ref: string, quote: string): Source => ({ kind, ref, quote });
export const dflt = (quote: string) => source('herdrConfig', 'herdr-default-config.toml', quote);
export const docs = (page: string, quote: string) => source('herdrDocs', DOCS + page + '.mdx', quote);
export const code = (path: string, quote: string) => source('web', CODE + path, quote);
export const ghost = (quote: string) => source('ghosttyKeys', 'ghostty-default-keys.txt', quote);
export const ghostMine = (quote: string) => source('ghosttyKeys', 'ghostty-mine.txt', quote);
export const manual = (name: string, quote: string) => source('manual', name, quote);
export const web = (url: string, quote: string) => source('web', url, quote);
