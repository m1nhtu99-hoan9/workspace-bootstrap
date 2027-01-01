# Glossary (load on demand)

Cited from workspace-root `AGENTS.md`. **Load when:** you are about to name a problem, cite a book term, or Thomas uses a term you do not recognise. Cite only terms in this file. If a term is missing, ask what he means; do not guess where it comes from.

Each term has a status:
- **V (verified):** the term (or its heading or name) appears in a source that was fetched and checked (publisher table of contents, publisher page, author page or blog, standards text). A chapter or section is given only where the check confirmed it. "Verified" means the term exists in that source; it does **not** mean the book body was read unless the entry says so.
- **G (needs checking):** general knowledge, a heading-only reading, or a second-hand summary. Do not cite a chapter for it; say "needs checking" if you use it.
- A **Check 2026-10-18** line on an entry is the result of the earlier checking pass (`glossary-verification.md`, now merged here). Original flags are kept; Thomas applies flag changes.

## Rule of seven (resolved)
Thomas confirmed that "rule of seven" is **Miller's 7 ± 2** (reported by the parent; I did not re-ask him). See "Cognitive limits: Miller (1956), Cowan (2001)" below and the Seemann entry 'Seven as the cognitive limit'. The earlier candidate list (Hohpe ch.7, the 37 Things page, the InfoQ talk) is dropped. If he names a different "rule seven" later, ask which.


## Ford, Richards, Sadalage, Dehghani: Software Architecture: The Hard Parts (O'Reilly 2021)

- **Architecture quantum** [V verified]: The smallest part of the system that can be deployed on its own and still does useful work.  
  Source: ch. 2 'Architecture (Quantum | Quanta)': independently deployable, high functional cohesion, high static coupling. Use it when: Deciding whether a split really makes two deployable things or one thing in two repos. Typical misuse: Calling every microservice a quantum; services that must deploy together are one quantum.
- **Static vs dynamic (quantum) coupling** [V verified]: Static = what a part needs to build and start (libraries, DB, contracts). Dynamic = how parts talk at run time (sync/async, consistency, coordination).  
  Source: ch. 2 'High Static Coupling', 'Dynamic Quantum Coupling'. Use it when: Naming why a change ripples: build-time wiring or run-time calls. Typical misuse: Treating 'they use HTTP' as the whole coupling story.
- **Granularity disintegrators / integrators** [V verified]: Forces that push to split a service (scope, volatility, scalability, fault tolerance, security) vs forces that push to keep it together (transactions, workflow, shared code, data relationships).  
  Source: ch. 7 'Service Granularity'. Use it when: Arguing service size with named forces instead of taste. Typical misuse: Listing only the disintegrators.
- **Data ownership (single / common / joint)** [V verified]: Who is allowed to write a table: one service, many services, or a few that share it; with techniques such as table split, data domain, delegate, consolidation.  
  Source: ch. 9 'Assigning Data Ownership'. Use it when: Any 'who writes this table?' question in a split. Typical misuse: Assuming read access means ownership.
- **Transactional saga patterns** [V verified]: Eight named ways to run a multi-service business transaction, by communication (sync/async), consistency (atomic/eventual) and coordination (orchestrated/choreographed).  
  Source: ch. 12: Epic, Phone Tag, Fairy Tale, Time Travel, Fantasy Fiction, Horror Story, Parallel, Anthology. Use it when: Naming the exact shape of a distributed workflow and its failure modes. Typical misuse: Saying 'use a saga' without saying which of the eight shapes.
- **Orchestration vs choreography** [V verified]: One coordinator tells services what to do, vs services react to each other's events.  
  Source: ch. 11 'Managing Distributed Workflows'. Use it when: Choosing who owns workflow state and error handling. Typical misuse: Thinking choreography removes coupling; it moves it into events.
- **Stamp coupling** [V verified]: Passing a big data structure when the receiver needs only a few fields.  
  Source: ch. 13 'Contracts'. Use it when: Reviewing a contract that ships the whole object 'just in case'. Typical misuse: Confusing it with strict contracts in general.
- **Trade-off analysis (MECE lists, out-of-context trap)** [V verified]: Find entangled dimensions, analyse coupling points, assess trade-offs; keep option lists mutually exclusive and complete; compare in the real context, not generic pros/cons.  
  Source: ch. 15 'Build Your Own Trade-Off Analysis'. Use it when: Any 'X or Y?' design discussion. Typical misuse: Copying a generic pros/cons table from a blog.
- **'Prefer bottom line over overwhelming evidence'** [V verified]: Give the decision-maker the conclusion and the key forces, not every data point.  
  Source: ch. 15 section title. Use it when: Writing the summary of a design option for a stakeholder. Typical misuse: Hiding the evidence entirely.
- **Architecture fitness function** [V verified]: An automated check that an architectural property still holds (e.g. no cycles, latency budget).  
  Source: ch. 1 'Architecture Fitness Functions'. Use it when: Turning a design rule into a test that runs in CI. Typical misuse: Calling any unit test a fitness function.
- **'It depends' discipline** [G needs checking]: Every 'it depends' must name what it depends on and how each value changes the answer.  
  Source: Theme of the book ('no best practices'); exact phrasing not checked. Use it when: Before answering any design question. Typical misuse: Saying 'it depends' and stopping.
  Check 2026-10-18: Verify. Richards & Ford, Fundamentals of Software Architecture, First Law.
- **Tactical forking** [V verified]: Split a monolith by copying it and deleting what each part does not need.  
  Source: ch. 4 'Tactical Forking'. Use it when: Decomposition when the code is too tangled for component extraction. Typical misuse: Using it where clean components already exist.

## Hohpe: The Software Architect Elevator (O'Reilly 2020)

- **Architect Elevator (penthouse ↔ engine room)** [V verified]: Architects move between the board room and the engine room and translate in both directions.  
  Source: ch. 1; Hohpe: value is 'how many floors they span' (book preview). Use it when: Checking that a message fits the floor you are talking to. Typical misuse: Measuring value by how high you ride, not how many floors you connect.
- **Architects connect levels** [V verified]: Making other people smarter by linking decisions across organisational levels ('IQ booster').  
  Source: InfoQ talk 'Thinking Like an Architect', section 'Architects Connect Levels'. Use it when: Framing your role in a discussion: inform the decision, don't own it. Typical misuse: Using it to justify making every decision yourself.
- **Architects live in the first derivative** [V verified]: Architecture is about the rate of change: design for how fast things change, not only how they are.  
  Source: ch. 3. Use it when: Judging a design by how easy the next change is. Typical misuse: Treating it as 'move fast'.
- **An architect stands on three legs** [V verified]: An architect needs all three; any two are not enough.  
  Source: ch. 5: skill, impact, leadership. Use it when: Self-check on growth and on how you present work. Typical misuse: Treating it as a job ladder.
- **Model thinking / decision discipline** [V verified]: Use simple models to make decisions less biased; deferring a decision can be the best decision.  
  Source: ch. 6 'Making Decisions' (law of small numbers, bias, priming, micromort, model thinking). Use it when: Decisions under uncertainty. Typical misuse: Presenting a model as a prediction.
- **Question everything / five whys** [V verified]: Ask why repeatedly to surface hidden decisions and assumptions.  
  Source: ch. 7 'Question Everything' (Five Whys; whys reveal decisions and assumptions). Use it when: When a requirement or constraint arrives without its reason. Typical misuse: Interrogating people instead of the assumption.
- **Is this architecture? (non-trivial decisions)** [V verified]: Architecture is visible where non-trivial decisions are recorded.  
  Source: ch. 8; 37 Things page: 'check whether a diagram or a document contains non-trivial decisions'. Use it when: Reviewing a diagram or doc: where are the decisions? Typical misuse: Calling any box diagram architecture.
- **Architecture is selling options** [V verified]: Good architecture buys the right to decide later; options cost something and are worth more under uncertainty.  
  Source: ch. 9 (strike prices, real options, uncertainty increases an option's value; 'Reversing Irreversible Decision Making'). Use it when: Justifying an abstraction, a seam or a flag by the decision it lets you defer. Typical misuse: Buying every option: see Gregor's Law.
- **Gregor's Law** [V verified]: Too many options kept open turns into complexity.  
  Source: architectelevator.com/gregors-law: 'Excessive complexity is nature's punishment for organizations that are unable to make decisions.'. Use it when: Pushing back on 'make it configurable'. Typical misuse: Using it to avoid flexibility you do need.
- **Every system is perfect…** [V verified]: A system produces exactly the results its structure produces; change the structure, not the people.  
  Source: ch. 10 (feedback loops, systems resist change). Use it when: Diagnosing recurring org or process problems. Typical misuse: Blaming individuals for a system outcome.
- **Code fear not! (configuration is programming)** [V verified]: Heavy configuration is code without tooling.  
  Source: ch. 11; 37 Things: 'Configuration is programming in a poorly designed language without tool support and testing.'. Use it when: Pushing back on config-driven 'no-code' designs. Typical misuse: Rejecting all configuration.
- **If you never kill anything, you will live among zombies** [V verified]: Retire old systems, or they keep costing you.  
  Source: ch. 12. Use it when: Proposing decommissioning alongside new work. Typical misuse: Retiring without a migration path.
- **Never send a human to do a machine's job** [V verified]: Automate repeatable work; otherwise make it self-service.  
  Source: ch. 13; 37 Things: 'Automate Everything. What you can't automate, make a self-service.'. Use it when: Repeated manual steps in delivery or onboarding. Typical misuse: Automating a process nobody understands.
- **Your coffee shop doesn't use two-phase commit** [V verified]: Real-world businesses use compensation and retries, not distributed locks.  
  Source: ch. 17 (correlation, write-off, retry, compensating action); essay on enterpriseintegrationpatterns.com. Use it when: Explaining eventual consistency to non-engineers. Typical misuse: Using it to wave away real consistency needs (e.g. ledgers).
- **Build a ramp, not a cliff** [V verified]: Introduce ideas in small steps the audience can follow.  
  Source: ch. 18 'Explaining Stuff', section title. Use it when: Explaining a technical topic upward. Typical misuse: Over-simplifying until the point is lost.
- **Show the kids the pirate ship** [V verified]: Show the assembled purpose first, then the parts.  
  Source: ch. 19. Use it when: Opening a design review or demo. Typical misuse: All ship, no bricks: no detail at all.
- **Emphasis over completeness / five-second test** [V verified]: A diagram should make its main point within seconds, not show everything.  
  Source: ch. 21 ('The Five-Second Test', 'Maximize the Signal-to-Noise Ratio'). Use it when: Every diagram you draw. Typical misuse: Leaving out what the reader needs to decide.
- **Diagram-driven design** [V verified]: Drawing is a design tool; a hard-to-draw design is often a weak design.  
  Source: ch. 22 (visual vocabulary, limit levels of abstraction, indicate uncertainty). Use it when: When a design feels muddy: draw it. Typical misuse: Polishing the picture instead of the design.
- **Drawing the line** [V verified]: The lines (relationships) carry the architecture.  
  Source: ch. 23; 37 Things: 'Be cautious if someone shows you an architecture picture without lines.'. Use it when: Reviewing boxes-only diagrams. Typical misuse: Adding lines with no stated meaning.
- **Black markets are not efficient** [V verified]: If work only gets done by knowing the right person, the official process is broken.  
  Source: ch. 29. Use it when: Spotting informal routes in a client org. Typical misuse: Treating all informal help as bad.
- **Who likes standing in line? (queues)** [V verified]: High utilisation creates long queues; look between the activities.  
  Source: ch. 39; 37 Things: 'Driving up utilization… will drive wait times to infinite.'. Use it when: Discussing team throughput or capacity. Typical misuse: Using it to argue for idle teams.
- **Economies of speed** [V verified]: Speed, not scale, is the advantage now; the cost of delay matters.  
  Source: ch. 35 (cost of delay). Use it when: Arguing for smaller batches. Typical misuse: Ignoring real scale effects.
- **Folding a complex space into one dimension** [V verified]: Order a many-dimensional topic along one axis (e.g. scope) to make it approachable, knowing it loses information.  
  Source: Blog 'The Architect's Path (Part 1)', section title (not a book rule). Use it when: Making a learning path or roadmap. Typical misuse: Quoting it as 'architects fold space' rule: that wording is not verified.
- **Reversible vs irreversible decisions** [V verified]: Cheap-to-undo decisions go fast; expensive ones get care.  
  Source: ch. 9 'Reversing Irreversible Decision Making' (Amazon 'one-way/two-way door' wording not checked). Use it when: Labelling each decision in a discussion. Typical misuse: Treating everything as irreversible.

## Seemann: Code That Fits in Your Head (Addison-Wesley 2021)

- **Seven as the cognitive limit (7±2)** [V verified]: Short-term memory holds only a few chunks; code should not demand more.  
  Source: Seemann blog 'Referential transparency fits in your head': seven is 'a symbol' of the short-term memory limit. Use it when: Reviewing a method, a module or a diagram with too many moving parts. Typical misuse: Treating 7 as an exact law; Seemann says nothing relies on the exact number.
  Package note: Miller (1956) is the primary source; see 'Miller's magical number seven (7 ± 2)' and Cowan's about 4 below. Thomas confirmed this is his 'rule of seven' (reported by the parent).
- **Cyclomatic complexity threshold (7)** [V verified]: Count paths through a function; agree a threshold and enforce it.  
  Source: ch. 7.1.2; blog 'Curb code rot with thresholds': 'If it exceeds 7, you reject the change.'. Use it when: Reviewing or writing a function. Typical misuse: Arguing the exact number; the point is an automatic rule.
- **80/24 rule** [V verified]: Keep a method within a small terminal window (about 80 columns by 24 lines).  
  Source: ch. 7.1.3; Appendix A. Use it when: Quick size check while coding. Typical misuse: Hitting the limit by squashing lines.
- **50/72 rule** [V verified]: Commit message: short summary line, wrapped body.  
  Source: Appendix A (List of Practices). Use it when: Writing commit messages (when Thomas asks for a commit). Typical misuse: —
- **Hex flower** [V verified]: A seven-cell picture used to check whether a method's chunks still fit in your head.  
  Source: ch. 7.2.1. Use it when: Explaining why a function is too complex. Typical misuse: —
- **Fractal architecture** [V verified]: At every zoom level the code shows only a few chunks, each expandable into a few more.  
  Source: ch. 7.2.6; blog 'Fractal hex flowers'. Use it when: Structuring modules and namespaces. Typical misuse: Nesting for its own sake.
- **Count the variables** [V verified]: Count variables in scope as a quick complexity check.  
  Source: ch. 7.2.7; Appendix A. Use it when: Reviewing a long method. Typical misuse: —
- **Vertical slice / walking skeleton / outside-in** [V verified]: Start with a thin working end-to-end path, then grow it from the outside in.  
  Source: ch. 4 (4.2 Walking Skeleton, 4.3 Outside-in). Use it when: Starting a feature or a new service. Typical misuse: Building layers horizontally first.
- **Arrange-Act-Assert** [V verified]: Tests in three visible parts: set up, do, check.  
  Source: Appendix A (List of Practices). Use it when: Writing or reviewing a test. Typical misuse: Several Acts in one test.
  Package note: testing style, inspiration only. See testing-inspirations.md.
- **Red-green-refactor** [V verified]: Write a failing test, make it pass, then clean up.  
  Source: Appendix A (List of Practices). Use it when: Every code change Thomas makes test-first. Typical misuse: Skipping refactor, or refactoring while red.
  Package note: TESTING IS INSPIRATION ONLY for Thomas (not mandatory). See testing-inspirations.md.
- **Devil's advocate** [V verified]: Write the simplest wrong implementation that passes, to find missing tests.  
  Source: ch. 6.2.4; Appendix A. Use it when: Checking whether tests are enough. Typical misuse: —
- **Transformation Priority Premise** [V verified]: Prefer the simplest code transformations first when making a test pass.  
  Source: Listed in Appendix A, item A.26 (that the concept comes from Robert C. Martin is general knowledge, not re-checked). Use it when: TDD steps that feel too big. Typical misuse: Treating the priority list as strict.
- **Parse, don't validate** [V verified]: Turn raw input into a type that cannot hold invalid data, once, at the edge.  
  Source: ch. 7.2.5; Appendix A. Use it when: Input handling and domain types. Typical misuse: Validating the same thing in many places.
  Package note: primary source Alexis King (2019); see Postel entries below and declarative-design-principles.md.
- **Functional core, imperative shell** [V verified]: Pure logic in the middle; side effects at the edges.  
  Source: Appendix A (List of Practices). Use it when: Designing testable business logic. Typical misuse: —
- **Command Query Separation** [V verified]: A method either changes state or returns data, not both.  
  Source: ch. 8 'API Design'; Appendix A. Use it when: API and method design. Typical misuse: —
- **X out names** [V verified]: Hide a method's name: can you still tell what it does from its type? If not, improve the API.  
  Source: ch. 8 'API Design'; Appendix A. Use it when: API review. Typical misuse: —
- **Hierarchy of communication** [V verified]: Prefer types, then names, then comments, then commit messages to communicate intent.  
  Source: ch. 8 'API Design'; Appendix A. Use it when: Deciding where to explain something. Typical misuse: Using comments first.
- **Strangler** [V verified]: Replace legacy code bit by bit behind a stable interface.  
  Source: ch. 10 'Augmenting Code'; Appendix A. Use it when: Legacy migration. Typical misuse: Big-bang rewrite labelled 'strangler'.
  Package note: Fowler's 'Strangler Fig' page (22 Aug 2024) was fetched and is in the migration section below.
- **Checklists** [V verified]: A short list to avoid forgetting known steps; it frees you, not limits you.  
  Source: ch. 2 (checklist for a new code base). Use it when: Recurring setup and review steps. Typical misuse: Long checklists nobody runs.
- **Separate refactoring of test and production code** [V verified]: Never change tests and production code in the same step.  
  Source: Appendix A (List of Practices). Use it when: Refactoring with tests. Typical misuse: —
  Package note: a heuristic from the Seemann section; do not turn it into a rule that tests must exist.
- **Reproduce defects as tests / bisection** [V verified]: Turn a bug into a failing test; use bisection to find where it started.  
  Source: ch. 12 'Troubleshooting'; Appendix A. Use it when: Troubleshooting. Typical misuse: —
- **'Will I be okay maintaining this?'** [G needs checking]: The basic code-review question.  
  Source: Seemann blog; not re-checked this session. Use it when: Reviewing a pull request. Typical misuse: —
  Check 2026-10-18: Verify. Seemann ch.9 'Teamwork' (two independent book notes); reasoning in blog.ploeh.dk 'Readability verification'. Meaning: accepting a PR means you share responsibility for maintaining it. Flag left as G until Thomas applies it.
- **Zeigarnik effect** [G needs checking]: Psychology: unfinished tasks are remembered better.  
  Source: NOT found in the book TOC or in Seemann's blog via search. Use it when: Do not attribute it to Seemann until Thomas confirms the source. Typical misuse: Citing it as a Code That Fits in Your Head concept.
  Check 2026-10-18: Fix. Not a Seemann concept (no match in book or blog). Treat as general psychology, not a Seemann citation, or drop it.

## Workspace terms and agent research (added 2026-10-23)

- **Team delivery harness** [G needs checking]: an agent-governance CLI with hooks and gates for team repos.
  Source: workspace usage and Thomas's corrections (2, 19 and 21 Oct 2026); no public page checked. Use it when: You mean the team CLI or its hooks. Typical misuse: Writing bare "harness" for the agent tool (Cursor, omp, Claude Code) or a repo's local dev stack; "harness" had four meanings across these files.
- **Agent tool** [G needs checking]: The program that runs a model against a workspace: Cursor, omp or Claude Code.
  Source: workspace convention, 2026-10-23. Use it when: Comparing sessions across Cursor, omp and Claude. Typical misuse: Calling it "harness" (see team delivery harness).
- **Formal verification spec (Thomas's sense)** [G needs checking]: A frozen specification whose invariants each have an id, a predicate, a runnable check, an expected value and a status; the agent audits spec against source, then code against the frozen spec, and stops after two consecutive passes with zero findings.  
  Source: Thomas's ask (22 Oct 2026) and the protocol in "Specification-first convergence with an AI coding agent" (huggingface.co/papers/2608.12440, one author-reported case). Use it when: Thomas asks for an ontology or a formal spec. Typical misuse: Prose invariants with no runnable check.
- **Epistemic error (coding agents)** [V verified]: A failure where the information needed to avoid the error was already available but the agent ignored, forgot or misread it; 57% of root causes in 1,184 failed CLI-agent runs, decisive at a median step 7.  
  Source: "Failure as a Process: An Anatomy of CLI Coding Agent Trajectories" (arXiv 2607.09510), read in full 2026-10-22. Use it when: An agent acted on a wrong belief, not a wrong command. Typical misuse: Calling every failure a capability gap.
- **Progressive disclosure (one level)** [V verified]: Expose a short description first and load the detail on demand; one routing level helps once the corpus is large, a second level "never helps and sometimes breaks accuracy".  
  Source: "Is Progressive Disclosure All You Need for Long-Context Agents?" (arXiv 2607.17598), read in full 2026-10-22. Use it when: Designing instruction or skill routing. Typical misuse: Index files that point to index files.

## Chris Ford: Agentic Engineering at Scale (O'Reilly Early Release, due 2027) and Böckeler: harness engineering (added 2026-11-27)

Not the same Ford as *Software Architecture: The Hard Parts* (Neal Ford). "Harness" here means the controls around a coding agent, not the team delivery harness above.

- **Harness (agent harness)** [V verified]: Everything around a coding agent that steers it before it acts or corrects it after it acts.  
  Source: Birgitta Böckeler, "Harness engineering for coding agent users" (martinfowler.com/articles/harness-engineering.html), fetched 2026-11-27: "Guides (feedforward controls)" and "Sensors (feedback controls)". Use it when: You mean the controls around an agent. Typical misuse: Bare "harness" for the agent tool or a team CLI.
- **Computational vs inferential** [V verified]: Computational controls are deterministic and fast (tests, linters, type checkers); inferential ones are semantic and slower (AI code review, "LLM as judge").  
  Source: Böckeler, same article, section "Computational vs Inferential", fetched 2026-11-27. Use it when: Deciding whether a control can block a merge. Typical misuse: Treating an LLM judge as deterministic.
- **Guide** [G needs checking]: Feedforward and descriptive: context that shapes generation, such as domain documentation.  
  Source: Chris Ford, *Agentic Engineering at Scale*, Figure 2-1, seen only in Thomas's screenshot (2026-11-27); the publisher page returned 403. Use it when: The control informs before the agent acts. Typical misuse: Expecting a guide to stop anything.
- **Guard** [G needs checking]: Feedforward and normative: a constraint set before generation, such as an ADR, a formal model or a schema.  
  Source: Ford, Figure 2-1, as above. Use it when: The control rules something out before code exists. Typical misuse: Calling a blocking test a guard; in Ford's sense that is a check.
- **Sensor** [G needs checking]: Feedback and descriptive: a reading taken after generation, such as observability or a profile.  
  Source: Ford, Figure 2-1, as above. Böckeler uses "sensor" for every feedback control, so name whose sense you mean. Use it when: The control informs after the agent acts. Typical misuse: Letting a sensor block a build.
- **Check** [G needs checking]: Feedback and normative: a judgement after generation, such as a unit test, a linter, an assertion or a performance SLA.  
  Source: Ford, Figure 2-1, as above. Use it when: The control passes or fails the result. Typical misuse: A check that rules nothing out.
- **Specification (Ford's sense)** [G needs checking]: The normative harnesses, guards plus checks; "a specification is a harness with a judgment". Its value is what it rules out: "If it's not clear what a specification disallows, it's not a good specification."  
  Source: Ford, chapter 2 "Harness Engineering", as above. Use it when: Testing whether a rule, ADR or test earns its place. Typical misuse: Prose rules with no stated disallowed outcome.

## Other

- **Seam** [G needs checking]: A place where you can change behaviour without editing code at that place.  
  Source: Feathers, Working Effectively with Legacy Code; chapter not re-checked. Use it when: Getting legacy code under test. Typical misuse: —
  Check 2026-10-18: Verify. Feathers, WELC ch.4 'The Seam Model'. Add 'enabling point' (where you choose which behaviour runs).
- **Characterization test** [G needs checking]: A test that records what the code does now, not what it should do.  
  Source: Feathers WELC (ch. 13 topic; TOC shows only chapter titles). Use it when: Before changing legacy code. Typical misuse: Treating recorded behaviour as correct behaviour.
  Check 2026-10-18: Verify. Feathers, WELC ch.13; Seemann 'Empirical Characterization Testing' (blog.ploeh.dk, 2025-11-03). Inspiration only in this package: see testing-inspirations.md.
- **Two hats (refactoring vs adding function)** [G needs checking]: At any moment you either refactor or add behaviour, not both.  
  Source: Fowler, Refactoring 2nd ed.; chapter not re-checked. Use it when: Planning a change into separate commits. Typical misuse: —
  Check 2026-10-18: Verify. Kent Beck's idea, used by Fowler in 'Workflows of Refactoring'. Credit Beck with Fowler.
- **Bounded context / anticorruption layer** [G needs checking]: A boundary inside which one model and language apply; an ACL translates at the boundary.  
  Source: Khononov, Learning Domain-Driven Design; chapter not re-checked. Use it when: Integrating with a legacy or partner model. Typical misuse: One bounded context per microservice by rule.
  Check 2026-10-18: Verify. Evans, Domain-Driven Design (2003); Fowler 'BoundedContext'. Cite Evans or Fowler, not Khononov.
- **Code health** [G needs checking]: A tool score for maintainability.  
  Source: CodeScene product metric (not checked in the book TOC). Use it when: Only if the team uses CodeScene. Typical misuse: Quoting it as a book concept.
  Check 2026-10-18: Verify (tool only). CodeScene Code Health: a 1 to 10 score from 25+ factors. Use only if the team uses CodeScene. Not a book concept.
- **Jitter (backoff with jitter)** [G needs checking]: Randomise retry delays so clients don't retry in sync.  
  Source: AWS Builders' Library (Brooker); not re-checked this session. Use it when: Retry and pacing design. Typical misuse: Jitter that shortens the minimum interval.
  Check 2026-10-18: Verify. Brooker, 'Exponential Backoff And Jitter' (AWS Architecture Blog, 2015); Builders' Library 'Timeouts, retries and backoff with jitter'.
- **Shuffle sharding** [G needs checking]: Give each customer a near-unique set of workers to limit blast radius.  
  Source: AWS Builders' Library; not re-checked this session. Use it when: Multi-tenant isolation. Typical misuse: —
  Check 2026-10-18: Verify. AWS Builders' Library 'Workload isolation using shuffle-sharding'. Example: 8 workers in shards of 2 gives 28 combinations, blast radius 1/28 instead of 1/4.
- **ADR (Architecture Decision Record)** [V verified]: Short record: context, decision, consequences.  
  Source: Hard Parts ch. 1; Nygard 2011 post (cognitect.com, 200); adr.github.io. Use it when: Any decision worth remembering. Typical misuse: Long ADRs nobody reads.
- **C4 model (context, containers, components, code)** [V verified]: Four zoom levels of architecture diagrams, notation-independent.  
  Source: c4model.com (Simon Brown). Use it when: Picking a diagram level. SUGGESTION only: not confirmed as Thomas's practice. Typical misuse: Using all four levels for every diagram.

## Tornhill: Software Design X-Rays (Pragmatic 2018)

- **Hotspot** [V verified]: Code that is both complex and changed often; where debt costs the most.  
  Source: ch. 'Identify Code with High Interest Rates': 'Prioritize Technical Debt with Hotspots'. Use it when: Choosing what to refactor first. Typical misuse: Refactoring complex code nobody touches.
  Package note: how to find one read-only, and what it does not prove: code-as-data-lens.md.
- **Complexity trend** [V verified]: How a file's complexity changes over its history.  
  Source: 'Evaluate Hotspots with Complexity Trends'. Use it when: Checking if a hotspot is getting worse. Typical misuse: —
- **Change coupling (coupling in time / temporal coupling)** [V verified]: Files that keep changing together in commits, even without a code dependency.  
  Source: ch. 'Coupling in Time: A Heuristic for the Concept of Surprise' (detect cochanging files). Use it when: Finding hidden dependencies, copy-paste, wrong boundaries. Typical misuse: Confusing it with Hard Parts' static/dynamic coupling.
- **Splinter pattern / principle of proximity** [V verified]: Break a big hotspot into pieces; keep things that change together close together.  
  Source: ch. 'Pay Off Your Technical Debt'. Use it when: Refactoring a large hotspot. Typical misuse: —
- **Code age** [V verified]: Old stable code and new code behave differently; stabilise by age.  
  Source: ch. 'The Principles of Code Age'. Use it when: Package structure decisions. Typical misuse: —
- **Knowledge map / social view of code** [V verified]: Who knows which code, from version-control history; team-code alignment.  
  Source: Pragprog description; chs. 'Beyond Conway's Law', 'Toward Modular Monoliths through the Social View of Code'. Use it when: Onboarding, bus-factor and ownership questions. Typical misuse: Using it to rank people.
- **Conway's law** [V verified]: System structure mirrors communication structure.  
  Source: ch. 'Beyond Conway's Law' (Tornhill extends it). Use it when: When the design fights the org chart. Typical misuse: Treating it as destiny.
- **Behavioral code analysis** [V verified]: Using version-control history (who changed what, when, together) to learn about code and organisation.  
  Source: Pragprog page for Software Design X-Rays; free introduction PDF (read). Use it when: Any question about where risk or coordination cost lies. Typical misuse: Treating it as a verdict or a way to rank people.
- **Technical debt interest** [V verified]: Debt costs most where code is changed often; measure the interest, not a total.  
  Source: ch.2 'Measure Interest Rates' (heading); ch.1 'The Perils of Quantifying Technical Debt' (heading). Use it when: Prioritising what to fix. Typical misuse: Inventing a money figure.
- **Code ownership and diffusion of responsibility** [V verified]: How many people changed a module and who the main contributor is; many small contributors can mean nobody feels responsible.  
  Source: ch.7 'Code Ownership and Diffusion of Responsibility' (heading); Code Maat README (entity-ownership). Use it when: Continuity and onboarding questions. Typical misuse: Ranking people or equating commits with knowledge.
- **Architectural hotspot** [V verified]: A hotspot analysis scaled up to subsystems and boundaries.  
  Source: ch.6 'Divide and Conquer with Architectural Hotspots' (heading); Code Maat README (architectural level). Use it when: Large codebases. Typical misuse: Applying file-level numbers to a whole system unfiltered.
- **Commit messages as eyewitness accounts** [V verified]: Read commit messages to hear why code was changed.  
  Source: Pragprog page for Your Code as a Crime Scene (Pragmatic Bookshelf, March 2015). Use it when: Understanding the story behind a hotspot. Typical misuse: Trusting terse or templated messages.
- **Code Maat** [V verified]: Tornhill's open-source engine that analyses a git log (coupling, ownership, age, churn).  
  Source: github.com/adamtornhill/code-maat README (read). Use it when: Reproducing an analysis; the README gives the git log format. Typical misuse: Using its default thresholds as truth.

## Larson: Staff Engineer (2021) / staffeng.com

- **Staff archetypes: Tech Lead, Architect, Solver, Right Hand** [V verified]: Four common shapes of staff-plus work.  
  Source: staffeng.com 'Staff archetypes'. Use it when: Naming what role Thomas is playing on a piece of work. Typical misuse: Treating them as a ladder or a fixed identity.
- **Snacking / preening / chasing ghosts** [V verified]: Snacking: easy, low-impact work. Preening: low-impact, high-visibility. Chasing ghosts: fixing the problem you had at your last job.  
  Source: staffeng.com 'Work on what matters'. Use it when: Noticing low-value work in a session. Typical misuse: Labelling all small tasks snacking.
- **Edit / finish things / what only you can** [V verified]: Small nudges that unblock a project; getting work over the line; work that won't happen without you.  
  Source: staffeng.com 'Work on what matters'. Use it when: Choosing the next high-leverage move. Typical misuse: —

## Reilly: The Staff Engineer's Path (O'Reilly 2022)

- **Glue work** [V verified]: Less visible work that makes a team succeed (onboarding, noticing gaps, design-doc questions); deliberate is good, unconscious is career-limiting.  
  Source: Reilly, 'Being Glue' talk (noidea.dog/glue); also in Larson. Use it when: When Thomas spends a session on coordination. Typical misuse: Treating glue as non-technical.
- **Three maps (locator, topographical, treasure)** [V verified]: Where you are, what the terrain and politics look like, where you're going.  
  Source: ch. 2 'Three Maps'. Use it when: Onboarding into a new org or codebase. Typical misuse: —
- **Scope, shape, primary focus** [V verified]: The area you own, how you spend effort, and your main focus.  
  Source: ch. 1 'What's Your Scope? What Shape Is Your Role? What's Your Primary Focus?'. Use it when: Clarifying expectations with a lead or client. Typical misuse: 'Operating at scope' as a slogan: not a verified phrase.
- **You set technical direction** [V verified]: Staff engineers own technical direction without being managers.  
  Source: ch. 1 section 'You Set Technical Direction'. Use it when: Framing a direction proposal. Typical misuse: —
- **Why have we stopped? (blocked by a decision, by unassigned work…)** [V verified]: Named reasons a project stalls.  
  Source: ch. 6. Use it when: Diagnosing a stalled piece of work. Typical misuse: —
- **Optimize for maintenance, not creation / create calm** [V verified]: Judge work by its long-term upkeep; be the calm one in incidents.  
  Source: ch. 7 sections. Use it when: Design reviews; incidents. Typical misuse: —
- **Advice, teaching, guardrails, opportunity** [V verified]: Four ways to raise a team's standard, individually and at scale.  
  Source: ch. 8 'Good Influence at Scale'. Use it when: Choosing how to share a lesson. Typical misuse: —

## Lopp: Rands in Repose / Managing Humans

- **Stables and Volatiles** [V verified]: Two engineer types: steady process-keepers and disruptive builders; orgs need both.  
  Source: Rands essay (checked earlier). Use it when: Understanding team friction. Typical misuse: Labelling individuals permanently.
- **The Rands Test** [V verified]: Quick questions to judge an org's communication health.  
  Source: Rands essay (checked earlier). Use it when: First weeks in a new client. Typical misuse: —
- **The Nerd Handbook** [G needs checking]: Essay describing how 'nerds' think and work.  
  Source: Rands essay (200, title only checked). Use it when: Only as Thomas's own reference; content not re-checked. Typical misuse: Building a 'nerd vs manager' theory from it.
  Check 2026-10-18: Verify. Lopp, Rands in Repose, 2007; later ch.23 of Being Geek. Narrower than 'how nerds think': written for nerds' partners.
- **The Update, the Vent, and the Disaster** [V verified]: Three kinds of 1:1; know which one you are in.  
  Source: Rands essay (checked earlier). Use it when: Preparing for a 1:1 or tough meeting. Typical misuse: —

## Newman: Building Resilient Distributed Systems (O'Reilly 2026)

- **Timeout budget propagation** [V verified]: Pass the remaining time budget down the call chain so callees don't work past the caller's deadline.  
  Source: pattern named in the book contents. Use it when: Any chained remote call. Typical misuse: Same fixed timeout at every hop.
- **Client idempotency key** [V verified]: The client sends a unique key so retries don't repeat side effects.  
  Source: pattern named in the book contents. Use it when: Payments, ledger writes, any retried write. Typical misuse: Using a hash of the body as the only key.
- **Thundering herd (four kinds)** [V verified]: Too many requests for too few resources: malicious (DDoS), self-inflicted (cache collapse), retry storm, success-driven (e.g. Healthcare.gov). The symptom is the same, the mitigation differs.  
  Source: ch.5 (TOC sections); the four kinds from the Pragmatic Engineer interview; Newman's own definition "mismatched capacities … too many requests for too few resources". Basis: TOC + transcript. (Resolves the [G] "Thundering herd" entry for the Newman definition.) Use it when: Cache and retry design. Typical misuse: Scaling out against a DDoS: Newman calls the result a "distributed denial of cash attack".
  Package note: replaces the earlier [G] entry 'Thundering herd'; the old entry's check result is kept in the verification notes (CHANGELOG).
- **Load shedding / backpressure** [V verified]: Drop or refuse work when overloaded / tell callers to slow down.  
  Source: Newman (load shedding); Nygard 'Shed Load', 'Create Back Pressure'. Use it when: Overload behaviour. Typical misuse: Retrying shed requests immediately.
- **Graceful degradation / cell-based architecture / progressive collapse** [V verified]: Keep core functions working when parts fail; isolate in cells; avoid failure spreading like a building collapse.  
  Source: patterns named in the book contents. Use it when: Resilience design for critical paths. Typical misuse: —
- **Transactional outbox / dead letter channel** [V verified]: Write the event in the same DB transaction as the state change; park undeliverable messages.  
  Source: patterns named in the book contents. Use it when: Reliable event publishing. Typical misuse: Outbox without idempotent consumers.
- **Four concepts for resilience (Woods)** [V verified]: Robustness (absorb known disturbances), rebound (recover quickly), graceful extensibility (cope with surprise), sustained adaptability (keep learning and changing).  
  Source: ch.1 section "The Four Concepts for Resilience"; Newman credits David Woods; interviews give these glosses. Basis: TOC + transcripts. (Replaces the earlier [G] entry; Woods 2015 is the primary source.) Use it when: Clarifying what "resilient" means in a discussion. Typical misuse: Using "resilience" to mean only robustness.
  Package note: replaces the earlier [G] entry 'Robustness, rebound, graceful extensibility, sustained adaptability'; the old entry's check result is kept in the verification notes (CHANGELOG).
- **Three rules of distributed systems** [V verified]: (1) information cannot move instantly, (2) the thing you want to talk to is sometimes not there, (3) resource pools are not infinite.  
  Source: ch.1 section "The Three Golden Rules of Distributed Systems" (O'Reilly TOC); wording from Newman in the A&U and Pragmatic Engineer interviews. Basis: TOC + two interview transcripts, not the chapter text. Use it when: Classifying the cause of a failure or a design worry. Typical misuse: Treating it as a replacement for the full list of distributed-computing fallacies; Newman offers it as a memory aid.
- **Resilience paradox** [V verified]: Techniques that make a system more robust add complexity, which adds new ways to fail.  
  Source: Newman, A&U and Pragmatic Engineer interviews (Kubernetes and multi-region examples). Basis: transcripts. Use it when: Justifying why you did not add another safeguard. Typical misuse: Using it to avoid any safeguard.
- **Fail open / fail closed** [V verified]: When a dependency's state is uncertain, either allow the action (fail open) or refuse it (fail closed). The right answer depends on business context, and can vary by feature and amount.  
  Source: Pragmatic Engineer interview (e-commerce vs concert tickets; Uber taxi example). Newman links it to CAP/PACELC in ch.12. Basis: transcript. Use it when: Any "what if the upstream is unreachable?" design question. Typical misuse: Choosing one setting for the whole system.
- **Idempotent operation** [V verified]: An operation you can apply many times with the same effect as once (lift "down" button; reads; typically deletes).  
  Source: ch.4 "Pattern: Idempotent Operation"; elevator example in the Pragmatic Engineer interview. Basis: TOC + transcript. Use it when: Any retried call. Typical misuse: Assuming a POST is safe to retry.
- **Idempotency key vs server-side fingerprint** [V verified]: Key = client-generated unique ID, the server stores it and returns the same result for repeats. Fingerprint = server hashes request fields and rejects duplicates; easier to retrofit but can wrongly reject legitimate identical requests. Used together, a fingerprint can reject a reused key with changed parameters.  
  Source: ch.4 "Client Idempotency Key", "Server-Side Request Fingerprinting"; Pragmatic Engineer interview (Danish payment terminal, 20 EC2 instances examples). Basis: TOC + transcript. (Your glossary already has "Client idempotency key"; this entry adds the contrast.) Use it when: Deciding how to make a legacy write retry-safe. Typical misuse: A hash of the body as the only protection for legitimately repeatable requests.
- **Retry storm** [V verified]: Clients retry failures without delay or limit, saturating the dependency they depend on, and turn a small failure into an outage.  
  Source: Pragmatic Engineer interview (Square 2017: no delay, hard-coded limit of 500 retries). Basis: transcript. Use it when: Reviewing retry settings across layers. Typical misuse: Fixing it in one layer while another layer still retries.
- **Cache collapse** [V verified]: A cache that also protects an origin restarts or fails; misses hit the origin, which was not sized for that load.  
  Source: ch.5 section; interview mitigations: flush cache snapshots to disk, or keep services off until the cache refills. Basis: TOC + transcript. Use it when: Any cache in front of a slow or fragile upstream. Typical misuse: Treating the cache as only a speed feature.
- **Leaky bucket / token bucket rate limiting** [V verified]: Admit work at a steady rate, absorbing short bursts; Newman notes the leaky bucket is how TCP does flow limiting.  
  Source: ch.6 "Pattern: Leaky Bucket Rate Limiting"; A&U interview. Basis: TOC + transcript. Use it when: Per-client rate limits at an API layer. Typical misuse: One global limit that lets one client starve the rest.
- **Observability as a property** [V verified]: A matter of degree: how easily you can understand a system's behaviour from its external signals. Built from a stream of structured events; traces join spans by a shared trace ID.  
  Source: Pragmatic Engineer interview; ch.2 "Observability Versus Monitoring". Basis: TOC + transcript. Use it when: Deciding what to instrument before adding resilience features. Typical misuse: Equating observability with dashboards.
- **SLA vs SLO vs SLI** [V verified]: SLI = point-in-time good-or-bad judgement. SLO = the team's commitment built from SLIs. SLA = the contract that triggers consequences when breached.  
  Source: ch.2 "SLAs and SLOs and SLIs, Oh My!"; Newman's quotes in the Pragmatic Engineer interview. Basis: TOC + transcript. (Your glossary has SLO/error budget from the Google SRE book.) Use it when: Setting targets for an endpoint. Typical misuse: Delivering only to the SLA.
- **Guaranteed delivery vs guaranteed processing** [G needs checking]: A broker delivering a message is not proof that the business effect happened once.  
  Source: ch.9 section heading only. Definition is my reading of the heading. Basis: heading only. Use it when: Event-driven flows. Typical misuse: Assuming "exactly once" delivery removes the need for idempotent consumers.
- **Hexagonal model for sociotechnical systems** [V verified]: Six aspects to examine together: people, culture, goals, technology and infrastructure, processes, external factors.  
  Source: ch.13 section heading; A&U interview names technology, process, culture and goals. Basis: TOC + transcript (the six names come from the TOC). Use it when: Looking for non-code causes of failure. Typical misuse: Reducing an incident to a single technical root cause.
- **Cognitive debt** [V verified]: Shared mental models of the program erode when people go off in different directions, each working with an AI assistant. Newman attributes the term to Margaret-Anne Storey.  
  Source: Pragmatic Engineer interview transcript (the passage on "cognitive debt" and shared mental models); ch.15 heading "AI and the Rise of Cognitive Debt". Basis: transcript + TOC heading. Use it when: Reviewing how much of a design the whole team can still explain. Typical misuse: Using it as a synonym for technical debt.
- **Cognitive surrender** [G needs checking]: Accepting AI output without scrutiny, e.g. an "LGTM" reflex.  
  Source: the phrase "cognitive surrender" appears in the episode intro of the Pragmatic Engineer transcript; the definition and the LGTM detail come from the biggo.com summary (reported), not from transcript text I read. Basis: reported. Use it when: Reviewing AI-written code or specs. Typical misuse: Treating it as Newman's definition before you check the episode.
- **Game day** [V verified]: A planned exercise where a team practises responding to a simulated failure, such as a region outage.  
  Source: ch.15 heading; A&U interview (incident.io example; Google SRE "wheel of misfortune"). Basis: TOC + transcript. Use it when: Building sustained adaptability. Typical misuse: A box-ticking drill with no debrief.

## Nygard: Release It! 2nd ed. (Pragmatic 2018)

- **Circuit breaker** [V verified]: Stop calling a failing dependency for a while, then test it.  
  Source: Stability Patterns (also in Newman). Use it when: Integration points that fail slowly. Typical misuse: Breakers with no fallback or observability.
- **Bulkhead** [V verified]: Partition resources so one failure can't sink everything.  
  Source: Stability Patterns (also in Newman). Use it when: Shared pools, tenants, critical vs non-critical paths. Typical misuse: —
- **Integration points / cascading failures / chain reactions** [V verified]: Every remote call is a risk; failures spread across layers and replicas.  
  Source: Stability Antipatterns. Use it when: Reviewing a new dependency. Typical misuse: —
- **Steady state / fail fast / unbounded result sets** [V verified]: Keep resources from growing without limit; fail early; always cap query results.  
  Source: Stability Patterns and Antipatterns. Use it when: Batch jobs, logs, queries. Typical misuse: —

## Google: Site Reliability Engineering (2016), sre.google

- **SLO / error budget** [V verified]: A target for reliability; the budget is the allowed unreliability that pays for change.  
  Source: SRE book 'Embracing Risk' ('Forming Your Error Budget'). Use it when: Release-speed vs reliability arguments. Typical misuse: Aiming for 100%; the target is both a minimum and a maximum.
- **'Hope is not a strategy'** [V verified]: Decide with data, not hope.  
  Source: SRE book 'Embracing Risk' (unofficial motto). Use it when: Risky launch decisions. Typical misuse: —
- **Blameless postmortem** [G needs checking]: Learn from incidents without blaming people.  
  Source: sre.google 'Postmortem Culture'; not re-checked this session. Use it when: After any incident. Typical misuse: Blameless meaning no actions.
  Check 2026-10-18: Verify. Allspaw, 'Blameless PostMortems and a Just Culture' (Etsy, 2012); Google SRE 'Postmortem Culture'. Add the 'second story': why the action made sense at the time.
- **Four golden signals** [V verified]: Latency, traffic, errors, saturation: the four metrics to measure for a user-facing system.  
  Source: Google SRE book, ch.6 'Monitoring Distributed Systems' (read). Use it when: Choosing what to monitor. Typical misuse: Treating them as the complete set.
- **Tail latency (worry about your tail)** [V verified]: Averages hide slow requests; look at distribution (histograms, percentiles).  
  Source: Google SRE book ch.6, section 'Worrying About Your Tail'. Use it when: Latency discussions. Typical misuse: Reporting only the mean.
- **Symptoms vs causes (what vs why)** [V verified]: Monitoring should answer what is broken and why; page on symptoms.  
  Source: Google SRE book ch.6 sections 'Symptoms Versus Causes'. Use it when: Designing alerts. Typical misuse: Paging on causes.
- **Black-box vs white-box monitoring** [V verified]: Black-box tests externally visible behaviour; white-box uses internals such as logs and metrics.  
  Source: Google SRE book ch.6 'Definitions' and 'Black-Box Versus White-Box'. Use it when: Choosing monitoring styles. Typical misuse: Thinking one replaces the other.

## Majors / Honeycomb (Observability Engineering authors)

- **High cardinality / high dimensionality** [V verified]: Many unique values per field / many fields per event; needed to find fine-grained needles.  
  Source: Honeycomb blog 'So You Want To Build An Observability Tool…'. Use it when: Instrumentation and telemetry design. Typical misuse: Dropping user or request IDs to save cost without saying so.
- **Known-unknowns vs unknown-unknowns** [V verified]: Monitoring covers what you predicted; observability lets you ask new questions without shipping new code.  
  Source: Honeycomb blog posts by Majors. Use it when: Deciding monitoring vs observability work. Typical misuse: —
- **'What question can't you answer?'** [G needs checking]: Ask which production question the current telemetry cannot answer.  
  Source: Paraphrase of the unknown-unknowns test; exact quote not verified. Use it when: Starting observability work. Typical misuse: Quoting it as Majors' words.
  Check 2026-10-18: Keep G. No exact quote found; treat as a paraphrase of the unknown-unknowns test. Never quote it as Majors' words.
- **Structured events** [V verified]: Wide records with named fields as the building block of observability, more than metrics or free-text logs.  
  Source: Observability Engineering (O'Reilly, May 2022) ch.5 heading (O'Reilly ToC). Use it when: Instrumentation design. Typical misuse: Logging strings and hoping to search them.
- **Core analysis loop** [V verified]: The iterative way to find the cause by slicing events, from Observability Engineering.  
  Source: Observability Engineering ch.8 heading 'Debugging from First Principles Using the Core Analysis Loop' (heading only, body not read). Use it when: Debugging with rich events. Typical misuse: Treating it as dashboards-only.

## Morris: Infrastructure as Code, 3rd ed. (O'Reilly 2025)

- **Immutable server / disposable things / avoid snowflakes** [V verified]: Replace servers instead of changing them; everything reproducible.  
  Source: contents: 'Avoid Snowflake Systems', 'Create Disposable Things', 'Immutable Server'. Use it when: Infra changes and drift. Typical misuse: —
- **Expand and contract** [V verified]: Change live infrastructure or schemas in safe incremental steps: add new, migrate, remove old.  
  Source: contents: 'Use Expand and Contract'. Use it when: Schema and infra migrations. Typical misuse: Skipping the contract step.
- **Build once, deploy many** [G needs checking]: Build one artefact and promote it through environments.  
  Source: named in the contents as summarised earlier; not re-checked. Use it when: Pipeline design. Typical misuse: —
  Check 2026-10-18: Verify. Humble & Farley, Continuous Delivery (2010), 'Only build your binaries once'. Keep config out of the artefact.
- **Compliance as code / shift left** [V verified]: Put governance checks into the delivery workflow.  
  Source: contents: 'Compliance as Code', 'Shift Left'. Use it when: Policy checks in pipelines. Typical misuse: —
- **Define everything as code** [V verified]: A core practice of infrastructure as code: infrastructure is defined in files under version control.  
  Source: Morris, IaC 2nd ed. ch.1 and ch.4 headings (O'Reilly ToC); 3rd ed. Part II 'Design Principles For Infrastructure as Code'. Use it when: Finding what lives outside version control. Typical misuse: Writing code for one-off resources.
- **Configuration drift** [V verified]: Differences accumulate between systems that should be alike.  
  Source: Morris, IaC 2nd ed. ch.2 heading (O'Reilly ToC); ch.20 'Preventing Configuration Drift'. Use it when: Manual changes in a live system. Typical misuse: Assuming drift only happens in servers.
- **Feature toggle (for safe change)** [V verified]: Hide incomplete work behind a switch so it can ship safely.  
  Source: Morris, IaC 2nd ed. ch.21 heading 'Feature Toggles' (O'Reilly ToC). Use it when: Shipping a migration step. Typical misuse: Leaving toggles in forever.

## Postel, King, Yablonski, RFC 9413: robustness and boundary parsing

- **Postel's law (robustness principle)** [V verified]: "Be conservative in what you send, liberal in what you accept." Applied here as three clauses: liberal toward user intent, strict at the system boundary, conservative in output.  
  Source: Laws of UX page (Yablonski's book, ch.5); wording of origin from RFC 760/1958 as quoted inside RFC 9413 (read). The three-clause split is my formulation. Use it when: Deciding how forgiving an input path, an API layer, or an agent's own behaviour should be. Typical misuse: Reading it as "accept anything and guess", which RFC 9413 calls harmful beyond the early life of a protocol.
- **Virtuous intolerance** [V verified]: Failing loudly on input a specification calls faulty, with a clear error to the sender, so problems get fixed instead of hidden.  
  Source: RFC 9413 section 5.1 (read in full). Use it when: Choosing between silent recovery and a loud rejection at an API boundary. Typical misuse: Rejecting harmless format variation in user-typed input (RFC 9413 section 2.3 allows flexibility there).
- **Protocol decay / bug-for-bug compatibility** [V verified]: Tolerating faulty input lets the faults spread until every implementation must copy them.  
  Source: RFC 9413 sections 4.1-4.2 (read). Use it when: Explaining why a "temporary" tolerance in an adapter needs an owner and an expiry. Typical misuse: Applying it to closed systems where you control both sides (the RFC's own applicability limit).
- **Shotgun parsing** [V verified]: Validation checks spread across processing code, hoping one catches every bad case; invalid input can be partly processed.  
  Source: King's post quoting the LangSec paper "The Seven Turrets of Babel" (2016). Use it when: Reviewing code with `if x is not None` sprinkled through business logic. Typical misuse: —
- **Make illegal states unrepresentable** [V verified]: Choose types so that an invalid combination cannot be constructed.  
  Source: King's post uses the phrase as advice item 1; I did not verify who coined it. Use it when: Designing state models (tagged unions, non-empty lists). Typical misuse: Over-modelling a throwaway script (King: "ideals to strive for, not strict requirements").
- **Tagged (discriminated) union** [V verified]: A union whose members each carry a distinct tag value so the right case is chosen without guessing.  
  Source: Pydantic docs "Unions" (fetched 2026-10-18). Use it when: Modelling states or message types. Typical misuse: An untagged union of similar models relying on "smart mode" ordering.
- **Silent default / silent fallback** [G needs checking]: Filling a missing value or returning a catch-all result instead of failing, hiding bad input. (Working term in this package, not a book term.)  
  Source: my inference from RFC 9413 section 4 ("Tolerating unexpected input … conceals problems"). Use it when: Reviewing `.get(x) or default`, `else: return "unknown"`, `except: pass`. Typical misuse: Treating every default as bad; a documented, visible default is fine.

## Cognitive limits: Miller (1956), Cowan (2001)

- **Miller's magical number seven (7 ± 2)** [V verified]: In 1956 Miller summarised findings that people can keep about seven items (plus or minus two) in immediate memory, and that grouping items into **chunks** raises how much information fits.  
  Source: Miller (1956), "The Magical Number Seven, Plus or Minus Two: Some Limits on Our Capacity for Processing Information", *Psychological Review* 63, 81-97 (bibliographic details from the PDF header and from citing papers; I did not read the whole paper). Seemann uses seven as "a symbol of this cognitive limit" ("Referential transparency fits in your head", blog.ploeh.dk, 2021-07-28; also "Curb code rot with thresholds", 2020-04-13: "a token", "an archetype"). Use it when: Justifying small functions, short lists of options, few items per diagram or message. Typical misuse: Treating 7 as a precise limit. Seemann and later research both say otherwise.
- **Cowan's magical number 4** [V verified]: Cowan (2001) argued that when chunking and rehearsal are controlled, the limit of what you hold in focus is about **four chunks** (often given as 3 to 5).  
  Source: Cowan (2001), "The magical number 4 in short-term memory: A reconsideration of mental storage capacity", *Behavioral and Brain Sciences* 24(1), 87-114 (abstract read on PhilArchive: "that number [seven] was meant more as a rough estimate and a rhetorical device than as a real capacity limit… a single, central capacity limit averaging about four chunks"). Use it when: Designing for the harder, in-the-moment limit (a function's live variables, a choice menu). Typical misuse: Saying "science proved it is 4". The topic is still debated (the review by Cowan 2010 on PMC says the limit is "predictable" when and how, but others disagree; I did not read it in full).
- **Chunk** [V verified]: A unit that is meaningful to the person; a familiar group counts as one item.  
  Source: Miller 1956 as summarised in the PMC articles I read (reported by those summaries). Use it when: Deciding how to group a long list so it fits. Typical misuse: Calling any short string "a chunk" regardless of whether the reader knows it.

## Aniche: Simple Object-Oriented Design (Manning 2024)

- **Tell, don't ask** [V verified]: Call an operation on the object that owns the state instead of reading its state, deciding outside and writing it back.  
  Source: Manning page and O'Reilly table of contents, §3.3.1 'Tell, don't ask' (heading; body not read). Use it when: Reviewing code that reads fields then branches on them. Typical misuse: Using it to hide a query that is the real point (reports).
- **Consistent objects (encapsulate whole actions)** [V verified]: A class is responsible for its own consistency; offer whole actions, not raw field edits.  
  Source: Manning page and O'Reilly table of contents, §3.1.1, §3.1.2. Use it when: Entities whose invariants callers can break. Typical misuse: Applying it to plain data-transfer objects.
- **Explicit preconditions / validation components** [V verified]: Check inputs at the start and fail loudly; extract validation into a component when the checks are many.  
  Source: Manning page and O'Reilly table of contents, §3.2.1, §3.2.2. Use it when: Silent returns on bad input; null handling (§3.2.3). Typical misuse: Adding a silent default (see Postel entries).
- **Aggregate / aggregate root** [V verified]: A cluster of objects reached only through one root that enforces the cluster's invariants (DDD).  
  Source: Manning page and O'Reilly table of contents, §3.5; publisher page; the concept is from Evans' DDD. Use it when: Invariants that span several objects. Typical misuse: Making every entity a root.
- **Interface discovery / stable code** [V verified]: Let high-level code define the small interface it needs; low-level code implements it.  
  Source: Manning page and O'Reilly table of contents, §4.1.1, §4.1.2; §4.1.3 says when not to separate. Use it when: Business rules coupled to a driver or SDK. Typical misuse: Adding an interface with one implementation and no need.
- **Only require or return classes you own** [V verified]: Keep third-party types out of your signatures; translate at the adapter. Also watch indirect leakage.  
  Source: Manning page and O'Reilly table of contents, §4.2.1, §6.3, §6.3.2. Use it when: A library type appears in a domain method. Typical misuse: Banning standard-library types.
- **Dependency injection (inject collaborators)** [V verified]: Pass collaborators in; avoid static methods for operations that change state.  
  Source: Manning page and O'Reilly table of contents, §4.4, §4.4.1, §4.4.2. Use it when: Hidden global dependencies. Typical misuse: Adding a container when constructor wiring is enough.
- **Extension point** [V verified]: A deliberate place where behaviour can vary, added when a variation can be named.  
  Source: Manning page and O'Reilly table of contents, §5.1.2; §5.3 'Prefer simple abstractions'. Use it when: Several near-identical branches that keep growing. Typical misuse: Building extension points for guessed futures.
- **Chain of Responsibility** [V verified]: Break complex business logic into a sequence of small handlers, each deciding whether to act or pass on.  
  Source: Manning publisher page ('using patterns like Chain of Responsibility when needed'). Use it when: A long rule cascade that keeps gaining branches. Typical misuse: Using it for one or two rules.
- **Encapsulate infrastructure errors into domain errors** [V verified]: Catch low-level failures at the adapter and expose domain-level errors.  
  Source: Manning page and O'Reilly table of contents, §6.4; publisher Q&A ('prevent third-party exceptions from leaking'). Use it when: SDK or SQL exceptions seen in business code. Typical misuse: Wrapping so deeply that the cause is lost: keep it as a cause.
- **Deep module** [V verified]: A simple interface on top of complex functionality, which reduces coupling.  
  Source: Manning page and O'Reilly table of contents, §7.1; publisher Q&A defines it. Use it when: Judging module boundaries. Typical misuse: Mistaking big for deep.
- **No intimacy between modules** [V verified]: Modules do not reach into each other's internals; consider events to decouple.  
  Source: Manning page and O'Reilly table of contents, §7.3, §7.3.2, §7.3.5. Use it when: Imports of another module's internal classes. Typical misuse: Treating every call as intimacy.
- **Complexity as personal hygiene** [V verified]: Reduce complexity regularly and in small amounts, like hygiene, not as an occasional big clean.  
  Source: Manning page and O'Reilly table of contents, §1.3.1; publisher Q&A. Use it when: Arguing for small steady refactoring. Typical misuse: Using it to justify unrequested refactors.
- **Good-enough design** [V verified]: Aim for a design that is good enough now and easy to refactor; the code will never be perfect.  
  Source: Manning page and O'Reilly table of contents, §1.3.7, §8.3. Use it when: Stopping a perfection spiral. Typical misuse: An excuse to skip needed design.

## Granin: Functional Design and Architecture (Manning 2024)

- **Functional Declarative Design (FDD)** [V verified]: Granin's design approach: describe what should happen in domain terms and interpret it elsewhere.  
  Source: Manning page ('you'll discover Functional Declarative Design'). Use it when: Framing a functional architecture. Typical misuse: Treating it as a law: the book calls itself opinionated.
- **Essential vs accidental complexity** [V verified]: Essential complexity comes from the problem; accidental complexity comes from the solution.  
  Source: Manning page and O'Reilly table of contents, §1.3 heading; the pair of terms is Brooks' ('No Silver Bullet', cited in Tornhill's introduction). Use it when: Before choosing a pattern. Typical misuse: Calling everything accidental.
- **Service Handle pattern** [V verified]: A service as a value holding its operations, passed in so a fake can replace it.  
  Source: Manning page and O'Reilly table of contents, §4.2.2, §4.2.4. Use it when: Lightest way to invert a dependency in functional code. Typical misuse: Using it with one implementation and no need.
- **Embedded DSL (eDSL) with algebraic data types** [V verified]: A domain's actions modelled as a tagged union and scripts written in that vocabulary.  
  Source: Manning page and O'Reilly table of contents, §5.1, §5.2. Use it when: Domains with a stable vocabulary of actions. Typical misuse: Open-ended vocabularies.
- **Free monad (separate computation from interpretation)** [V verified]: Scripts as data, with interpreters that decide how to run them.  
  Source: Manning page and O'Reilly table of contents, §6.2.1; publisher page; §6.2.3 lists advantages and disadvantages (not read). Use it when: Several real interpreters are needed (run, simulate, record). Typical misuse: A simple interface of functions is enough, or the team cannot read it.
- **Hierarchical free monads** [V verified]: Nesting lower-level languages inside higher-level ones to give each subsystem its own interface.  
  Source: Manning page and O'Reilly table of contents, §6.4.2. Use it when: Large free-monad designs. Typical misuse: Small programs.
- **State handling: argument-passing, state monad, impure mutable** [V verified]: Three ways to deal with state: pass it explicitly, thread it in a state monad, or mutate at a labelled boundary.  
  Source: Manning page and O'Reilly table of contents, §7.2.1, §7.2.2, §7.2.4. Use it when: Making state change explicit. Typical misuse: Copying large state in hot loops.
- **Actor model** [V verified]: Independent parts own state and communicate by messages.  
  Source: Manning page and O'Reilly table of contents, §8.1; publisher page. Use it when: Long-lived stateful components. Typical misuse: Simple call chains.
- **Software transactional memory (STM)** [V verified]: Composable atomic updates to shared state.  
  Source: Manning page and O'Reilly table of contents, §9.2; publisher page. Use it when: Shared mutable state in a language that offers STM. Typical misuse: Languages without STM; use the platform queue.
- **Structured logging** [V verified]: Log events with named fields through an interface, not strings through a global logger.  
  Source: Manning page and O'Reilly table of contents, §10.1.2 (global static mutable logger), §10.1.3. Use it when: Logging design. Typical misuse: Throwaway scripts.
- **Bracket pattern / RAII** [V verified]: Acquire, use and release a resource in one construct so release always runs.  
  Source: Manning page and O'Reilly table of contents, §10.3, §10.3.1, §10.3.2. Use it when: Files, connections, locks. Typical misuse: When the language gives you with/using/defer already.
- **Type-safe persistence / Higher-Kinded Data (HKD)** [V verified]: Distinct key and value types for a database layer, using advanced type features.  
  Source: Manning page and O'Reilly table of contents, ch.11 'Type-safe key-value database subsystem', §12.1.2 'The HKD pattern'; publisher page (GADTs, HKD). Use it when: A typed wrapper to stop wrong-key bugs. Typical misuse: Languages where this is costly.
- **Error domain** [V verified]: Each layer defines its own error type; errors are translated when crossing layers.  
  Source: Manning page and O'Reilly table of contents, §13.1.2; §13.1.1 'Errors vs. exceptions'. Use it when: Layered designs. Typical misuse: Fighting the host language's exception idiom.
- **Dependency-inversion encodings (Service Handle, ReaderT, free monad, GADT, final tagless)** [V verified]: Five named ways to invert a dependency in functional code, compared in the book.  
  Source: Manning page and O'Reilly table of contents, §13.2.1 to §13.2.7. Use it when: Choosing a mechanism. Typical misuse: Picking the heaviest by fashion.

## Testing inspirations (lens only, not rules)

- **Test-driven development (TDD)** [V verified]: Write new code only after an automated test has failed; eliminate duplication.  
  Source: Beck, Test-Driven Development: By Example (Addison-Wesley, Nov 2002, ISBN 0321146530): preface via the Pearson sample and InformIT page. Use it when: Naming the lens; not a rule for Thomas. Typical misuse: Making it mandatory.
- **Mutation testing** [V verified]: Make a small change to the program and see whether the tests notice.  
  Source: DeMillo, Lipton, Sayward, 'Hints on Test Data Selection', Computer 11(4), April 1978 (IEEE Xplore abstract and excerpt). Use it when: Naming the lens when someone asks how good the tests are. Typical misuse: Making it mandatory.
- **Coupling effect (testing)** [V verified]: Tests that catch simple faults tend to catch more complex ones; described in the paper as an empirical principle, not proven.  
  Source: DeMillo et al. 1978 (excerpt). Use it when: Explaining why mutation testing can work. Typical misuse: Quoting it as a proven law.
- **Property-based testing** [V verified]: State a property for all inputs and let a tool test many generated inputs.  
  Source: Claessen & Hughes, QuickCheck, ICFP 2000, pp.268-279 (ACM abstract). Use it when: Naming the lens; link to Granin ch.15. Typical misuse: Making it mandatory.
- **Swiss cheese testing model / progressive testing** [V verified]: Several imperfect test layers overlap so gaps in one are covered by another.  
  Source: Morris, IaC 2nd ed. ch.8 headings (O'Reilly ToC; heading only). Use it when: Discussing layers of checks. Typical misuse: Treating more layers as always better.

## Gregg: Systems Performance, 2nd ed. (Addison-Wesley 2020), brendangregg.com

- **USE Method** [V verified]: For every resource, check utilization, saturation and errors.  
  Source: brendangregg.com/usemethod.html (read in full). Use it when: Early in a performance investigation to find bottlenecks. Typical misuse: Expecting it to solve everything; Gregg calls it one tool in a larger toolbox.
- **Saturation** [V verified]: The degree to which a resource has extra work it cannot service, often queued.  
  Source: brendangregg.com/usemethod.html (terminology list). Use it when: Asking whether a resource is queuing. Typical misuse: Looking only at utilization averages (they hide bursts).
- **Workload characterization / drill-down analysis** [V verified]: Follow-up strategies after USE: describe the load, then dig into the suspect.  
  Source: brendangregg.com/usemethod.html, section 'Strategy'. Use it when: After finding a bottleneck. Typical misuse: Tuning before describing the workload.

## Cloud: AWS Well-Architected Framework

- **Well-Architected pillars** [V verified]: Six pillars: operational excellence, security, reliability, performance efficiency, cost optimization, sustainability.  
  Source: docs.aws.amazon.com/wellarchitected/latest/framework/the-pillars-of-the-framework.html (fetched). A vendor framework.. Use it when: A checklist lens for a backend review. Typical misuse: Treating a vendor framework as a standard.

## Migration techniques (refactoring-partner.md)

- **Strangler Fig (gradual modernisation)** [V verified]: Replace a legacy system gradually: build new parts beside the old and move behaviour over in small pieces.  
  Source: Fowler, 'Strangler Fig', 22 Aug 2024 (page read). Four activities named by Cartwright, Horn and Lewis.. Use it when: Modernising a system users cannot do without. Typical misuse: A big-bang rewrite with the same name.
- **Branch by Abstraction** [V verified]: Introduce an abstraction layer so old and new implementations can coexist while callers move over.  
  Source: Fowler, 'Branch By Abstraction', 7 Jan 2014 (page read); term credited to Paul Hammant. Use it when: Replacing a module or library under many callers. Typical misuse: Using a version-control branch instead.
- **Parallel run** [G needs checking]: Run old and new implementations together and compare results before cutover.  
  Source: Fowler mentions the variation 'verifying that the two implementations return the same results' on the Branch By Abstraction page; the name 'parallel run' is not verified here. Use it when: Proving equivalence before cutover. Typical misuse: Ignoring the cost of comparison logic.

## Communication (Thomas named these; working usage)

- **Minto / Pyramid Principle** [G needs checking]: Lead with the governing thought, then grouped supporting reasons, then details. Used here for reports to Thomas after a context switch.  
  Source: Barbara Minto, *The Pyramid Principle*; I did not re-read a publisher page this session. Use it when: Status, handoff, "what happened?", any report he must read after other work. Typical misuse: A diary of steps, or a conclusion buried under files and slang.
- **ASD-STE100 (Simplified Technical English)** [G needs checking]: A controlled-language specification for technical documentation (ASD). Workspace public-facing drafts use a working subset: short sentences, one idea each, one term per meaning, active voice, names defined at first use. This is not the licensed dictionary.  
  Source: ASD-STE100, public description of the standard; spec body and dictionary not held here. Use it when: Text a human will read outside this chat. Typical misuse: Inventing STE rule numbers, or calling chat notes "STE-compliant".
- **Humanizer** [G needs checking]: A de-slop / author-voice pass on public prose (plain English, complete sentences, neighbouring-engineer reader). The pass is `w-thomas` §7, then pstack `unslop` as a second check; score the result with `w-thomas-score --reader <reader-name> <file>`. Never claim a skill ran unless it was loaded this session.  
  Source: Thomas's steer (conversation, 2026-10-18). Use it when: After the STE pass on public-facing text. Typical misuse: Claiming the skill ran when it was not loaded.

## Entries that need checking (G)
- 'It depends' discipline
- 'Will I be okay maintaining this?'
- Zeigarnik effect
- Seam
- Characterization test
- Two hats (refactoring vs adding function)
- Bounded context / anticorruption layer
- Code health
- The Nerd Handbook
- Jitter (backoff with jitter)
- Shuffle sharding
- Blameless postmortem
- 'What question can't you answer?'
- Build once, deploy many
- Guaranteed delivery vs guaranteed processing
- Cognitive surrender
- Silent default / silent fallback
- Parallel run
- Minto / Pyramid Principle
- ASD-STE100 (Simplified Technical English)
- Humanizer

Also not verified as written, so left out or flagged as loose fits: "architects fold space", "operating at scope", "editor" as an archetype (the verified word is "Edit"), "fresh eyes" (Lopp), and the Amazon "one-way/two-way door" wording.
