import { existsSync } from "node:fs";
import { homedir } from "node:os";

type PromptEvent = { prompt: string };
type PiPromptEvent = PromptEvent & { systemPromptOptions: { sections: { tokeneconomizer: string } } };
type HiddenMessage = { message: { customType: "tokeneconomizer"; content: string; display: false } };

/** Pi: a handler gives the model text by writing it into a section of the event. */
type PiPromptHandler = (event: PiPromptEvent, session: object) => Promise<void>;
/** omp: a handler gives the model text by returning a message. */
type OmpPromptHandler = (event: PromptEvent, session: object) => Promise<HiddenMessage | undefined>;
/** Both: a handler for any other event only watches it. */
type Watcher = (event: object, session: object) => void | Promise<void>;

const NEW_CONTEXT_EVENTS = ["session_start", "session_switch", "session_branch", "session_compact"] as const;
type WatchedEvent = (typeof NEW_CONTEXT_EVENTS)[number] | "tool_result" | "agent_end" | "session_shutdown";

/** The part of an agent's API that TokenEconomizer uses. Pi and omp differ only in the prompt handler. */
interface AgentAPI<PromptHandler> {
  on(...registration: ["before_agent_start", PromptHandler] | [WatchedEvent, Watcher]): void;
  sendMessage(...args: unknown[]): unknown;
  registerCommand(...args: unknown[]): unknown;
}

/**
 * Lets TokenEconomizer's extension for the Pi agent run in omp.
 *
 * The extension writes its facts into a section of Pi's system prompt. omp has no such sections, so the
 * facts would never reach the model. This class looks like Pi to the extension, and hands the facts to
 * omp as a hidden message. A message stays in the conversation, so the same facts are sent again only
 * when the model may no longer have them.
 *
 * omp loads this hook once per session, and again for each subagent. Each load has its own instance.
 */
class PiForOmp implements AgentAPI<PiPromptHandler> {
  private factsTheModelHas = "";

  constructor(private readonly omp: AgentAPI<OmpPromptHandler>) {
    for (const event of NEW_CONTEXT_EVENTS) omp.on(event, () => this.forgetFacts());
  }

  on(...[event, handler]: Parameters<AgentAPI<PiPromptHandler>["on"]>): void {
    if (event === "before_agent_start") {
      this.omp.on(event, (prompt: PromptEvent, session: object) => this.sendNewFacts(handler, prompt, session));
    } else {
      this.omp.on(event, handler);
    }
  }

  sendMessage(...args: unknown[]): unknown {
    return this.omp.sendMessage(...args);
  }

  registerCommand(...args: unknown[]): unknown {
    return this.omp.registerCommand(...args);
  }

  private forgetFacts(): void {
    this.factsTheModelHas = "";
  }

  private async sendNewFacts(writeFacts: PiPromptHandler, prompt: PromptEvent, session: object): Promise<HiddenMessage | undefined> {
    const sections = { tokeneconomizer: "" };
    const piPrompt = { ...prompt, systemPromptOptions: { sections } };
    await writeFacts(piPrompt, session);

    const facts = piPrompt.systemPromptOptions.sections.tokeneconomizer; // the extension replaces `sections`
    if (facts === this.factsTheModelHas) return undefined;
    this.factsTheModelHas = facts;
    return { message: { customType: "tokeneconomizer", content: facts, display: false } };
  }
}

const PI_EXTENSION = `${homedir()}/.tokeneconomizer/src/plugin/pi/tokeneconomizer.ts`;
const LEARN_FACTS_ONLY = {
  TE_MICROSKILLS: "envfacts",
  TE_LOOPGUARD: "off",
  TE_TOOLPRUNE: "off",
  TE_FEEDBACK: "off",
  TE_HISTORY_IMPORT: "false",
};

export default async function tokenEconomizer(omp: AgentAPI<OmpPromptHandler>): Promise<void> {
  if (!existsSync(PI_EXTENSION)) return;
  Object.assign(process.env, LEARN_FACTS_ONLY);

  // Not a static import: TokenEconomizer is optional, and the path depends on the home folder.
  const extension: { default(pi: AgentAPI<PiPromptHandler>): void } = await import(PI_EXTENSION);
  extension.default(new PiForOmp(omp));
}
