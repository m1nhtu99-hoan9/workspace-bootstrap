import { compile, compileModule } from 'svelte/compiler';

export const sveltePlugin: import('bun').BunPlugin = {
  name: 'svelte',
  setup(build) {
    build.onLoad({ filter: /\.svelte$/ }, async (args) => {
      const source = await Bun.file(args.path).text();
      const { js } = compile(source, { filename: args.path, generate: 'client', dev: false });
      return { contents: js.code, loader: 'js' };
    });
    build.onLoad({ filter: /\.svelte\.(ts|js)$/ }, async (args) => {
      const source = await Bun.file(args.path).text();
      const transpiled = new Bun.Transpiler({ loader: args.path.endsWith('.ts') ? 'ts' : 'js' }).transformSync(source);
      const { js } = compileModule(transpiled, { filename: args.path, generate: 'client', dev: false });
      return { contents: js.code, loader: 'js' };
    });
  },
};

export default sveltePlugin;
