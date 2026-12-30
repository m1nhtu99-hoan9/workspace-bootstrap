# Hohpe moves: rules, labels and examples

Gregor Hohpe is the centre of the w-thomas Craft Bar. Each move below gives the rule, the verified source, when
to use it, the typical misuse and a weak/strong pair. Describe the move; never copy his sentences.

**Labels.** **V**: the title or phrase appears on a checked public page (the O'Reilly table of contents for *The
Software Architect Elevator*, April 2020, https://www.oreilly.com/library/view/the-software-architect/9781492077534/ ;
the *37 Things One Architect Knows About IT Transformation* page, https://architectelevator.com/book/37things/ ;
or the named blog page). **I**: the writing transfer is an inference from the title or section headings; the
chapter body is not quoted here.

Short quotes below are the one-line chapter summaries from the 37 Things page, quoted exactly.

## Attitude anchors

### H3 Every system is perfect… (ch. 10) [V title; I transfer]
- **Rule.** A system is the logical result of the forces, feedback loops and use cases that shaped it. Describe
  those forces before you propose a fix, and change the structure, not the people.
- **Use it when:** any critique of an existing system, process or codebase.
- **Misuse:** calling a broken system "perfect" to avoid fixing it.
- Weak: "The billing service is a mess because the old team cut corners."
- Strong: "The billing service was built for one tenant and monthly invoices. We now run forty tenants and daily
  usage billing, so every new tenant adds a special case. The fix is a tenant model, not more care."

### H1 Architecture is selling options (ch. 9) [V]
- **Rule.** An abstraction, flag or seam is an option: it buys the right to decide later. Name the decision it
  defers, its strike price (what it costs now) and why uncertainty makes it worth buying.
- **Use it when:** justifying flexibility in a design doc or PR.
- **Misuse:** buying every option. See H2.
- Weak: "We make the storage layer pluggable for flexibility."
- Strong: "We put storage behind one interface so we can defer the choice between Postgres and DynamoDB until the
  load test in March. The cost is one adapter and its tests."

### H2 Gregor's law [V]
- **Source:** https://architectelevator.com/gregors-law/ : "Excessive complexity is nature's punishment for
  organizations that are unable to make decisions."
- **Rule.** Each option kept open adds complexity. State the decision you are making now and the options you are
  deliberately closing.
- **Use it when:** pushing back on "make it configurable".
- **Misuse:** refusing flexibility you do need.

## Explaining and writing

### H5 Show the kids the pirate ship (ch. 19) [V; I transfer]
- 37 Things: "Don't just show the parts, but excite your audience with the purpose of your system."
- **Rule.** The assembled purpose first, then the parts. In a doc, the first heading is the purpose or the
  problem, never "Background".
- **Use it when:** opening a design doc, demo, review or report.
- **Misuse:** all ship, no bricks.

### H6 Build a ramp, not a cliff (ch. 18, section title) [V; I transfer]
- 37 Things: "You can convey complex topics as long as you build a smooth ramp for the reader."
- **Rule.** Start from what the reader knows and climb in small steps. Create the vocabulary first (section "First,
  Create a Language") and keep one level of detail per passage (section "Consistent Level of Detail").
- **Use it when:** explaining upward or to a newcomer.
- **Misuse:** a ramp so gentle the point never arrives.
- Weak: "We use 2PC across the ledger and the outbox, so XA semantics apply."
- Strong: "A two-phase commit (2PC) makes two databases agree before either one saves. First each database
  promises it can save, then both save. We use it between the ledger and the outbox."

### H7 Emphasis over completeness / the five-second test (ch. 21) [V]
- 37 Things: "Highlight the essence of the system you are describing as opposed to trying to document reality."
- **Rule.** The main point lands in five seconds. Cut anything that does not serve it. Applies to diagrams first,
  and to opening sentences and summaries too [I].
- **Misuse:** leaving out what the reader needs to decide.

### H16 Writing for busy people (ch. 20) [V]
- 37 Things: "Make your documents navigable so readers can get value even if they don't read everything."
- **Rule.** Headings that say what the section contains, the answer first in each section, lists only for real
  sets. The chapter's section titles include "The Curse of Writing: Linearity" and "Unit Testing Technical Papers"
  [V titles]; read them as: plan for readers who jump, and test the doc on a reader before you ship it [I].
- **Misuse:** a navigable shell with no content.

### H18 Sketching bank robbers (ch. 24) [V; I transfer]
- 37 Things: "Having knowledge of a system and being able to articulate it are two different skills."
- **Rule.** The people who know a system rarely draw it well. Draft the picture with them, show it, and redraw
  when they say it is wrong (section "That's Wrong! Do It Again!").
- **Use it when:** documenting a system someone else built.
- **Misuse:** presenting the first sketch as the truth.

## Diagrams

### H8 Diagram-driven design (ch. 22) [V]
- **Rule.** Drawing is a design tool. If the design is hard to draw, fix the design. Limit the levels of
  abstraction in one picture and show degrees of uncertainty (section titles).
- **Misuse:** polishing the picture instead of the design.

### H9 Drawing the line (ch. 23) [V]
- 37 Things: "Be cautious if someone shows you an architecture picture without lines."
- **Rule.** Lines carry the architecture. Every line says what it means. Let arrows point the way data or control
  flows, and label in place instead of leaning on a legend (ch. 21 sections "Let Arrows Point", "Legends Are
  Crutches").
- **Misuse:** lines with no stated meaning.
- Weak (Mermaid): `A --> B` and `B --> C` with no labels.
- Strong: `Orders -->|publishes OrderPlaced| Bus` and `Bus -->|delivers at least once| Billing`.

## Systems, delivery and organisations

### H4 If you never kill anything, you will live among zombies (ch. 12) [V]
- 37 Things: "Stuff that you don't kill (or retire) will eat your brains."
- **Rule.** Every proposal for something new says what it retires, and when.
- **Misuse:** retiring without a migration path.

### H10 Never send a human to do a machine's job (ch. 13) [V]
- 37 Things: "Automate Everything. What you can't automate, make a self-service."
- **Rule.** A repeated manual step in a runbook or onboarding doc becomes a script or a self-service, or the doc
  says why not yet.
- **Misuse:** automating a process nobody understands.

### H11 Your coffee shop doesn't use two-phase commit (ch. 17) [V]
- **Rule.** Explain consistency with the real-world mechanism: correlation, retry, write-off, compensating action
  (section titles).
- **Use it when:** explaining eventual consistency to non-engineers.
- **Misuse:** waving away real consistency needs such as a ledger.

### H12 Black markets are not efficient (ch. 29) [V]
- **Rule.** When work moves only through knowing the right person, name the official path that fails and the fix.
- **Misuse:** treating all informal help as bad.

### H13 Who likes standing in line? (ch. 39) [V]
- 37 Things: "Driving up utilization may look more efficient, but it will drive wait times to infinite."
- **Rule.** Look between the activities (section title): name the queue, the wait and the utilisation that causes
  it.
- **Misuse:** arguing for idle teams.

### H14 Economies of speed (ch. 35) [V]
- **Rule.** Argue with the cost of delay (section title), not only the cost of scale.
- **Misuse:** ignoring real scale effects.

### H17 Architects live in the first derivative (ch. 3) [V]
- **Rule.** Describe how the design behaves under change: what is cheap to change, what is expensive, and how fast
  each part moves (section "Rate of Change Defines Architecture").
- **Misuse:** reading it as "move fast".

### H19 Dissecting IT slogans (ch. 26, "Reverse-Engineering Organizations") [V titles; I transfer]
- **Rule.** When a slogan blocks a proposal ("quality can be added later", "late changes are expensive"), write out
  the belief behind it and the condition under which it stops holding. Both slogans are section titles of ch. 26.
- **Misuse:** mocking the slogan instead of answering the belief.

### H15 Folding a complex space into one dimension [V section title]
- **Source:** "The Architect's Path (Part 1 - Model)", https://architectelevator.com/architecture/architect-path/ ,
  section title. The post orders architecture topics by scope, then names the limit in the next section, "One
  Dimension Might Not Be Enough".
- **Rule.** Order a many-sided topic along one axis to make it approachable, and say what the fold hides.
- **Use it when:** learning paths, roadmaps, reading orders.
- **Misuse:** quoting it as a rule. It is a section title. "Architects fold space" is not his wording.

## Register note

Hohpe's book titles carry wit ("Show the Kids the Pirate Ship!", "Code Fear Not!") inside a formal register, and
his blog allows a smiley. That is the floor for Thomas's human-reader writing (SKILL.md §5). ThePrimeagen-style slang,
caps and profanity sit above that floor and only in thomas-in-chat.
