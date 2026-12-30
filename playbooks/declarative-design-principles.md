# Declarative design principles (language-neutral core)

**Load when:** modelling states or messages, parsing input, choosing between returning errors and throwing, deciding where I/O lives, or reviewing "optional-field soup".
**Status:** draft v0.1. These are *defaults to apply with judgement*, not laws. Derived from the Python guide (verified there with running code) and generalised by me, so the generalisation is `my-inference`.

## Core defaults (each: rule · reason · neutral before/after)
1. **Model states as a tagged union (sum type).** One case per state; each case carries only its own data.
   - Reason: a state that cannot be built cannot be mishandled.
   - Before: `{status: string, settledAt?: date, reason?: string}` → After: `Pending | Settled(settledAt) | Failed(reason)`.
2. **Parse at the boundary into precise types; fail loudly.** After the edge, the core never sees raw or invalid input. (Alexis King, "Parse, don't validate".)
   - Before: `if raw.amount is not null` scattered in the core → After: `amount = parseAmount(raw)` once; the core takes `Amount`.
3. **Handle every case, and make the compiler or type checker prove it.** Use exhaustive matching on unions; a new case must break the build.
   - Before: `else: return "unknown"` → After: a match with no catch-all.
4. **Prefer immutable values.** Change by creating a new value.
5. **Pure core, imperative shell.** Calculations take inputs and return outputs; I/O, clocks and randomness sit at the edge.
6. **Expected failures are values; bugs are exceptions.** Return a result for domain failures the caller can handle; let programmer errors crash.
   - Language decides: follow the codebase idiom, never both in one layer.
7. **No silent defaults or fallbacks.** If a default is the product rule, make it visible and named.
8. **Declarative over imperative where it reads better:** a comprehension, a map or a fold instead of a loop that mutates, but only when the next reader finds it clearer.

## When NOT to apply (check before you push these)
1. The case list is open-ended or changes daily (use data, not a union).
2. Only two cases and no behaviour per case; a flag is clearer.
3. The team's norms or the existing public API use another style; readability for the next maintainer wins. Do not rewrite stable code to match.
4. A hot loop where allocation matters and the mutation is local.
5. A throwaway script or spike (King calls these "ideals to strive for, not strict requirements").
6. A clever one-liner that costs more reading effort than the loop it replaces.

## Evals
Shared with the Python guide: `evals/python-functional-guide.cases.json` (the core is language-neutral; the cases use Python only because that is what the box can run).
