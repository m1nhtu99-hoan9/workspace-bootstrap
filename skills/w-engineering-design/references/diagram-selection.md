# Choose a developer diagram by the question

Audience: a developer trying to understand or change a system. Start with the smallest view that answers the question. The visual does not need an executive-level summary or impressive volume of metrics. Preserve source IDs and a way to check the diagram against code, traces, or a model.

| Question | Appropriate view | What the arrows mean | First interaction |
|---|---|---|---|
| What runs where, and what calls what? | C4 container or component at one level | Directed relationship with protocol/technology where relevant | Select an element to inspect responsibility and source/config |
| In what order do components exchange messages? | UML-like sequence (only call it UML if notation is faithful) | Message or response over a participant lifeline | Select message to inspect trace or API |
| Which states and transitions are permitted? | State-machine diagram | Event/guard/action transition; distinguish reachable from hypothetical | Explore one path, guard, invariant or counterexample |
| What actually happened in one run or onboarding attempt? | Event trace/journey | Next **recorded** event only, not a causal or permitted transition | Select event to inspect raw record; compare another run |
| Where do failures cluster? | Rate chart + linked exact-record table | No arrow needed | Filter by cohort and inspect denominator/record |

If the problem is a wiki handoff event, use an observed trace, not a C4 diagram. A proposed recovery is a separate hypothetical branch. Do not call a hand-drawn state path a formal verification result. For formal claims, record the exact model, properties, checker version, assumptions, run result, and counterexample trace. An unrun checker is **not run**.

C4 is notation-independent, but its official notation guidance asks for diagram type and scope, element types, and directed, labelled relationships. Its four main structural levels are context, container, component, and code; dynamic and deployment diagrams also exist. Use only the level that adds value to the engineering question. [Official C4 diagram types](https://c4model.com/diagrams) · [Official C4 notation](https://c4model.com/diagrams/notation).

[OMG UML 2.5.1](https://www.omg.org/spec/UML/2.5.1/About-UML) lists sequence, state, and activity constructs. [OMG Precise Semantics of UML State Machines](https://www.omg.org/spec/PSSM/About-PSSM/) defines execution semantics for a subset. A drawing styled like a state machine does not itself demonstrate compliance with that specification.

For formal-model evidence, [Lamport's TLA+ overview](https://lamport.azurewebsites.net/pubs/spec-and-verifying.pdf) describes checking a model and examining error traces. A trace-to-source interaction is useful for developers, but it does not replace a checker run or implementation tests.

Gregor Hohpe (*The Software Architect Elevator*, ch. 22 and 23): draw lines with a stated meaning, show uncertainty, and redraw with the people who know the system. Use a readable title and local labels; a legend explains a formal notation when needed but must not carry the entire story.

## Line grammar: one meaning per line style

Before drawing, write the `lines:` field of the view spec: what a solid line means and what a dashed line means
in this diagram. Give dashed **one** meaning or none. Diagram skills often reuse dashed for several things at once
(optional, passive, return, async, or a line passing behind a box); if a neighbour draws the diagram, tell it the
one meaning you chose. Label every line in place with its verb (calls, publishes, reads, owns). A legend may name
the semantic kinds of elements; it never replaces a line label.
