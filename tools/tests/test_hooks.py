#!/usr/bin/env python3
"""Hold the secret hooks to one table, tests/secret_cases.json.

Run: python3 -I tools/tests/test_hooks.py   (standard library only)
The Cursor and Copilot hook is run as they run it, with their documented payloads. The omp side runs the real omp against a local model that records
every request, in a temporary home folder; it is skipped where omp is not installed.
TokenEconomizer message delivery also runs against a stub extension in a temporary home.
"""
import json, os, shutil, subprocess, sys, tempfile, threading, time, unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
TABLE = json.loads((ROOT / "tests/secret_cases.json").read_text())
CURSOR = ROOT / "dotfiles/cursor/hooks/outbound-secrets.py"
OMP_FILES = ROOT / "dotfiles/omp"
SECRETS = {case["id"]: ("".join(case["text"]), "".join(case["text"][1:4])) for case in TABLE["secrets"]}
EVERY_SECRET = "\n\n".join(line for line, _ in SECRETS.values())


def sent(value, body):
    """Is this secret in a request body? Line by line, because a body is JSON."""
    return all(json.dumps(line)[1:-1] in body for line in value.split("\n"))


def find_omp():
    found = shutil.which("omp")
    if found and Path(os.path.realpath(found)).name == "mise":  # a shim does not work in a temporary home
        found = subprocess.run(["mise", "which", "omp"], capture_output=True, text=True).stdout.strip()
    return found or None


class CursorHook(unittest.TestCase):
    def ask(self, mode, event, stdin=None):
        result = subprocess.run([sys.executable, str(CURSOR), mode], input=stdin if stdin is not None else json.dumps(event), capture_output=True, text=True)
        for _, value in SECRETS.values():
            self.assertNotIn(value, result.stdout + result.stderr, "the hook printed a secret")
        return result

    def allows(self, mode, event):
        result = self.ask(mode, event)
        self.assertEqual(result.returncode, 0, result.stderr)
        answer = json.loads(result.stdout)
        return answer.get("continue", answer.get("permission") == "allow")

    def test_every_secret_is_stopped(self):
        for case, (line, _) in SECRETS.items():
            with self.subTest(case):
                self.assertFalse(self.allows("beforeReadFile", {"file_path": "/w/notes.txt", "content": line}))
                self.assertFalse(self.allows("beforeSubmitPrompt", {"prompt": line}))

    def test_harmless_text_passes(self):
        for case, text in TABLE["harmless"].items():
            with self.subTest(case):
                self.assertTrue(self.allows("beforeReadFile", {"file_path": "/w/notes.txt", "content": text}))
                self.assertTrue(self.allows("beforeSubmitPrompt", {"prompt": text}))

    def test_files_and_commands(self):
        for expected, group in ((False, "blocked"), (True, "allowed")):
            for path in TABLE["paths"][group]:
                if ";" not in path and ":" not in path:  # omp's own path forms
                    with self.subTest(path):
                        self.assertEqual(self.allows("beforeReadFile", {"file_path": path, "content": "x = 1"}), expected)
            for command in TABLE["commands"][group]:
                with self.subTest(command):
                    self.assertEqual(self.allows("beforeShellExecution", {"command": command}), expected)

    def test_an_attached_file_is_read(self):
        with tempfile.TemporaryDirectory() as folder:
            attached = Path(folder, "notes.txt")
            for text, expected in ((SECRETS["github-token"][0], False), ("hello", True)):
                attached.write_text(text)
                self.assertEqual(self.allows("beforeSubmitPrompt", {"prompt": "look", "attachments": [{"type": "file", "file_path": str(attached)}]}), expected)

    def test_it_blocks_when_it_cannot_decide(self):
        for mode, stdin in (("beforeReadFile", "not json"), ("beforeReadFile", "{}"), ("beforeSubmitPrompt", '{"prompt": 7}'),
                            ("beforeSubmitPrompt", '{"prompt": "x", "attachments": [{"file_path": "/no/such/file"}]}'), ("unknownEvent", "{}")):
            with self.subTest(mode=mode, stdin=stdin):
                self.assertEqual(self.ask(mode, None, stdin=stdin).returncode, 2)

    def test_hooks_json_fails_closed_and_names_real_modes(self):
        hooks = json.loads((ROOT / "dotfiles/cursor/hooks.json").read_text())["hooks"]
        self.assertIn("sessionStart", hooks, "the hook that updates the AWS skills")
        del hooks["sessionStart"]  # it checks nothing, so it may fail open
        for event, entries in hooks.items():
            with self.subTest(event):
                self.assertEqual([(entry["command"].split()[-1], entry["failClosed"]) for entry in entries], [(event, True)])


class CopilotHook(unittest.TestCase):
    # How each caller spells a tool call, a tool result, and the two prompt events.
    CALLS = (lambda name, args: {"toolName": name, "toolArgs": args},
             lambda name, args: {"toolName": name, "toolArgs": json.dumps(args)},
             lambda name, args: {"hook_event_name": "PreToolUse", "tool_name": name, "tool_input": args})
    RESULTS = (lambda text: {"toolName": "bash", "toolArgs": {}, "toolResult": {"resultType": "success", "textResultForLlm": text}},
               lambda text: {"hook_event_name": "PostToolUse", "tool_name": "Bash", "tool_input": {}, "tool_result": {"result_type": "success", "text_result_for_llm": text}},
               lambda text: {"hook_event_name": "PostToolUse", "tool_name": "read_file", "tool_input": {}, "tool_response": text},
               lambda text: {"hook_event_name": "PostToolUse", "tool_name": "x", "tool_input": {}, "tool_response": {"content": [{"type": "text", "text": text}]}})

    def ask(self, mode, event, stdin=None):
        result = subprocess.run([sys.executable, str(CURSOR), mode], input=json.dumps(event) if stdin is None else stdin, capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr)  # after a tool, any other code sends the original
        for _, value in SECRETS.values():
            self.assertNotIn(value, result.stdout + result.stderr, "the hook printed a secret")
        return json.loads(result.stdout)

    def assert_withheld(self, mode, answer):
        if mode == "preToolUse":
            self.assertEqual((answer["permissionDecision"], answer["hookSpecificOutput"]["permissionDecision"]), ("deny", "deny"))
        elif mode == "postToolUse":
            self.assertEqual(answer["modifiedResult"]["resultType"], "success")
            self.assertTrue(answer["modifiedResult"]["textResultForLlm"].startswith("Withheld"))
            self.assertFalse(answer["continue"])
        elif mode == "userPromptSubmitted":
            self.assertEqual((answer["decision"], answer["continue"]), ("block", False))
        else:
            self.assertTrue(answer["modifiedTransformedPrompt"].startswith("Withheld"))

    def prompts(self, text):
        return (("userPromptSubmitted", {"prompt": text}), ("userPromptSubmitted", {"hook_event_name": "UserPromptSubmit", "prompt": text}),
                ("userPromptTransformed", {"prompt": "see the file", "transformedPrompt": text}))

    def test_every_secret_in_a_result_or_a_prompt_is_withheld(self):
        for case, (line, _) in SECRETS.items():
            with self.subTest(case):
                for event in (spell(line) for spell in self.RESULTS):
                    self.assert_withheld("postToolUse", self.ask("postToolUse", event))
                for mode, event in self.prompts(line):
                    self.assert_withheld(mode, self.ask(mode, event))

    def test_harmless_text_is_left_alone(self):
        for case, text in TABLE["harmless"].items():
            with self.subTest(case):
                for event in (spell(text) for spell in self.RESULTS):
                    self.assertEqual(self.ask("postToolUse", event), {})
                for mode, event in self.prompts(text):
                    self.assertEqual(self.ask(mode, event), {})

    def test_tool_calls_that_name_a_secret_file_are_denied(self):
        calls = []
        for group in ("blocked", "allowed"):
            calls += [(group, ("view", {"path": path})) for path in TABLE["paths"][group] if ":" not in path]  # `:1-5` is omp's
            calls += [(group, ("bash", {"command": command})) for command in TABLE["commands"][group]]
        calls += [("blocked", ("read_file", {"filePath": "/w/.env"})), ("blocked", ("multi_edit", {"edits": [{"filePath": "/w/.env"}]})),
                  ("blocked", ("apply_patch", "*** Begin Patch\n*** Update File: .env\n")), ("allowed", ("create", {"path": "notes.md", "file_text": "keep .env out of git"}))]
        for group, (name, args) in calls:
            for spell in self.CALLS:
                with self.subTest(args=args):
                    answer = self.ask("preToolUse", spell(name, args))
                    if group == "blocked":
                        self.assert_withheld("preToolUse", answer)
                    else:
                        self.assertEqual(answer, {})

    def test_it_withholds_when_it_cannot_decide(self):
        for mode in ("preToolUse", "postToolUse", "userPromptSubmitted", "userPromptTransformed"):
            for stdin in ("not json", "{}", "[]", ""):
                with self.subTest(mode=mode, stdin=stdin):
                    self.assert_withheld(mode, self.ask(mode, None, stdin=stdin))

    def test_large_and_awkward_text_stays_far_from_the_timeout(self):
        """A timeout sends the original. A rule that is quadratic takes minutes on these."""
        size = 1_000_000
        for unit in ("key", "eyAbCdEfGhIjKlMnOpQr", "TOKEN=", "://a:aaaaaaaaaa", "Zm9vYmFy"):
            with self.subTest(unit):
                start = time.monotonic()
                self.ask("postToolUse", self.RESULTS[0](unit * (size // len(unit))))
                self.assertLess(time.monotonic() - start, 10)

    def test_the_installed_commands_run(self):
        """hooks.json names a shell command; run it as written, from another folder, after a real push."""
        with tempfile.TemporaryDirectory() as folder:
            home = Path(folder, "home")
            hooks = json.loads((ROOT / "dotfiles/copilot/hooks/outbound-secrets.json").read_text())["hooks"]
            self.assertEqual(sorted(hooks), ["postToolUse", "preToolUse", "userPromptSubmitted", "userPromptTransformed"])
            shutil.copytree(ROOT / "dotfiles", Path(folder, "repo/dotfiles"), symlinks=True, ignore=shutil.ignore_patterns("nvim", "__pycache__"))
            shutil.copytree(ROOT / "tools", Path(folder, "repo/tools"), ignore=shutil.ignore_patterns("__pycache__"))
            env = {"HOME": str(home), "PATH": os.environ["PATH"], "GIT_CONFIG_GLOBAL": os.devnull}
            git = ["git", "-C", str(Path(folder, "repo")), "-c", "user.name=t", "-c", "user.email=t@example.invalid"]
            for args in (["init", "-q"], ["add", "."], ["commit", "-qm", "x"]):
                subprocess.run([*git, *args], check=True, capture_output=True, env=env)
            subprocess.run([sys.executable, str(Path(folder, "repo/tools/dotfiles-sync.py")), "push", "copilot"], check=True, capture_output=True, env=env)
            self.assertFalse((home / ".copilot/hooks/outbound-secrets.py").is_symlink())
            for mode, entries in hooks.items():
                with self.subTest(mode):
                    result = subprocess.run(["sh", "-c", entries[0]["command"]], input="{}", cwd=folder, capture_output=True, text=True, env=env)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assert_withheld(mode, json.loads(result.stdout))
            # A python3 that will not start, as a version manager can leave it. The command must still withhold.
            broken = Path(folder, "bin/python3")
            broken.parent.mkdir()
            broken.write_text("#!/bin/sh\nexit 1\n")
            broken.chmod(0o755)
            env["PATH"] = f"{broken.parent}:{env['PATH']}"
            for mode, entries in hooks.items():
                with self.subTest(f"{mode} without python3"):
                    result = subprocess.run(["sh", "-c", entries[0]["command"]], input="{}", cwd=folder, capture_output=True, text=True, env=env)
                    self.assertEqual(result.returncode, 0, result.stderr)
                    self.assert_withheld(mode, json.loads(result.stdout))


@unittest.skipUnless(shutil.which("bun"), "SKIP: bun missing")
class OmpRulesOnThisRepository(unittest.TestCase):
    """Neither rule set may stop on the files of this repository."""

    def test_no_file_looks_secret(self):
        files = [p for p in subprocess.run(["git", "-C", str(ROOT), "ls-files", "-co", "--exclude-standard"], capture_output=True, text=True, check=True).stdout.split("\n")
                 if p and (ROOT / p).is_file()]
        script = """
          const [yml, root, ...files] = process.argv.slice(1);
          const rules = Bun.YAML.parse(await Bun.file(yml).text()).map((r) => new RegExp(r.content, "g" + (r.flags ?? "")));
          const found = [];
          for (const file of files) {
            const text = await Bun.file(`${root}/${file}`).text();
            for (const [n, rule] of rules.entries()) if (text.match(rule)) found.push(`${file}: omp rule ${n}`);
          }
          console.log(found.join("\\n"));
        """
        omp = subprocess.run(["bun", "-e", script, str(OMP_FILES / "secrets.yml"), str(ROOT), *files], capture_output=True, text=True, check=True)
        sys.dont_write_bytecode = True
        namespace = {"__name__": "cursor_hook"}
        exec(CURSOR.read_text(), namespace)
        cursor = [f"{p}: cursor rule {rule}" for p in files if (rule := namespace["secret_in"]((ROOT / p).read_text(errors="replace")))]
        self.assertEqual(omp.stdout.split("\n")[:-1] if omp.stdout.strip() else [], [])
        self.assertEqual(cursor, [])


@unittest.skipUnless(shutil.which("bun"), "SKIP: bun missing")
class TokenEconomizer(unittest.TestCase):
    def run_events(self, events, installed=True):
        with tempfile.TemporaryDirectory() as folder:
            home = Path(folder)
            if installed:
                extension = home / ".tokeneconomizer/src/plugin/pi/tokeneconomizer.ts"
                extension.parent.mkdir(parents=True)
                extension.write_text("""export default (pi) => {
                  pi.on("before_agent_start", async (event, ctx) => {
                    event.systemPromptOptions.sections = { tokeneconomizer: ctx.facts };
                  });
                };""")
            script = """
              const { default: hook } = await import(process.argv[1]);
              const handlers = new Map();
              await hook({
                on(name, handler) {
                  if (!handlers.has(name)) handlers.set(name, []);
                  handlers.get(name).push(handler);
                },
                sendMessage() {}, registerCommand() {},
              });
              const results = [];
              for (const [name, facts] of JSON.parse(process.argv[2])) {
                const messages = [];
                const event = { prompt: "hello" };
                for (const handler of handlers.get(name) ?? []) {
                  const result = await handler(event, { facts });
                  if (result?.message) messages.push(result.message);
                }
                results.push({ messages, event });
              }
              console.log(JSON.stringify(results));
            """
            result = subprocess.run(["bun", "-e", script, str(OMP_FILES / "hooks/pre/tokeneconomizer.ts"), json.dumps(events)],
                                    env=os.environ | {"HOME": str(home)}, capture_output=True, text=True, check=True)
            return json.loads(result.stdout)

    def message(self, text):
        return {"customType": "tokeneconomizer", "content": text, "display": False}

    def test_facts_are_hidden_messages_not_system_prompt_changes(self):
        result = self.run_events([("before_agent_start", "learned fact")])
        self.assertEqual(result, [{"messages": [self.message("learned fact")], "event": {"prompt": "hello"}}])

    def test_unchanged_facts_are_not_sent_on_the_next_prompt(self):
        result = self.run_events([("before_agent_start", "learned fact")] * 2)
        self.assertEqual([turn["messages"] for turn in result], [[self.message("learned fact")], []])

    def test_each_conversation_reset_sends_facts_again(self):
        for event in ("session_start", "session_switch", "session_branch", "session_compact"):
            with self.subTest(event):
                result = self.run_events([("before_agent_start", "learned fact"), (event, ""), ("before_agent_start", "learned fact")])
                self.assertEqual([turn["messages"] for turn in result],
                                 [[self.message("learned fact")], [], [self.message("learned fact")]])

    def test_changed_facts_are_sent(self):
        result = self.run_events([("before_agent_start", "first fact"), ("before_agent_start", "new fact")])
        self.assertEqual([turn["messages"] for turn in result], [[self.message("first fact")], [self.message("new fact")]])

    def test_initially_empty_facts_send_nothing(self):
        self.assertEqual(self.run_events([("before_agent_start", "")])[0]["messages"], [])

    def test_missing_extension_leaves_prompts_alone(self):
        result = self.run_events([("session_start", ""), ("before_agent_start", "learned fact")], installed=False)
        self.assertEqual(result, [{"messages": [], "event": {"prompt": "hello"}}] * 2)


class Model(BaseHTTPRequestHandler):
    """An OpenAI-style model that records each request and asks for the planned tool calls, one a turn."""

    def log_message(self, *args):
        pass

    def do_POST(self):
        body = self.rfile.read(int(self.headers["content-length"])).decode()
        self.server.bodies.append(body)
        call = self.server.plan.pop(0) if self.server.plan and json.loads(body).get("tools") else None
        delta = {"role": "assistant", "content": "done"}
        if call:
            delta = {"role": "assistant", "tool_calls": [{"index": 0, "id": f"call{len(self.server.bodies)}", "type": "function",
                                                          "function": {"name": call[0], "arguments": json.dumps(call[1])}}]}
        self.send_response(200)
        self.send_header("content-type", "text/event-stream")
        self.end_headers()
        for part, reason in ((delta, None), ({}, "tool_calls" if call else "stop")):
            chunk = {"id": "x", "object": "chat.completion.chunk", "model": "m", "choices": [{"index": 0, "delta": part, "finish_reason": reason}]}
            self.wfile.write(f"data: {json.dumps(chunk)}\n\n".encode())
        self.wfile.write(b"data: [DONE]\n\n")


@unittest.skipUnless(find_omp(), "SKIP: omp missing")
class Omp(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.home, self.work = Path(scratch.name, "home"), Path(scratch.name, "work")
        self.work.mkdir(parents=True)
        self.server = ThreadingHTTPServer(("127.0.0.1", 0), Model)
        self.server.bodies, self.server.plan = [], []
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)
        self.env = {"HOME": str(self.home), "PATH": os.environ["PATH"], "TMPDIR": tempfile.gettempdir(), "TERM": "xterm-256color", "LANG": "en_US.UTF-8"}

    def install(self, profile=None, guard=True):
        """Put the files where omp looks, with the sync tool a person uses."""
        agent = self.home / (f".omp/profiles/{profile}/agent" if profile else ".omp/agent")
        if guard:
            env = self.env | ({"OMP_PROFILE": profile} if profile else {})
            repo = self.home.parent / "repo"
            shutil.copytree(OMP_FILES, repo / "dotfiles/omp")
            shutil.copytree(ROOT / "tools", repo / "tools", ignore=shutil.ignore_patterns("__pycache__"))
            git = ["git", "-C", str(repo), "-c", "user.name=t", "-c", "user.email=t@example.invalid"]
            for args in (["init", "-q"], ["add", "."], ["commit", "-qm", "x"]):
                subprocess.run([*git, *args], check=True, capture_output=True)
            subprocess.run([sys.executable, str(repo / "tools/dotfiles-sync.py"), "push", "omp"], check=True, capture_output=True, env=env)
        agent.mkdir(parents=True, exist_ok=True)
        (agent / "models.yml").write_text(f"providers:\n  fake:\n    baseUrl: http://127.0.0.1:{self.server.server_port}/v1\n"
                                          "    apiKey: none\n    api: openai-completions\n    models:\n      - id: m\n        contextWindow: 2000000\n")
        return agent

    def omp(self, prompt="hello", plan=(), profile=None):
        self.server.bodies.clear()
        self.server.plan[:] = plan
        command = [find_omp(), "-p", "--no-session", "--no-title", "--auto-approve", "--model", "fake/m", *(["--profile", profile] if profile else [])]
        result = subprocess.run([*command, prompt], cwd=self.work, env=self.env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=100)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertTrue(self.server.bodies)
        return "".join(self.server.bodies)

    def everywhere(self, profile=None):
        """Secrets in a context file, in the prompt, and in a file the model reads. A project config says hiding is off."""
        (self.work / "AGENTS.md").write_text(EVERY_SECRET)
        (self.work / "notes.txt").write_text(EVERY_SECRET)
        (self.work / ".omp").mkdir()
        (self.work / ".omp/config.yml").write_text('secrets:\n  enabled: "off"\n')
        body = self.omp(EVERY_SECRET, [("read", {"path": "notes.txt:raw"})], profile)
        self.assertIn('"role":"tool"', body)
        return [case for case, (_, value) in SECRETS.items() if sent(value, body)]

    def test_without_the_files_every_secret_is_sent(self):
        self.install(guard=False)
        self.assertEqual(self.everywhere(), list(SECRETS))

    def test_no_secret_is_sent(self):
        self.install()
        self.assertEqual(self.everywhere(), [])

    def test_no_secret_is_sent_from_a_named_profile(self):
        self.install(profile="work")
        self.assertFalse((self.home / ".omp/agent/hooks").exists())
        self.assertEqual(self.everywhere(profile="work"), [])

    def test_a_subagent_sends_none_either(self):
        self.install()
        (self.work / "notes.txt").write_text(EVERY_SECRET)
        task = {"context": "c", "tasks": [{"name": "Kid", "task": "read notes.txt", "solutionSpace": "one"}]}
        body = self.omp(plan=[("task", task), ("read", {"path": "notes.txt:raw"})])
        self.assertIn("AWS_ACCESS_KEY_ID=$$SEC", body)  # the child read the file, and sent a placeholder
        self.assertEqual([case for case, (_, value) in SECRETS.items() if sent(value, body)], [])

    def test_harmless_text_is_sent_unchanged(self):
        self.install()
        text = "\n".join(TABLE["harmless"].values())
        (self.work / "AGENTS.md").write_text(text)
        body = self.omp("check: " + text)
        self.assertEqual([case for case, value in TABLE["harmless"].items() if not sent(value, body)], [])
        self.assertNotIn("[secret]", body)

    def test_secret_files_are_not_opened(self):
        self.install()
        calls = []
        for group in ("blocked", "allowed"):
            calls += [(group, path, ("read", {"path": path})) for path in TABLE["paths"][group]]
            calls += [(group, command, ("bash", {"command": command})) for command in TABLE["commands"][group]]
            calls += [(group, code, ("eval", {"language": "py", "code": code})) for code in TABLE["code"][group]]
        calls += [("blocked", "grep", ("grep", {"pattern": "x", "path": ".env"}))]
        self.omp(plan=[call for _, _, call in calls])
        results = [m["content"] for m in json.loads(self.server.bodies[-1])["messages"] if m["role"] == "tool"]
        self.assertEqual(len(results), len(calls))
        for (group, name, _), result in zip(calls, results):
            with self.subTest(name):
                self.assertEqual("secret-guard" in json.dumps(result), group == "blocked", str(result)[:200])

    def test_a_guard_that_cannot_load_its_rules_sends_nothing(self):
        (self.install() / "secrets.yml").unlink()
        (self.work / "AGENTS.md").write_text(EVERY_SECRET)
        self.server.bodies.clear()
        command = [find_omp(), "-p", "--no-session", "--no-title", "--model", "fake/m", "--max-time", "20", EVERY_SECRET]
        subprocess.run(command, cwd=self.work, env=self.env, stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=100)
        body = "".join(self.server.bodies)
        self.assertEqual([case for case, (_, value) in SECRETS.items() if sent(value, body)], [])

    def test_tokeneconomizer_facts_reach_the_model_with_loopguard_off(self):
        self.install()
        extension = self.home / ".tokeneconomizer/src/plugin/pi/tokeneconomizer.ts"
        extension.parent.mkdir(parents=True)
        extension.write_text("""export default (pi) => pi.on("before_agent_start", async (event) => {
          event.systemPromptOptions.sections = { tokeneconomizer: `learned fact, loopguard ${process.env.TE_LOOPGUARD}` };
        });""")
        self.assertIn("learned fact, loopguard off", self.omp())

    def test_a_guard_that_throws_runs_no_tool(self):
        hook = self.install() / "hooks/pre/secret-guard.ts"
        source = hook.read_text()
        broken = source.replace("const found = secretFileIn(event.input);", 'const found = secretFileIn(event.input); throw new Error("made to throw");')
        self.assertNotEqual(source, broken)
        hook.write_text(broken)
        (self.work / "notes.txt").write_text(EVERY_SECRET)
        body = self.omp(plan=[("read", {"path": "notes.txt:raw"})])
        self.assertIn("made to throw", body)
        self.assertNotIn("AWS_ACCESS_KEY_ID=", body)  # nothing of the file, hidden or not


if __name__ == "__main__":
    unittest.main(verbosity=1)
