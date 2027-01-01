// Installs the built page for the bookmark: build, then a rename puts it in place, so a failed build
// leaves the installed page alone. The address is outside ~/.config/nvim, because
// tools/dotfiles-sync.py push nvim deletes what the repository does not have.
import { copyFileSync, mkdirSync, renameSync } from 'node:fs';
import { homedir } from 'node:os';
import { fileURLToPath, pathToFileURL } from 'node:url';

const app = fileURLToPath(new URL('..', import.meta.url));
const build = Bun.spawnSync(['bun', 'run', 'build'], { cwd: app, stdout: 'inherit', stderr: 'inherit' });
if (build.exitCode !== 0) process.exit(build.exitCode ?? 1);

const dir = `${homedir()}/.local/share/dotfiles-cheatsheet`;
mkdirSync(dir, { recursive: true });
const partial = `${dir}/index.html.partial`;
copyFileSync(`${app}/dist/index.html`, partial);
renameSync(partial, `${dir}/index.html`);
console.log(pathToFileURL(`${dir}/index.html`).href);
