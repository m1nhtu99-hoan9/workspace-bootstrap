# Python functional guide for coding agents (tagged unions, parse at the boundary)

> **APPENDIX (Python and Pydantic specifics).** This file is the Python-specific appendix: Pydantic v2 syntax, `match`/`assert_never`, and the tested examples. Examples live in `examples/py/` in this package.

**Load when:** you write or review Python that models states, parses input, or handles errors, especially when Pydantic is already a dependency. **Skip when:** throwaway scripts, one-off data wrangling, or the "when NOT to" list below applies.
**Status:** draft v0.1, **untested against Thomas's agents**. Code examples were run (see "Verification"). Evidence labels: **verified** (I fetched or ran it), **inference** (my reasoning), **reported** (second-hand).

## Answer first (the rules)

1. **Model each state as its own type; join them in a tagged union.** One class per case, a `Literal` field as the tag, one union. No `status: str` plus a bag of `Optional` fields. *Why: an illegal combination (settled but no timestamp) then cannot be built.*
2. **Parse once, at the boundary, into those types. Fail loudly.** Use `TypeAdapter(Annotated[A | B | C, Field(discriminator="tag")])` for raw dicts/JSON. Everything inside the system takes the parsed types, never `dict[str, Any]`. *Why: Alexis King's "Parse, don't validate".*
3. **Consume unions with `match`, and end with `assert_never`.** A new case then fails the type checker, not production.
4. **Freeze values.** `ConfigDict(frozen=True, extra="forbid")` for models; `@dataclass(frozen=True, slots=True)` for internal values. Change by copying, not mutating.
5. **Pure core, imperative shell.** Decisions are pure functions of values; I/O, clocks, randomness and exit codes live at the edge.
6. **Declarative over imperative when it is clearer:** comprehensions, `itertools`, `sum`/`any`/`all`, `dict` building from pairs. A plain loop is fine when it reads better (see "when NOT").
7. **Errors:** recommendation below (typed `Result` for expected domain failures, exceptions for the rest).
8. **No silent defaults, no silent fallbacks.** `.get("x") or default`, a catch-all `else: return "unknown"`, and `except Exception: pass` are all "liberal" behaviour that hides bad input.

## 1. Tagged union with a Literal discriminator (Pydantic v2)

**Before** (imperative, stringly-typed; the illegal state leaks into behaviour):
```python
def describe_before(t: dict[str, Any]) -> str:
    status = t.get("status")
    if status == "pending":
        return "waiting"
    elif status == "settled":
        if t.get("settled_at") is not None:
            return f"settled at {t['settled_at']}"
        return "settled (when? unknown)"
    elif status == "failed":
        return "failed: " + (t.get("reason") or "no reason")
    return "unknown"
```
**After:**
```python
class _Frozen(BaseModel):
    model_config = ConfigDict(frozen=True, extra="forbid")

class Pending(_Frozen):  status: Literal["pending"]
class Settled(_Frozen):
    status: Literal["settled"]
    settled_at: datetime
class Failed(_Frozen):
    status: Literal["failed"]
    reason: str

type Transfer = Annotated[Pending | Settled | Failed, Field(discriminator="status")]
transfer_adapter = TypeAdapter(Transfer)          # the boundary parser

def describe(t: Pending | Settled | Failed) -> str:
    match t:
        case Pending():                 return "waiting"
        case Settled(settled_at=at):    return f"settled at {at.isoformat()}"
        case Failed(reason=why):        return f"failed: {why}"
        case _ as unreachable:          assert_never(unreachable)
```
Full runnable file: `examples/py/ex1_before_after.py`.

**What the docs say (verified, docs.pydantic.dev "Unions", fetched 2026-10-18):**
- Pydantic recommends discriminated unions: "more performant and more predictable than untagged unions".
- Syntax: a field typed `Cat | Dog | Lizard = Field(discriminator='pet_type')`, each member with a `Literal` field of that name. `Annotated[... | ..., Field(discriminator='x')]` is also shown.
- `TypeAdapter` is the documented way to validate "a union, and solely a union".
- Plain unions use "smart mode" by default; `left_to_right` "often leads to unexpected results" (their wording) because a numeric string can coerce into the first member. Do not rely on untagged unions for domain states.
- Nested discriminators: use nested `Annotated` types, only one discriminator per field.
- If there is no single tag field, use a callable `Discriminator` with `Tag`, and handle both dict and model inputs (docs warning).

**Errors you will see (run on Pydantic 2.14.1):** missing field → `missing` at `('settled','settled_at')`; unknown tag → `union_tag_invalid`; extra key with `extra="forbid"` → `extra_forbidden`.

## 2. Parse, don't validate (Alexis King, 2019; verified)
- King's definition: a parser "consumes less-structured input and produces more-structured output"; the difference from validation is "how information is preserved". `validate` returns nothing; `parse` returns a more precise type.
- Do the checks "right on the boundary between a program and the outside world", then never re-check.
- "Use a data structure that makes illegal states unrepresentable." "Push the burden of proof upward as far as possible, but no further."
- "Avoid the temptation to just stick a `Bool` in a record somewhere because it's needed by the function you're currently writing."
- "Treat functions that return `m ()` with deep suspicion" (Python reading, **inference**: be suspicious of `def validate_x(...) -> None` whose only job is to raise).
- He also says to treat these as "ideals to strive for, not strict requirements". Use that as the brake (see "when NOT").
- Pydantic's own docs say its "validation" really means "instantiating a model that adheres to specified types" and that it guarantees the output, not the input (verified, docs.pydantic.dev "Models").

**Agent checklist at a boundary** (HTTP body, queue message, file, env, LLM output):
1. Name the raw type (`bytes`/`str`/`dict`), the parsed type, and the failure type.
2. Parse with `model_validate_json` / `TypeAdapter.validate_json` for JSON text (the docs call it generally faster than manual `json.loads` first).
3. Catch `ValidationError` once, at the edge, and turn it into the system's error response. Do not catch it deep inside.
4. Use `extra="forbid"` for inputs you own. Default is to ignore extra keys silently (verified, docs "Extra data"), which is the liberal behaviour you should choose on purpose, not by default.

## 3. Immutability
- `frozen=True` is "faux immutability": assignment raises, but a mutable field value (a `dict`) can still be changed (verified, docs). Prefer `tuple`, `frozenset`, `Mapping` read-only types in fields.
- `model_copy(update=...)` does **not** validate the update (verified, docs wording "optional updates that aren't validated"). To change a validated value, build it again through the constructor or `model_validate`.
- `model_construct()` skips validation. Only for data you already trust (verified, docs caution).

## 4. Errors: recommendation and its trade-off (**inference**, my recommendation)
- **Expected domain failures the caller must handle** (invalid amount, insufficient funds, upstream says "no"): return a typed `Result[T, E]` whose `E` is a small tagged union; handle with `match`. *Trade-off:* more ceremony, unfamiliar to many Python teams, and libraries do not speak it.
- **Programmer errors and unexpected infrastructure failures** (bug, disk full, network down): raise exceptions; handle at the shell (log, retry, 5xx). *Trade-off:* exceptions are invisible in signatures.
- **Boundary parsing:** let `ValidationError` propagate to the edge; do not wrap every parse in `Result` unless the caller really branches on it.
- **Team norm check first:** if the team's code uses exceptions everywhere, introduce `Result` at one seam only, say why, and stop there.
- Example (`examples/py/ex2_result_and_shell.py`): `Ok[T]`/`Err[E]` frozen dataclasses, `type Result[T, E] = Ok[T] | Err[E]`.

## 5. Pure core, imperative shell, and loops
- A function in the core takes values and returns values. If it needs "now", a random number or a database row, pass it in.
- Prefer `[f(x) for x in xs if p(x)]`, `sum(...)`, `any(...)`, `dict(zip(...))`, `itertools.groupby` (needs sorted input) over append-in-a-loop.
- Keep a loop when: it has an early return on the first error, three or more nested conditions, or the comprehension needs a comment to be understood. Readability wins (item 1 in the "when NOT" list).

## 6. When NOT to apply (say this out loud instead of silently applying it)
1. **Readability cost:** a 10-line script, a notebook cell, a migration run once. A dict is fine; type it with `TypedDict` if you want hints.
2. **Team norms:** the repo already uses a different pattern (exceptions, plain dataclasses, attrs, no Pydantic). Match it, and propose the change in a ticket or PR note, do not slip it in.
3. **Dynamic or open-ended data:** passthrough of JSON you do not interpret (proxying a payload), or genuinely free-form metadata. Use `dict[str, object]` there, named and documented.
4. **Performance-critical inner loops:** measure before replacing a loop. (**inference**, no benchmark run.)
5. **Few cases that will never grow:** a boolean flag may be honest. King: "use your best judgement … ideals, not strict requirements" (verified).
6. **Existing public API:** do not change shapes that external clients depend on. Use expand/contract.
Also: user-facing text input is a place to be flexible about **format** (spaces, case) but strict about **meaning**.

## Verification (what I actually ran)
- Environment: Python 3.13.5, `pydantic` 2.14.1, `mypy` 2.4.0 in a venv on the box. Files in `examples/py/`.
- `ex1_before_after.py` and `ex2_result_and_shell.py`: ran, printed the outputs quoted above; `mypy --strict` reports no issues on both.
- `ex3_exhaustive_bad.py` (a `match` missing a case): `mypy --strict` reported `Argument 1 to "assert_never" has incompatible type "C"; expected "Never"`. So the exhaustiveness claim is **verified for mypy**. I did not run pyright.
- Python docs (docs.python.org `typing`, fetched): `assert_never` is for exhaustiveness checking, added 3.11, and "at runtime, this throws an exception when called". `type` statement is new in 3.12 (use `TypeAlias` or plain assignment on older Pythons).
- Not verified: behaviour on Python < 3.12 or Pydantic < 2.8 (smart-mode details changed in 2.8 per the docs); performance claims.

## Eval prompts (5 should-trigger, 5 should-not-trigger)
Cases and regex asserts are in `evals/python-functional-guide.cases.json`. Short list:
- **Should trigger:** model a payment lifecycle; parse a webhook body; replace an `isinstance` chain; add a new state to an existing union; review a function that takes `dict[str, Any]`.
- **Should not trigger:** quick one-off CSV rename script; explain what a decorator is; add a CLI flag to an existing argparse script; port a bash snippet; answer a question about pandas groupby.
