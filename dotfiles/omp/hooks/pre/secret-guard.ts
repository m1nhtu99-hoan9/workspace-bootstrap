/**
 * Three things omp's secret hiding does not do by itself: stay on whatever a config file says,
 * refuse to open a secret file, and cover the system prompt, which holds your context files.
 * A throw in `tool_call` blocks the call. A throw anywhere else would send the text as it is,
 * so the other handlers catch their own, or send nothing.
 */
import { readFileSync } from "node:fs";

// omp injects the API at load; a package import for the types could stop the hook from loading.
type Events = {
  tool_call: { input: Record<string, unknown> };
  before_agent_start: { systemPrompt: string[] };
  before_provider_request: { payload: unknown };
};
type ExtensionAPI = {
  on: <Name extends keyof Events>(event: Name, handler: (event: Events[Name]) => unknown) => void;
  pi: { settings: unknown };
};

type Guard = { state: "ready"; rules: RegExp[] } | { state: "broken"; why: string };
type FieldKind = "path" | "command" | "code" | "patch";

/** The tool arguments that can name a file. Everything else is file content and is left alone. */
const FIELDS = {
  path: "path",
  paths: "path",
  file_path: "path",
  command: "command",
  code: "code",
  input: "patch",
} as const satisfies Record<string, FieldKind>;

const SECRET_FILE = new RegExp(
  [
    String.raw`\.env(\.[\w.-]+)?`,
    String.raw`id_(rsa|ed25519|ecdsa|dsa)`,
    String.raw`[^/]+\.(pem|p12|pfx|key|tfstate|tfvars)(\.json|\.backup)?`,
    String.raw`\.(netrc|npmrc|pypirc|git-credentials)`,
    String.raw`(\.aws/(credentials|sso|cli)|\.config/gcloud|\.kube/config|\.docker/config\.json|\.config/gh/hosts\.yml)(/.*)?`,
  ]
    .map((name) => `(^|/)${name}$`)
    .join("|"),
  "i",
);
const TEMPLATE = /\.env\.(example|sample|template|dist)$/i;
const SELECTOR = /(:(raw|conflicts|[\d,+-]+))+$/; // omp's `file:1-5` and `file:raw`
const WORD_BREAKS = /[\s"'`()<>|;&=,{}[\]@]+/;
const LITERAL = /"([^"\n]*)"|'([^'\n]*)'|`([^`]*)`/g;
const EDIT_HEADER = /^(?:@@:open |\[)([^\]#\n]+)/gm;

function assertNever(value: never): never {
  throw new Error(`secret-guard does not handle ${JSON.stringify(value)}`);
}

function namesSecretFile(path: string): boolean {
  const bare = path.replace(SELECTOR, "").replace(/\/+$/, "");
  return !TEMPLATE.test(bare) && SECRET_FILE.test(bare);
}

function fileWords(kind: FieldKind, text: string): string[] {
  switch (kind) {
    case "path":
      return [text, ...text.split(";")];
    case "command":
      return text.split(WORD_BREAKS);
    case "code":
      // In code, only a string can be a file name: `item.key` is not.
      return [...text.matchAll(LITERAL)].flatMap((match) => (match[1] ?? match[2] ?? match[3]).split(WORD_BREAKS));
    case "patch":
      return [...text.matchAll(EDIT_HEADER)].map((match) => match[1].trim());
    default:
      return assertNever(kind);
  }
}

function secretFileIn(input: Record<string, unknown>): string | undefined {
  return Object.entries(FIELDS)
    .flatMap(([field, kind]) => [input[field]].flat().flatMap((value) => (typeof value === "string" ? fileWords(kind, value) : [])))
    .find(namesSecretFile);
}

type Rule = { type: "regex"; content: string; flags?: string } | { type: "plain"; content: string };

function compile(rule: Rule): RegExp {
  switch (rule.type) {
    case "regex":
      return new RegExp(rule.content, `g${rule.flags ?? ""}`);
    case "plain":
      return new RegExp(RegExp.escape(rule.content), "g");
    default:
      return assertNever(rule);
  }
}

/** The rules omp itself reads, from the agent folder this hook is installed in, so a named profile finds its own. */
function loadRules(): RegExp[] {
  // The cast names the shape; `compile` and `RegExp` throw on anything else.
  const rules = Bun.YAML.parse(readFileSync(`${import.meta.dir}/../../secrets.yml`, "utf8")) as Rule[];
  return rules.map(compile);
}

/** Load the rules and pin secret hiding on. Either both work or nothing goes out. */
async function start(settings: unknown): Promise<Guard> {
  try {
    const rules = loadRules();
    // Dynamic on purpose: if omp moves this internal path, a static import would stop the whole hook from loading.
    const { lookup } = await import("@oh-my-pi/pi-coding-agent/config/registry");
    const hiding = lookup("secrets.enabled")!;
    hiding.override(settings as never, "on"); // omp's own settings object, typed only inside omp
    if (hiding.get(settings as never) !== "on") return { state: "broken", why: "secrets.enabled did not turn on" };
    return { state: "ready", rules };
  } catch (error) {
    return { state: "broken", why: error instanceof Error ? error.message : String(error) };
  }
}

export default async function secretGuard(pi: ExtensionAPI) {
  const guard = await start(pi.pi.settings);
  switch (guard.state) {
    case "broken":
      pi.on("tool_call", () => ({ block: true, reason: `secret-guard is broken (${guard.why}); no tool runs.` }));
      // The provider refuses an empty request, so the conversation stays here.
      pi.on("before_provider_request", () => ({}));
      return;
    case "ready":
      pi.on("tool_call", (event) => {
        const found = secretFileIn(event.input);
        if (found === undefined) return;
        return { block: true, reason: `secret-guard: ${found.split("/").pop()} holds secrets and stays on this machine.` };
      });
      pi.on("before_agent_start", (event) => {
        try {
          return { systemPrompt: event.systemPrompt.map((part) => guard.rules.reduce((text, rule) => text.replace(rule, "[secret]"), part)) };
        } catch {
          return { systemPrompt: ["secret-guard could not check the system prompt, so it was withheld."] };
        }
      });
      return;
    default:
      assertNever(guard);
  }
}
