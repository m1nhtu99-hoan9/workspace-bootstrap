import { resolve } from 'node:path';
import { pathToFileURL } from 'node:url';

export { expect, test } from '@playwright/test';

/** The built file, opened from disk as the reader opens it. */
const PAGE = pathToFileURL(resolve('dist/index.html')).href;
export const url = (hash = '') => PAGE + hash;
