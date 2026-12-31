import { resolve } from 'node:path';
import { GRAMMAR } from '../src/data/grammar';
import { SHEETS, SHEET_ORDER } from '../src/data/index';
import { validateData } from '../src/data/validate';
import { sourcesHash } from './sources-hash';

const root = resolve(import.meta.dir, '..');
const out = resolve(root, 'data.manifest.json');

const problems = validateData();
if (problems.length) {
  console.error(problems.join('\n'));
  process.exit(1);
}

const sheets = Object.fromEntries(SHEET_ORDER.map(id => {
  const { name, groups, first, rows, stories } = SHEETS[id];
  return [id, { id, name, groups, first, rows, stories }];
}));
const manifest = JSON.stringify({ schemaVersion: 1, sourcesHash: sourcesHash(root), grammar: GRAMMAR, sheets }, null, 2) + '\n';

if (Bun.argv.includes('--check')) {
  if (await Bun.file(out).text().catch(() => '') !== manifest) {
    console.error('data.manifest.json is stale. Run: bun run manifest');
    process.exit(1);
  }
  console.log('data.manifest.json is up to date.');
} else {
  await Bun.write(out, manifest);
  console.log('Wrote data.manifest.json');
}
