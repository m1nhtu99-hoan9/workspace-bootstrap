import type { Grammar } from './schema';

// The verbs and objects of the picker in "How keys combine". tools/check.py checks these too.
export const GRAMMAR = {
  verbs: [
    { key: 'd', say: 'Delete' },
    { key: 'c', say: 'Delete, then type in place of' },
    { key: 'y', say: 'Copy' },
    { key: 'v', say: 'Select' },
    { key: 'gc', say: 'Comment out the lines of' },
    { key: '>', say: 'Indent the lines of' },
  ],
  objects: [
    { key: 'iw', say: 'the word under the cursor' },
    { key: 'aw', say: 'the word and the space after it' },
    { key: 'i"', say: 'the text inside the quotes' },
    { key: 'i(', say: 'the text inside the brackets' },
    { key: 'ip', say: 'the paragraph' },
    { key: 'af', say: 'the whole function (in Clojure, the form)' },
    { key: 'ia', say: 'the argument' },
    { key: '$', say: 'the text from the cursor to the end of the line' },
  ],
} satisfies Grammar;
