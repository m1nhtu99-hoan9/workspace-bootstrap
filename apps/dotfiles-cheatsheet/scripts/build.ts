import { sveltePlugin } from './svelte-plugin';

const res = await Bun.build({
  entrypoints: ['./index.html'],
  outdir: './dist',
  target: 'browser',
  minify: true,
  compile: true,
  plugins: [sveltePlugin],
});

if (!res.success) {
  console.error('Build failed:', res.logs);
  process.exit(1);
}
for (const out of res.outputs) {
  console.log(out.path, out.size, 'B');
}
