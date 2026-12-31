import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

export { expect, test } from '@playwright/test';

/** The built file, opened from disk as the reader opens it. CHEATSHEET_PAGE points the same tests at another copy. */
const PAGE = pathToFileURL(resolve(process.env.CHEATSHEET_PAGE ?? 'dist/index.html')).href;
export const url = (hash = '') => PAGE + hash;
