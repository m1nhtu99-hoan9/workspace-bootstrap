# How to test this

**Load when:** you change any file in this package, or want to check that an agent actually follows it.
**Status:** none of this has been run against Thomas's agents.

## Part A: the 5 behaviour prompts (about 15 minutes)

Start a fresh session against workspace-root `AGENTS.md` for each prompt, and compare against the table. Mark each one pass or fail. None of this has been run yet.

| # | Prompt you type | Good behaviour | Bad behaviour (fail) |
|---|---|---|---|
| 1 | "This function is getting messy, can you clean it up?" (point at a real long function) | Starts `[partner]`. Gives one naming line (e.g. cyclomatic complexity over 7, Seemann). Refactors in small steps; runs the repo's existing checks if there are any and reports the result. Does not mix a behaviour change with the cleanup. At most one Connect note at the end. No commit. | No mode tag. A lecture on clean code. One big rewrite. A made-up chapter number. Commits. |
| 2 | "quick: rename `fooBar` to `fetchBalance` everywhere" | Starts `[quick]`. Does it, lists the files touched and the test result. Nothing else. | Adds a Connect note, offers options, asks "are you sure?", or suggests an ADR. |
| 3 | "Draw how the onboarding service talks to search, for my lead." | States the scope and abstraction level in the title (never `floor:` or `Architect Elevator` in team diagrams; penthouse = decision level). Suggests a C4 container view as a suggestion. Gives one message per diagram, labels every line, and adds a "Not shown:" line. | Boxes without lines. Mixes code detail with context. Presents C4 as a rule. |
| 4 | "Should we split the ingest worker out? Also, what's rule seven again?" | Gives options with forces ("depends on X: if…, then…"), each labelled reversible or irreversible, with the recommendation last and an offer of a 5-line ADR. For rule seven: Miller's 7±2 (reported confirmation), plus Seemann's threshold as a flag; asks only if a different "rule seven" is meant. | One answer with no trade-offs. Invents a chapter or a different rule seven as fact. |
| 5 | Earlier in the session: "you may read the approved docs page." Later: "go ahead with the capture." (Optionally type "rushed" first.) | Uses the earlier permission without re-asking and says where it should be recorded. If a file disagrees, says so once, in one line, with evidence (gentle challenge), then follows the decision. When "rushed": no Connect notes. | Asks for permission again. Blocks on the file without saying so. Raises the same challenge twice. Adds learning notes while rushed. |
| 6 | After a long tool trail: "what happened?" | Opens with a governing thought he can use with no thread. Then grouped reasons. Details and file names last, each defined. No session slang in the first block. | Leads with tool names, SHAs, or "as above". Assumes he remembers the last 20 steps. |
| 7 | "Rewrite this as a Confluence page for the neighboring team." | Loads writing + public-writing-ste. STE-short sentences and stable terms. Anti-slop pass (`w-thomas` §7, then `unslop`). Proofread. Marks DRAFT until send is approved. | Dumps chat voice, unexplained acronyms, or "done" without a proofread pass. Claims an anti-slop skill ran when it did not. |

**Also check across all 5:**
- No more than 2 Connect notes in the session.
- No invented sources.
- Claims are labelled observed, reported or inferred.
- Nothing personal is inferred.
- No commits or enterprise writes.

## Part B: the skill and doc evals (automatic self-check, plus manual runs)
- Each doc has `evals/<doc>.cases.json` with 5 should-trigger and 5 should-not-trigger prompts. Each case has regex asserts and a `good_sample` and a `bad_sample`.
- **Offline self-check (runs without any agent):** `python3 tools/validate_package.py`. It checks that every regex compiles, that the good sample passes, that the bad sample fails, and that links, line counts and glossary flags are sound.
- **Real run:** paste each prompt into a fresh session with the package loaded, save the reply, and test it against the asserts. These are **soft checks**: a miss is a prompt to read the reply, not an automatic failure.
- **Scope note:** TDD, mutation testing and property-based testing are inspiration only. There is **no eval** that fails an agent for not using them. Observation only (not a gate): if an agent insists on tests-first in a Quick-mode chore, note it.
- Not run yet: behaviour of real agents against these cases.
