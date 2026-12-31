import { createHash } from 'node:crypto';
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';

/** SHA-256 over every .ts file under src/data: relative path, NUL, content, NUL, in path order. The README has the Python twin. */
export function sourcesHash(root: string): string {
  const hash = createHash('sha256');
  const paths = readdirSync(join(root, 'src/data'), { recursive: true, encoding: 'utf8' })
    .filter(p => p.endsWith('.ts'))
    .map(p => 'src/data/' + p)
    .sort();
  for (const p of paths) hash.update(p).update('\0').update(readFileSync(join(root, p))).update('\0');
  return hash.digest('hex');
}
