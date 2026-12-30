# Competing facts: how to converge

**Load when:** two sources disagree about the same thing: a contract, a branch, a ticket's scope, an environment value,
or what a previous session said. Typical signs: a handoff and the repo disagree, a plan pins a commit you cannot find
on `main`, two implementations of one capability behave differently, or you are about to "fix" something and are not
sure which side is right. **Status:** active.

**Why this exists.** In a multi-repo change, one operation (for example an invented `listWidgets` endpoint) can end up with three
versions of its contract across services: a plan pins a contract commit that never reached `main`, one service
follows the pin, another service follows the published contract, and an SDK generator follows `main` without
checking the pin.
Two agents can then make confident, opposite fixes. Each repo looks consistent from the inside, and nothing signals a
mistake. So the missing piece is a rule for which fact wins.

## 1. Snapshot first

```
git -C <repo> fetch origin            # per repo you will touch; the snapshot reads remote refs
<workspace-state-tool> show --capability <operationId> --param <name>
```
The snapshot prints each repo's branch, ahead/behind counts against `origin/main` and its upstream, uncommitted
files and stashes, then a contract row per source. Exit 1 means drift. It never changes a repo. Read the output
before you read any handoff.

## 2. Who wins: the authority order

Facts of one kind rank like this. Higher beats lower. Within one level, newer beats older.

| Fact | 1st (authority) | 2nd | 3rd | Never authoritative |
|---|---|---|---|---|
| API contract | the contract listing on `origin/main` (published, contract-first flow) | plan pin in the change plan (for example `changes/<id>/plan.yaml`) | implementation branches | chat, handoffs, memory |
| Ticket scope and acceptance criteria | live work tracker | team-docs ticket/epic copy (note its sync date) | PR description | an agent's summary |
| Code behaviour | the repo's `origin/main` | the PR's remote head | your local branch | an agent's report of a test run you did not see |
| Who owns what, how to work | repo `AGENTS.md`, `CODEOWNERS`, repo skills | team docs | team chat | memory |
| Environment (URLs, audiences, auth) | platform config on `main` | repo `appsettings*` / config | your `.env` | anything pasted |
| Thomas's preferences | `AGENTS.md`, `w-thomas` skill | omp memory | this chat | none |

Still, the table cannot rank every clash. Three tie-breakers apply everywhere:
1. **Remote beats local, merged beats unmerged.** A local branch is a draft until it is on the remote.
2. **Observed beats reported.** What you read in the repo now beats what a handoff says was true.
3. **A pin must resolve.** A plan that pins a commit is only valid if that commit is on the authority's `main`.
   Check with `git -C <repo> merge-base --is-ancestor <pin> origin/main`. If the check fails,
   you have a decision, not a fix.

## 3. Converge in five steps

1. **Snapshot** (§1). Write down the repo states.
2. **Name the fact and its authority** (§2). One fact at a time: "`filter` on `listWidgets`".
3. **Build the matrix.** One row per source: value, ref (commit or file:line), date, label (observed/reported).
4. **Decide.**
   - The authority answers, and the plan and acceptance criteria agree with it: align everything downstream. That is a
     fix; go ahead.
   - The authority disagrees with the plan or the acceptance criteria: **stop.** That is a decision for Thomas or the
     contract owner. Write the options. Example: (a) merge the pin into the contract listing, (b) re-pin the plan to `main`.
     Give each option's for and against and which repos move.
   - The authority is unreachable (for example an issue tracker unreachable from the agent): label the copy `reported`, give its sync date, and say so.
5. **Converge in order, with checkpoints.** Authority first, then the plan pin, then implementations, then
   regenerate (for example the SDK generator script). Before each repo changes, make a backup branch:
   `git branch backup/<ticket>-$(date +%Y%m%d-%H%M)`. Record one line per repo afterwards (commit refs) in the
   change's `progress.md` or the session ledger.

## 4. Roll back or roll forward

| Situation | Roll back | Roll forward |
|---|---|---|
| Local commits, never pushed | `git reset --keep backup/<name>` or `<branch>@{1}` from the reflog | a new commit |
| Uncommitted edits | `git stash push -u -m "<why>"`; never `checkout .` or `stash drop` | none |
| Pushed, only your commits | avoid; if needed, back up first, then `git push --force-with-lease` | `git revert` or a new commit |
| Pushed, a teammate's commits | never rewrite | ask the owner; a new commit or a PR to their branch |
| Lost a commit | `git reflog`, then `git branch rescue <sha>` | none |
| Trying something | `git worktree add ../wt-<name> <ref>`; delete it to roll back | cherry-pick from the worktree |

## 5. Make drift visible before it bites

- **Fetch every branch.** A clone that fetches only `main` cannot show a PR branch moving. Check the fetch
  config with `git config --get-all remote.origin.fetch`. If it shows only `main`, add the branch you work on
  with `git config --add remote.origin.fetch '+refs/heads/<branch>:refs/remotes/origin/<branch>'`.
- **Give every working branch its own upstream.** A branch created from `origin/main` tracks `main` until its
  first push: `git push -u origin <branch>`.
- **Handoffs cite refs.** Every fact in a handoff carries a source, a commit or file:line, and the date read. A fact
  without a ref is a hint, and the next session checks it first.

## 6. Agents: when to stop and ask

Stop, show the matrix and the options, and wait when:
- the authority disagrees with the plan or the acceptance criteria;
- the change rewrites a pushed branch that has someone else's commits;
- converging would change a published contract (the contract listing, platform config on `main`, a shared spec);
- you cannot reach the authority and the copies disagree.

Otherwise, converge and report: what was true, what you aligned, the commit refs, and how to roll it back.
