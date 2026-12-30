# Object design principles (from Aniche, *Simple Object-Oriented Design*)

**Load when:** reviewing or designing classes, services, modules or dependencies in an object-oriented codebase; naming an OO design problem; reconciling OO advice with functional preferences (immutable values, parse at the boundary).
**Status:** draft v0.1, untested against any agent. Language-neutral; pseudocode only.

## Source and labels (read this first)
- **Book:** Mauricio Aniche, *Simple Object-Oriented Design: Create clean, maintainable applications*, Manning, April 2024 (Manning page; O'Reilly lists May 2024), ISBN 9781633437999, 192 pages. Aniche is a software engineer and Assistant Professor at TU Delft. **Verified from:** the Manning page (themes, Q&A summary) and the O'Reilly table of contents (chapter and section titles). **Not read:** the book's body text.
- **`verified-from-source`** = the book teaches this topic: its section title or the publisher's description names it. I cite the section number. It does **not** mean I read his argument, so the rule wording, reason and pseudocode are **my wording**.
- **`my-inference`** = my elaboration, link to Thomas's context, or a reconciliation with FP. Treat as a proposal.
- Never quote the book from this file. Never attribute a pseudocode example to Aniche. His own examples (PeopleGrow!, MessageSender, Offering) are in the book; I did not read them.

## The principles
Format: **Rule** · **Reason** · **Before → After** (neutral pseudocode) · **Term** · **Not when** · **FP bridge**.

### O1. Keep units small, but only where it helps · `verified-from-source` (§2.1, incl. §2.1.3 "When not to divide code into small units")
- **Rule:** split a long function into named steps, or move a cohesive chunk to its own class. Skip the split when it only scatters one idea across many places.
- **Reason (inference):** a reader holds few things at once (Miller about 7, Cowan about 4; see glossary).
- **Before → After:**
  ```
  fn import(rows): parse… validate… dedupe… save…   # 80 lines
  fn import(rows): rows=parse(rows); ok=validate(rows); save(dedupe(ok))
  ```
- **Term:** "complex methods into private methods / another class" (§2.1.1, §2.1.2).
- **Not when:** the pieces would need six parameters to talk to each other; the split hides the order of steps.
- **FP bridge:** same move: small pure functions composed in a pipeline.

### O2. Names and recorded decisions are design · `verified-from-source` (§2.2)
- **Rule:** keep looking for the right name; write down *why* in a comment or ADR when the code cannot say it.
- **Reason (inference):** code shows what and how; only people record why.
- **Before → After:** `x = f(a, 3)` → `retryDelay = backoff(attempt, maxAttempts=3)  # 3: upstream rate-limits at 4`
- **Term:** "document decisions", "keep looking for good names".
- **Not when:** a comment repeats the line below it (noise).
- **FP bridge:** identical; types and names carry intent.

### O3. Move new complexity out of existing classes · `verified-from-source` (§2.3; publisher page names Chain of Responsibility for breaking up business logic)
- **Rule:** when a rule is new and complex, give it its own class instead of adding another `if` to a busy one. Break a large business flow into small steps.
- **Reason (inference):** a class that grows by accretion becomes the thing nobody dares touch.
- **Before → After:**
  ```
  class Waitlist: add(p): if full… elif vip… elif dup… (+ new rule here)
  class AdmissionRule { check(p) -> Decision }  ; Waitlist runs a list of rules in order
  ```
- **Term:** Chain of Responsibility (publisher page), "break down large business flows" (§2.3.2).
- **Not when:** there is one rule and no sign of a second.
- **FP bridge:** a list of rule functions folded over the input; first non-"continue" result wins.

### O4. A class is responsible for its own consistency · `verified-from-source` (§3.1)
- **Rule:** a value can only be built or changed through operations that keep it valid. Encapsulate whole actions ("enroll"), not raw field edits.
- **Reason (inference):** if any caller can break the invariant, every caller must know it.
- **Before → After:** `emp.status="active"; emp.start=null` → `emp.activate(startDate)  # rejects null`
- **Term:** consistent objects; encapsulate entire actions and complex consistency checks (§3.1.2).
- **Not when:** pure data transfer objects at a boundary (they only carry data; validate on the way in).
- **FP bridge:** make illegal states unrepresentable (King); a smart constructor or tagged union does the same job without mutation.

### O5. Make preconditions explicit; avoid null · `verified-from-source` (§3.2, §3.2.3)
- **Rule:** check inputs at the start of the operation and fail loudly; use a validation component when the checks are many. Avoid null, or use it deliberately.
- **Reason (inference):** a failure at the entry points to the cause; a failure three calls later hides it.
- **Before → After:** `if x is null: return` (silent) → `require(x != null, "x is required")`
- **Term:** explicit preconditions, validation components.
- **Not when:** a documented, visible default is the product rule (see Postel rule: no *silent* defaults).
- **FP bridge:** parse, don't validate: turn the input into a precise type once, then no precondition is left to check.

### O6. Tell, don't ask · `verified-from-source` (§3.3.1)
- **Rule:** call `offering.enroll(p)` instead of reading its state, deciding outside, and writing it back.
- **Reason (inference):** decisions made outside the object duplicate and drift.
- **Before → After:** `if o.spots > 0: o.spots -= 1` → `o.enroll(p)`
- **Term:** tell, don't ask; encapsulate state checks.
- **Not when:** a query is the point (reports, view models) and nothing is decided from it.
- **FP bridge:** conflict is mild: FP returns a new value (`enrolled = enroll(o, p)`). Same intent, no mutation.

### O7. Expose only getters and setters that matter · `verified-from-source` (§3.4)
- **Rule:** no setter for an attribute unless it truly describes the object; getters should not leak internals.
- **Reason (inference):** every setter is a way to break O4.
- **Before → After:** `setStatus(s)` → `cancel()`, `reopen()`.
- **Term:** getters that don't change state; setters only for attributes that describe the object.
- **Not when:** framework-mandated beans (isolate them at the edge).
- **FP bridge:** immutable values have no setters, so this is free.

### O8. Aggregates guard clusters of objects · `verified-from-source` (§3.5, publisher page)
- **Rule:** reach the parts of a cluster only through its root; the root enforces the invariants across the parts.
- **Reason (inference):** invariants that span objects need one gatekeeper (from DDD).
- **Before → After:** `line.setQty(0)` on any order line → `order.changeLine(id, qty)  # root checks the order total`
- **Term:** aggregate, aggregate root (DDD; Evans).
- **Not when:** the cluster has no cross-object invariant; do not make every entity a root.
- **FP bridge:** one function that takes the whole aggregate value and returns a valid new one.

### O9. Separate high-level from low-level code; let interfaces emerge · `verified-from-source` (§4.1, incl. §4.1.2 "Interface discovery", §4.1.3 "When not to separate")
- **Rule:** business rules depend on a small interface they own; the low-level detail (HTTP, DB, SDK) implements it. Discover the interface from what the caller needs.
- **Reason (inference):** stable code should not depend on volatile code.
- **Before → After:** `ReportJob uses HttpChatClient` → `ReportJob uses Notifier; HttpNotifier implements Notifier`
- **Term:** stable code, interface discovery, high-level vs low-level.
- **Not when:** there is one implementation, no test need and no churn expected (Aniche has a section on exactly this).
- **FP bridge:** pass a function (or a record of functions) instead of an interface.

### O10. Depend on what you own and need · `verified-from-source` (§4.2, §6.3)
- **Rule:** accept and return your own types, not a library's; give clients only what they need.
- **Reason (inference):** a third-party type in your signature makes the library part of your domain.
- **Before → After:** `fn notify(msg: SdkMessage)` → `fn notify(msg: Notice)`; the adapter converts.
- **Term:** only require or return classes you own; don't give clients more than they need; indirect leakage (§6.3.2).
- **Not when:** the type is the standard library or a deliberate shared kernel with a named owner.
- **FP bridge:** same as an anti-corruption layer; translate at the boundary.

### O11. Limit and inject dependencies · `verified-from-source` (§4.3, §4.4)
- **Rule:** a class with many collaborators is doing too much; split it. Inject collaborators; avoid static methods for operations that change state.
- **Reason (inference):** hidden dependencies cannot be replaced, tested or reasoned about.
- **Before → After:** `Sender() { db=Db.global(); … }` → `Sender(db, clock, notifier)`
- **Term:** dependency injection; "always inject collaborators: everything else is optional" (§4.4.2).
- **Not when:** a DI container is more machinery than the program needs; constructor wiring in one place is enough.
- **FP bridge:** pass dependencies as arguments or close over them. Same goal.

### O12. Design abstractions on purpose, and keep them simple · `verified-from-source` (§5.1 to §5.3)
- **Rule:** add an abstraction or extension point when you can name the variation it serves. Separate concrete data from the generalised business rule. Prefer the simple form; "enough is enough".
- **Reason (inference):** an unused abstraction is cost with no benefit.
- **Before → After:** three copies of `if badge==…` → rules as data + one evaluator, only after the third badge appeared.
- **Term:** extension point, generalise business rules, prefer simple abstractions.
- **Not when:** you are guessing at future needs. (Aniche also says not to fear modelling abstractions from day one, §5.3.4: weigh both.)
- **FP bridge:** higher-order functions and data-driven rules; avoid a framework of one.

### O13. Keep infrastructure outside the domain, and translate its errors · `verified-from-source` (§6.1 to §6.4)
- **Rule:** domain code does not know SQL, HTTP or SDK errors. Catch low-level failures at the adapter and raise or return domain errors. Use the infrastructure fully; do not hide it so well that you lose its strengths. Hide details from the code, not from developers.
- **Reason (inference):** a domain that imports the driver cannot change or test without it.
- **Before → After:** `catch SdkTimeout in OrderService` → adapter maps to `NotifyFailed(reason)`.
- **Term:** encapsulate low-level infrastructure errors into high-level domain errors (§6.4); "do you need an interface?" (§6.1.1); "changing the infrastructure someday: myth or reality?" (§6.1.3).
- **Not when:** a thin CRUD app where the framework is the architecture (§6.3.1 "don't fight your frameworks").
- **FP bridge:** errors as values per error domain (Granin F14).

### O14. Build deep modules with clear interfaces and no intimacy · `verified-from-source` (§7.1 to §7.3; publisher Q&A defines deep module as a simple interface over complex features)
- **Rule:** a module offers a small interface, has an owner, and does not reach into another module's internals. Consider events to decouple modules. Document accidental coupling you cannot remove.
- **Reason (inference):** change should stay inside one module.
- **Before → After:** `billing imports orders.internal.Row` → `billing calls orders.api.Invoice` (or reacts to an `OrderPaid` event).
- **Term:** deep module, modular boundaries, "no intimacy between modules", "monoliths or microservices?" (§7.3.4).
- **Not when:** splitting before you know the boundaries; start with one module and refine (§7.1.2).
- **FP bridge:** module export lists and abstract types; same idea.

### O15. Be pragmatic: refactor in small steps, accept imperfect · `verified-from-source` (§8; §1.3 "personal hygiene", "good-enough designs")
- **Rule:** go only as far as you must; refactor aggressively but in small steps; accept the code will never be perfect; consider a redesign when small steps stop paying.
- **Reason (inference):** cost control; a design pass should be deliverable.
- **Before → After:** "rewrite the service" → "extract one rule today, one next week, keep each step releasable".
- **Term:** complexity as personal hygiene (§1.3.1), good-enough design, redesigns (§8.4).
- **Not when:** a hard defect or security issue needs a fix now, not a tidy.
- **FP bridge:** same; use named migration moves (expand/contract, strangler, branch by abstraction) when callers cannot wait.

## Reconciling with Thomas's functional preferences (all `my-inference`)
| Topic | Aniche (as the headings show) | Thomas's FP lean | What an agent does in OO code |
|---|---|---|---|
| Value objects | consistent objects, own types (§3, §4.2) | immutable values | **Agree.** Prefer immutable value objects; they satisfy O4, O7, O10 together. |
| Immutability | setters only where they describe the object (§3.4) | frozen by default | **Mostly agree.** Entities may mutate through named actions; values do not. |
| Command/query separation | tell, don't ask (§3.3); getters that don't change state (§3.4.1) | pure queries, explicit effects | **Agree** on getters; **tension** where tell-don't-ask hides a query inside a command. Name which one a method is. |
| Constructors | class responsible for consistency (§3.1) | parse into precise types | **Agree.** Construct only valid objects: a constructor or factory that validates is parse-at-the-boundary. |
| Dependency injection | inject collaborators (§4.4) | pass dependencies as arguments | **Agree on the goal.** Use the team's mechanism; do not add a framework to follow either book. |
| Boundary translation | own your types, domain errors (§4.2, §6.3, §6.4) | parse at the edge, errors as values | **Agree.** The adapter is the one place that knows both worlds. |
| Null | use carefully or avoid (§3.2.3) | tagged union / option | **Agree.** Use the language's option type if it has one; otherwise a null-object or explicit check at the boundary. |
| Exceptions | translate to domain errors (§6.4) | Result-style returns | **Language decides.** Follow the codebase; never both in one layer. |

## When an agent should NOT use this doc
- The codebase is not object-oriented (scripts, data pipelines, a functional core). Do not force OO class/service advice onto it.
- Thomas asked for a quick chore (rename, format). Do not add design notes.
- Never cite a section number that is not in this file. If asked for detail from the book body, say you did not read it.

## Evals
`evals/object-design-principles.cases.json`: 5 should-trigger, 5 should-not-trigger. Soft checks, not hard gates.
