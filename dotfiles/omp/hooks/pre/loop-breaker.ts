/**
 * Abort omp auto-retry and identical-reply loops.
 * Stops runaway AFK "STOPPED exhausted" token burn.
 */
type Context = { hasUI: boolean; ui: { notify: (message: string, level: "info" | "warning") => void }; abort: () => void };
type Events = {
  session_start: unknown;
  turn_end: { message?: unknown };
  auto_retry_start: { attempt?: unknown; errorMessage?: unknown };
};
type ExtensionAPI = {
  on: <Name extends keyof Events>(event: Name, handler: (event: Events[Name], ctx: Context) => void) => void;
  logger?: { warn?: (message: string) => void }; // omp exposes debug/info/warn/error
};

const REPEAT_LIMIT = 3;
const EXHAUSTED = /STOPPED exhausted/i;

function assistantText(message: unknown): string {
  if (!message || typeof message !== "object") return "";
  const rec = message as Record<string, unknown>;
  if (rec.role !== "assistant") return "";
  const content = rec.content;
  if (typeof content === "string") return content.trim();
  if (!Array.isArray(content)) return "";
  return content
    .map((block) => {
      if (block && typeof block === "object" && "text" in block) {
        return String((block as { text?: unknown }).text ?? "");
      }
      return "";
    })
    .join("")
    .trim();
}

export default function loopBreaker(pi: ExtensionAPI) {
  const recent: string[] = [];

  pi.on("session_start", (_event, ctx) => {
    recent.length = 0;
    if (ctx.hasUI) ctx.ui.notify("Loop breaker on", "info");
  });

  pi.on("turn_end", (event, ctx) => {
    const text = assistantText(event.message);
    if (!text) return;
    recent.push(text);
    if (recent.length > REPEAT_LIMIT) recent.shift();
    const stuck =
      EXHAUSTED.test(text) ||
      (recent.length >= REPEAT_LIMIT && recent.every((item) => item === recent[0]));
    if (!stuck) return;
    pi.logger?.warn?.("loop-breaker: aborting repeated or exhausted turn");
    if (ctx.hasUI) ctx.ui.notify("Loop breaker stopped a repeated turn", "warning");
    ctx.abort();
  });

  pi.on("auto_retry_start", (event, ctx) => {
    const attempt = Number(event.attempt ?? 0);
    const message = String(event.errorMessage ?? "");
    if (attempt >= 2 || EXHAUSTED.test(message)) {
      pi.logger?.warn?.(`loop-breaker: aborting auto-retry attempt=${attempt}`);
      if (ctx.hasUI) ctx.ui.notify("Loop breaker stopped auto-retry", "warning");
      ctx.abort();
    }
  });
}
