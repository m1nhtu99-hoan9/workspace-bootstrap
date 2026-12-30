# Functional design principles (from Granin, *Functional Design and Architecture*)

**Load when:** designing or reviewing structure in functional or functional-leaning code (domain models, interpreters, state, errors, effects boundaries); weighing a functional approach against the OO habits of an enterprise team; reading the "Aniche vs Granin" section.
**Status:** draft v0.1, untested against any agent. Core is language-neutral. Haskell appears only in the labelled appendix at the end.

## Source and labels (read this first)
- **Book:** Alexander Granin, *Functional Design and Architecture* (examples in Haskell), Manning, September 2024, ISBN 9781617299612, 456 pages; technical editor Arnaud Bailly (O'Reilly lists November 2024). **Verified from:** the Manning page (themes, "many standard OO patterns are unsuitable or unnecessary for FP applications") and the O'Reilly/Simon & Schuster tables of contents (part, chapter, section titles). A public GitHub summary of his methodology (`graninas/functional-declarative-design-methodology`) was fetched only as a search snippet, not read in full. **Not read:** the book's body text. Haskell code in the book is not reproduced here.
- **`verified-from-source`** = the book teaches this topic: a chapter or section title or the publisher text names it. I cite the chapter or section number. It does **not** mean I read his argument. Rule wording, reason and pseudocode are **my wording**.
- **`my-inference`** = my elaboration or reconciliation. Treat as a proposal.
- Granin calls the book "opinionated" (publisher page). Treat each principle as a lens, not a law.
- **Testing note:** the book covers property-based and white-box testing (ch.15). Thomas treats testing styles as inspiration, not rules. Nothing here is a mandatory testing rule.

## The principles
Format: **Rule** · **Reason** · **Before → After** (neutral pseudocode) · **Term** · **Not when**.

### F1. Describe what, interpret elsewhere (Functional Declarative Design) · `verified-from-source` (publisher page; Part 1, ch.1 to 2)
- **Rule:** write business logic as a description of what should happen, in domain terms, and keep the machinery that makes it happen in separate interpreters.
- **Reason (inference):** the description can be read, checked and run in more than one way.
- **Before → After:**
  ```
  fn charge(): http.post(url, body); db.insert(row); log("done")
  fn chargeScript(): [Charge(amount), Record(row), Note("done")]   # data
  fn run(script, world): …                                          # interpreter
  ```
- **Term:** Functional Declarative Design (FDD).
- **Not when:** the script is three lines and has one runner. A plain function is enough.

### F2. Name and shrink the complexity: essential vs accidental · `verified-from-source` (§1.3, §1.3.1 "Low coupling, high cohesion")
- **Rule:** before choosing a pattern, say which complexity is inherent in the problem and which came from your solution. Reduce coupling, raise cohesion.
- **Reason (inference):** you can only remove the accidental part.
- **Before → After:** "we need a framework" → "the inherent part is three states and two rules; the framework is accidental".
- **Term:** essential and accidental complexity (Brooks' terms; the section title uses them).
- **Not when:** never skip the naming; skip only the long essay.

### F3. Use purity, immutability, determinism and strong types as design tools · `verified-from-source` (§1.5.1, §1.5.2)
- **Rule:** keep calculations pure and values immutable; let the type system rule out states.
- **Reason (inference):** a pure unit has no hidden inputs, so it is easy to read, reuse and move.
- **Before → After:** `total()` reads a global clock and a cache → `total(items, now)`.
- **Term:** immutability, purity, determinism.
- **Not when:** the unit is mostly I/O; purity buys little there (see F8).

### F4. Design top-down and iteratively, from requirements to layers · `verified-from-source` (§2.1.3, §2.2.1)
- **Rule:** collect requirements, sketch the architecture layers, then fill in; revisit as you learn.
- **Reason (inference):** it matches how decisions become reversible (see Elevator material).
- **Term:** top-down iterative development, architecture layers, requirements in mind maps (§2.1.5).
- **Not when:** a spike where you do not yet know the domain; learn first, then draw layers.

### F5. Hide a subsystem behind a functional interface (Service Handle) · `verified-from-source` (§4.2.2 "The Service Handle pattern", §4.2.4 "Mocking with the Service Handle pattern")
- **Rule:** represent a service as a value holding its operations; callers receive the value, not a concrete module.
- **Reason (inference):** you can pass a real one, a fake or a recording one.
- **Before → After:**
  ```
  fn sendReport(): smtp.send(...)
  fn sendReport(mail: {send: fn(Message)->Result}): mail.send(...)
  ```
- **Term:** Service Handle pattern.
- **Not when:** there is one implementation and no test or swap need; call it directly.

### F6. Model the domain as a small embedded language (eDSL) with algebraic data types · `verified-from-source` (§5.1 "Approaching embedded DSLs", §5.2 "Modeling eDSLs with algebraic data types")
- **Rule:** when a domain has a vocabulary of actions, define that vocabulary as a tagged union and write scripts in it.
- **Reason (inference):** the union is a precise, closed list of what is allowed.
- **Before → After:** string commands `"start"`, `"stop"` → `Command = Start(id) | Stop(id) | Read(sensor)`.
- **Term:** embedded domain-specific language; algebraic data types; "domain specific vs domain centric" (§5.1.2).
- **Not when:** the vocabulary is open-ended or changes daily; a data format or config may fit better.

### F7. Separate computation from interpretation (free monads; hierarchical) · `verified-from-source` (§6.2.1 "Decoupling of computation and interpretation", §6.2.3 "Advantages and disadvantages", §6.4.2 "Hierarchical free eDSLs")
- **Rule:** if you need the *same* script run by several interpreters (real, simulated, recording, dry-run), model the script as a data structure and write an interpreter per use.
- **Reason (inference):** one logic, several worlds. Granin presents this as the functional counterpart of an OO interface (publisher page: "free monads separating computation from interpretation").
- **Before → After:** logic calls `db.save(x)` directly → logic yields `Save(x)`; `prodInterp` writes to the DB, `testInterp` records.
- **Term:** free monad, interpreter, hierarchical free monads.
- **Not when (important):** a **simple interface of functions (F5) does the job** and the team cannot read monadic code. Free monads add machinery, indirection and learning cost. The book lists "advantages and disadvantages" (§6.2.3); I did not read them, so the cost judgement here is **my-inference**. Do not introduce this into an enterprise OO codebase (see the decision rule below).

### F8. Make state changes explicit and controlled · `verified-from-source` (§7.2.1 argument-passing, §7.2.2 state monad, §7.2.4 impure mutable state)
- **Rule:** pass state in and return the new state; use a state-threading helper when plumbing gets noisy; use mutable state only at a clear boundary, labelled as such.
- **Reason (inference):** you can always see where state changed.
- **Before → After:** `counter += 1` buried in a helper → `(result, counter2) = step(counter)`.
- **Term:** argument-passing state, pure state, impure mutable state.
- **Not when:** a hot loop where copying hurts and the mutation is local and invisible outside.

### F9. Model long-lived stateful parts as actors with messages · `verified-from-source` (§8.1 "Actor model")
- **Rule:** when independent parts own their state and react over time, let them talk only by messages.
- **Reason (inference):** no shared state means no shared-state races.
- **Not when:** a plain function call chain does the job; actors add moving parts and failure modes.
- **Term:** actor model; request-response over a shared cell (§8.1.3 names an "MVar Request-Response pattern" in Haskell terms).

### F10. Abstract threads; use composable atomic memory for shared state · `verified-from-source` (§9.1.3, §9.2 "Software transactional memory")
- **Rule:** hide thread management behind a small interface; where shared state is unavoidable, use transactions that compose rather than hand-made locks.
- **Reason (inference):** locks do not compose; transactions are built to.
- **Not when:** the platform has no STM, or concurrency is simple (use the platform's queue or channel).
- **Term:** software transactional memory (STM); threads bookkeeping (§9.1.4).

### F11. Log structured data, not strings; avoid a global mutable logger · `verified-from-source` (§10.1.2 "Global static mutable logger", §10.1.3 "Structured logging interface")
- **Rule:** emit events with named fields through an interface you pass in; do not reach for a global logger.
- **Reason (inference):** fields can be searched; a global hides a dependency. Matches the observability idea of structured events with named fields.
- **Before → After:** `log("user 42 paid 10")` → `log(Event("paid", {user:42, amount:10}))`.
- **Term:** structured logging.
- **Not when:** a throwaway script.

### F12. Acquire and release resources in one place (Bracket / RAII) · `verified-from-source` (§10.3, §10.3.1 "RAII in OOP languages", §10.3.2 "The Bracket pattern")
- **Rule:** wrap acquire, use, release in one construct so release always runs.
- **Before → After:** `f=open(); work(f); close(f)` → `withFile(path, f -> work(f))`.
- **Term:** Bracket pattern; RAII.
- **Not when:** the language already guarantees it (a `with`, `using`, `defer`): use that.
- **Reason (inference):** leaks come from forgotten release on error paths.

### F13. Make persistence type-safe · `verified-from-source` (ch.11 "Type-safe key-value database subsystem", ch.12 "Primary keys and the HKD pattern"; publisher page: GADTs, higher-kinded data)
- **Rule:** give keys and values distinct types so that a wrong key or table is a compile error, not a runtime surprise.
- **Before → After:** `get("user:42")` → `get(UserKey(42))`.
- **Term:** type-safe key-value model; Higher-Kinded Data (HKD).
- **Not when:** the language cannot express it cheaply, or the schema changes faster than the types can follow. A thin typed wrapper is enough.
- **Reason (inference):** a type is the cheapest check there is.

### F14. Separate errors from exceptions; give each layer an error domain · `verified-from-source` (§13.1.1 "Errors vs. exceptions", §13.1.2 "Error domains")
- **Rule:** each layer defines its own error type; lower-level errors are translated when crossing a layer. Reserve exceptions for the unexpected.
- **Before → After:** `except DbError` in the handler → `Err(PaymentFailed(reason))` crossing the layer.
- **Term:** error domain.
- **Not when:** the host language idiom is exceptions throughout; follow it (see O13 and the decision rule).
- **Reason (inference):** callers can handle what the layer promises, nothing more.

### F15. Know the dependency-inversion options and their trade-offs · `verified-from-source` (§13.2: Service Handle, ReaderT, Free monad, GADT, Final tagless/mtl; §13.2.7 "Comparison of the approaches")
- **Rule:** when you need to invert a dependency, pick the lightest mechanism that works: a function or record of functions first; heavier encodings only with a stated need.
- **Reason (inference):** the book itself compares five. The ranking by weight is **my-inference**.
- **Term:** Dependency Inversion principle; the five named approaches.
- **Not when:** never pick by fashion; pick by what the next maintainer can read.

### F16. Test through the interfaces you hid behind · `verified-from-source` (§15.2.1 "Testable architecture", §15.2.2 "Mocking with free monads", §15.1.2 "Property-based testing")
- **Rule:** if a subsystem is behind an interface, a test (or any other consumer) can supply another implementation. Treat the test as one more consumer (§4.1.4 "Tests as a final consumer").
- **Term:** testable architecture; property-based testing.
- **Not when / scope:** this is an *inspiration* for design, not a testing mandate. Thomas does not operate in this field day to day. Name it only as a lens.

## Aniche (OO) vs Granin (FP): where they meet and where they split
All `my-inference`, built from the two verified tables of contents and publisher pages. Neither book's body was read.

### They agree
| Shared idea | Aniche heading | Granin heading |
|---|---|---|
| Hide infrastructure behind an interface the domain owns | §6.1, §4.1 | §4.2 (Service Handle), §13.2 |
| Keep third-party detail out of the domain | §4.2, §6.3 "Only depend on things you own" | §12.2.1–12.2.2 (SQL connectors, "consequences of … high coupling"), §13.1 |
| Control state change | §3.1, §3.3 (class owns its state) | §7.2 (explicit state handling) |
| Explicit preconditions and invariants | §3.2.1, §3.5 aggregates | §1.5.2 strong types, §5.2 ADTs |
| Translate low-level errors to domain errors | §6.4 | §13.1.2 error domains |
| Testability by design | §4.4 injection | §15.2.1 testable architecture |
| Resource and lifecycle care | §6.2 (use infrastructure fully) | §10.3 Bracket/RAII |
| Small, named units; low coupling, high cohesion | §2.1, §7 | §1.3.1 |

### They conflict, or at least pull apart
| Topic | Aniche leans | Granin leans | Practical read |
|---|---|---|---|
| Where behaviour lives | In objects that own state (tell, don't ask) | In functions over immutable data | Pick by the codebase. Do not mix inside one module. |
| Mechanism for inversion | Interface + injected collaborator | Handle record, ReaderT, free monad, GADT, tagless | The OO form is standard in OO teams; heavier FP forms need a reason. |
| How much abstraction | "Prefer simple abstractions", ask "do you need an interface?" (§5.3, §6.1.1) | Free-monad eDSLs as the main structuring tool (ch.5–6) | Aniche warns against over-abstraction; free monads are a large abstraction. Default to Aniche's restraint. |
| Errors | Domain exceptions at layer edges | Errors as values; exceptions for the unexpected | Follow the language idiom of the codebase. |
| Patterns | Uses named OO patterns (e.g. Chain of Responsibility) | "Many standard OO patterns are unsuitable or unnecessary" for FP (publisher) | Same problem, different vehicle: a rule chain is a fold over functions. |
| State and concurrency | Encapsulated mutable state | Pass state, STM, actors | Mutation inside an aggregate is fine in OO; shared mutable state across threads is where Granin's tools pay. |
| Nulls and optionality | Avoid or use carefully | Tagged unions | The union is the stronger form, use it where the language supports it. |

### Decision rule: which to apply when the team writes mostly OO code
1. **Follow the codebase's paradigm for structure.** Classes, interfaces and constructor injection are the shared language. Use Aniche's vocabulary in reviews and docs.
2. **Import FP ideas that cost no new machinery:** immutable values, tagged unions or option types where the language has them, pure functions for calculations, parse at the boundary, errors per layer, structured logging, scoped resource handling (`with`, `using`, `try-with-resources`), passing functions instead of one-method interfaces.
3. **Do not import** free monads, interpreter stacks, type-level database encodings, final tagless or ReaderT encodings unless **all three** hold: (a) a stated need (several real interpreters, simulation, formal guarantees), (b) the language and tooling support it cleanly, (c) at least two reviewers can explain it in plain words.
4. **If two good options conflict, choose by the cost to the next reader** (Miller/Cowan chunk limit; Newman's cognitive-debt idea), then by reversibility. Label the decision reversible or irreversible. Offer a 5-line ADR.
5. **Say the trade-off once** in one line (`Problem: <term>: implies <move>`), then follow Thomas's choice.
This is advice to an agent. It is **my-inference**; Thomas can overrule it per project.

## Appendix H (Haskell). Labelled illustrative sketch, not compiled
No Haskell compiler was available on the box, so these sketches were **not compiled or run**. They show the *shape* of two ideas named above, not the book's code.
```haskell
-- F6: an eDSL as an algebraic data type
data Command = Start Int | Stop Int | Read String

-- F5: a service handle is a record of functions
data MailService = MailService { send :: Message -> IO (Either MailError ()) }

-- F12: bracket guarantees release (from base: Control.Exception.bracket)
-- bracket acquire release use
```

## When an agent should NOT use this doc
- The code is plain OO or plain scripts and Thomas did not ask for FP ideas: skip this file.
- A quick chore: no design notes.
- Never claim chapter content beyond the headings listed here. If asked what Granin argues in a chapter, say you read only the table of contents and the publisher page.

## Evals
`evals/functional-design-principles.cases.json`: 5 should-trigger, 5 should-not-trigger. Soft checks.
