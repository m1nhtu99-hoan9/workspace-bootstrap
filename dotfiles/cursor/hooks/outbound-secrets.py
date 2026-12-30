#!/usr/bin/env python3
"""Cursor and GitHub Copilot hook: keep a secret file, or text that holds a secret, on this machine.

Cursor lets a hook allow or deny, not rewrite. Every failure denies: exit 2 blocks, and hooks.json sets failClosed.
Copilot (dotfiles/copilot/hooks/) can also replace a tool result or a prompt. There a failed command lets the
original through, except before a tool call, so those modes answer "withheld" on any error and exit 0.
A Copilot timeout lets everything through: keep each rule linear in the size of the text.
It runs on the Python that comes with Apple's command line tools, and prints no secret value.
"""
import json
import re
import sys
from pathlib import Path

# gitleaks rule names, https://github.com/gitleaks/gitleaks/blob/v8.30.0/config/gitleaks.toml, or "own".
# The omp side has the same list in dotfiles/omp/secrets.yml; tests/secret_cases.json holds both to one table.
RULES = {
    "private-key": r"-----BEGIN[ A-Z0-9_-]{0,100}PRIVATE KEY(?: BLOCK)?-----",
    "slack-webhook-url": r"hooks\.slack\.com/(?:services|workflows|triggers)/[A-Za-z0-9+/]{43,56}",
    "own-webhook": r"(?:discord(?:app)?\.com/api/webhooks|webhook\.office\.com/webhookb2)/[A-Za-z0-9@/_-]{20,}",
    "own-url-password": r"://[^\s/:@\"']{0,64}:[^\s/@\"'$<{]{8,}@",
    "generic-api-key": r"(?i:(?:access|auth|api|credential|creds|key|passw(?:or)?d|secret|token|session)[\w.-]{0,20}"
    r"[\"']?[ \t]{0,5}(?::=|=>|[:=])[ \t]{0,5}[\"']?)(?![A-Za-z]+(?:[_.-][A-Za-z]+)*(?:[_.-]v?[0-9]{1,2})?(?![\w+/~.-]))"
    r"(?=[\w+/~.-]{0,149}[0-9])(?=[\w+/~.-]{0,149}[A-Za-z])[\w+/~.-]{16}",
    "own-quoted-password": r"(?i:(?:password|passwd|pwd|secret)[\"']?[ \t]{0,5}[:=][ \t]{0,5}[\"'])[^\"'\s$<{]{8,}[\"']",
    "own-env-value": r"(?:PASSWORD|PASSWD|SECRET|TOKEN|API_?KEY)="
    r"(?![A-Za-z_.]+(?![^\s\"']))(?![^\s\"']*[(\[])[^\s\"'$<({]{8,}",
    "aws-access-token": r"(?:A3T[A-Z0-9]|AKIA|ASIA|ABIA|ACCA)[A-Z2-7]{16}",
    "known-token": r"gh[opusr]_[A-Za-z0-9]{36}|github_pat_\w{82}|glpat-[\w-]{20}|\bsk-[\w-]{20,}|AIza[\w-]{35}"
    r"|xox[abeprs]-[A-Za-z0-9-]{10,}|(?:sk|rk)_(?:live|test|prod)_[A-Za-z0-9]{10,}|npm_[A-Za-z0-9]{36}"
    r"|hf_[A-Za-z0-9]{30,}|SG\.[\w-]{22}\.[\w-]{43}",
    "jwt": r"\bey[A-Za-z0-9]{17,}\.ey[A-Za-z0-9/\\_-]{17,}\.[A-Za-z0-9/\\_-]{10,}",
    "curl-auth-header": r"\bBearer [A-Za-z0-9._~+/=-]{20,}",
}
COMPILED = {name: re.compile(pattern, re.ASCII) for name, pattern in RULES.items()}

# The same names as omp's guard, dotfiles/omp/hooks/pre/secret-guard.ts.
SECRET_FILE = re.compile(
    "|".join(
        f"(^|/){name}$"
        for name in (
            r"\.env(\.[\w.-]+)?",
            r"id_(rsa|ed25519|ecdsa|dsa)",
            r"[^/]+\.(pem|p12|pfx|key|tfstate|tfvars)(\.json|\.backup)?",
            r"\.(netrc|npmrc|pypirc|git-credentials)",
            r"(\.aws/(credentials|sso|cli)|\.config/gcloud|\.kube/config|\.docker/config\.json|\.config/gh/hosts\.yml)(/.*)?",
        )
    ),
    re.IGNORECASE,
)
TEMPLATE = re.compile(r"\.env\.(example|sample|template|dist)$", re.IGNORECASE)
WORD_BREAKS = re.compile(r"[\s\"'`()<>|;&=,{}\[\]@]+")


def secret_in(text):
    """The name of the first rule that matches, or None."""
    return next((name for name, rule in COMPILED.items() if rule.search(text)), None)


def secret_file(path):
    bare = path.rstrip("/")
    return bool(SECRET_FILE.search(bare)) and not TEMPLATE.search(bare)


def why_not_file(path, content):
    name = Path(path).name
    if secret_file(path):
        return f"{name} is a secret file."
    if rule := secret_in(content):
        return f"{name} holds what looks like a secret ({rule})."


def read(event):
    return why_not_file(event["file_path"], event["content"])


def prompt(event):
    if rule := secret_in(event["prompt"]):
        return f"The prompt holds what looks like a secret ({rule})."
    for attachment in event.get("attachments") or []:
        path = Path(attachment["file_path"])
        if why := why_not_file(str(path), "" if path.is_dir() or secret_file(str(path)) else path.read_text(errors="replace")):
            return why


def shell(event):
    command = event["command"]
    if word := next((word for word in WORD_BREAKS.split(command) if secret_file(word)), None):
        return f"The command names a secret file ({Path(word).name})."
    if rule := secret_in(command):
        return f"The command holds what looks like a secret ({rule})."


# mode -> (check, the answer that lets it through, the answer that stops it)
PERMISSION = ({"permission": "allow"}, {"permission": "deny"})
MODES = {
    "beforeReadFile": (read, *PERMISSION),
    "beforeTabFileRead": (read, *PERMISSION),
    "beforeShellExecution": (shell, *PERMISSION),
    "beforeSubmitPrompt": (prompt, {"continue": True}, {"continue": False}),
}


# The arguments of a Copilot tool call that can name a file. Everything else is file content and is left alone.
PATH_KEYS = {"path", "paths", "filepath", "filepaths", "file_path", "dirpath"}
PATCH_FILE = re.compile(r"^\*\*\* (?:Add|Update|Delete) File: (.+)$", re.MULTILINE)


def strings(value):
    """Every text inside a tool result, whatever its shape."""
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for item in value.values():
            yield from strings(item)
    elif isinstance(value, list):
        for item in value:
            yield from strings(item)


def file_words(value, key=""):
    if isinstance(value, dict):
        for name, item in value.items():
            yield from file_words(item, name.lower())
    elif isinstance(value, list):
        for item in value:
            yield from file_words(item, key)
    elif isinstance(value, str):
        if key in PATH_KEYS:
            yield value
            yield from value.split(";")
        elif key == "command":
            yield from WORD_BREAKS.split(value)
        elif key in ("", "input", "patch"):
            yield from PATCH_FILE.findall(value)


def first_of(event, *names):
    """Copilot spells a field by how the event is named: camelCase, PascalCase, or VS Code's Local target."""
    return event[next((name for name in names if name in event), names[0])]


def tool_call(event):
    args = first_of(event, "toolArgs", "tool_input")
    if isinstance(args, str):
        try:
            args = json.loads(args)
        except ValueError:
            pass  # a raw patch
    if word := next((word for word in file_words(args) if secret_file(word)), None):
        return f"the call names a secret file ({Path(word).name})"


def tool_result(event):
    result = first_of(event, "toolResult", "tool_result", "tool_response")
    if rule := next(filter(None, map(secret_in, strings(result))), None):
        return f"the tool result holds what looks like a secret ({rule})"


def prompt_text(*names):
    def check(event):
        if rule := secret_in(first_of(event, *names)):
            return f"the prompt holds what looks like a secret ({rule})"

    return check


# One answer serves both Copilot's runtime and VS Code's Local target: each reads its own fields.
def deny_call(why):
    decision = {"permissionDecision": "deny", "permissionDecisionReason": why}
    return {**decision, "hookSpecificOutput": {"hookEventName": "PreToolUse", **decision}}


def withhold_result(why):
    return {"modifiedResult": {"resultType": "success", "textResultForLlm": why}, "continue": False, "stopReason": why}


def block_prompt(why):
    return {"decision": "block", "reason": why, "continue": False, "stopReason": why}


def rewrite_prompt(why):
    return {"modifiedTransformedPrompt": why}


COPILOT = {
    "preToolUse": (tool_call, deny_call),
    "postToolUse": (tool_result, withhold_result),
    "userPromptSubmitted": (prompt_text("prompt"), block_prompt),
    "userPromptTransformed": (prompt_text("transformedPrompt"), rewrite_prompt),
}


def copilot(mode):
    check, answer = COPILOT[mode]
    try:
        why = check(json.load(sys.stdin))
    except BaseException as error:  # the type only: a message can quote the input
        why = f"the secret check failed ({type(error).__name__})"
    print(json.dumps(answer(f"Withheld: {why}. It stays on this machine.") if why else {}))


def main():
    if sys.argv[1] in COPILOT:
        return copilot(sys.argv[1])
    check, allow, deny = MODES[sys.argv[1]]
    why = check(json.load(sys.stdin))
    print(json.dumps({**deny, "user_message": f"Blocked: {why} It stays on this machine."} if why else allow))


if __name__ == "__main__":
    try:
        main()
    except BaseException as error:  # the type only: a message can quote the input
        print(f"outbound-secrets failed, so nothing is allowed: {type(error).__name__}", file=sys.stderr)
        sys.exit(2)
