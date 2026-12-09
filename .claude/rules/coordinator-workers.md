# Token budget, coordinator and workers, verify-before-asking

Applies to every session. Rule 00 in [`CLAUDE.md`](../../CLAUDE.md) decides the role first (top thread = coordinator:
`coordinate` skill, then `start_session`). Delegation to subagents (models, inline budget, briefs) is Rule 0 there;
its Haiku/Sonnet/Opus tiers are authoritative, and it is what workers use inside their sessions. The coordinator uses
a subagent only for one cheap check.

## Token budget

Every tool call, test-finished notification and monitor wake-up re-sends the whole conversation, so cost grows with context size times the number of steps.

- **One session per task or PR.** When context passes about 200k tokens, write a handoff note in the branch notes (`Branches/Branch_*.md`) and continue in a fresh session instead of letting auto-compact run near the window limit. The `.claude/hooks/context_budget_warning.ps1` hook reports context size to you after tool calls from 180k on. When it fires, finish the current step, write the handoff note, and hand off to a fresh session (a worker reports to its coordinator, which starts the next worker from the note). Do not start new investigation past that point.
- **Load only what the task needs.** A thread that never opens code should not carry code-level material it does not need.
- **Batch searches.** Combine lookups into one command, or send wide searches to one Explore subagent, instead of many single `grep` or `sed -n` calls. In the main session, more than about three lookups in a row for one question means it should have gone to one subagent with the whole list of questions.
- **Use the most efficient agent for the type of task** per Rule 0. Keep the strongest model for design and root-cause work.

## Coordinator and workers

Josh's top thread is a **coordinator**: it plans, writes briefs, starts worker sessions and reads their reports. Workers do the reading and code. Maya code is not runnable from the shell, so workers do not run tests; they report which paths need "verify in Maya" and the boundary log lines ([`debugging.md`](debugging.md)) that prove the new code ran.

- **Which thread is the coordinator.** A thread Josh starts, or pastes a brief into, is the coordinator, even if it opens in a worktree on the target branch and the brief reads like a worker's task list. Only a session started by `start_session` with a brief is a worker. The coordinator's first move on a real task is to start the worker session. It does not read docs or source first. Like Rule 0, this overrides any default against starting sessions.
- Load the `coordinate` skill before writing the first brief.
- **Fresh worker per phase.** When a new batch of work arrives (for example a fix list after a Maya check), start a fresh worker with a self-contained brief, cut from the previous worker's branch tip. Do not send it to the worker that just finished a long phase: that worker is near its context limit and will spend its turn on a handoff note. Send follow-ups to an existing worker only for small corrections inside its current phase.
- **A coordinator compacts instead of handing off.** When the context warning fires in a coordinator thread, it makes sure the current state is in the branch notes (worker session ids, branches and commits, Josh's open decisions, what Josh's Maya checkout has out). Then it asks Josh to run `/compact` with a one-line focus naming those, and keeps coordinating. The `compact-coordinate` skill does these steps and prints the line. Workers still hand off to a fresh worker, because compaction loses debugging detail.
- **Coordinators read narrowly.** Read branch-note sections by their heading range, never "from heading to end of file".
- **cgmToolsPy3 is one shared checkout.** Worker worktrees only isolate cgmToolsDev; `D:\Repos\cgmToolsPy3` is a single checkout. At most one worker edits cgmToolsPy3 at a time, and the coordinator's brief names which worker owns cgmToolsPy3 edits. Other workers stay read-only there (or wait).
- Workers report about 15 lines: status (commit), files changed, paths needing "verify in Maya", boundary log lines that prove new code ran, open questions. Details go to the branch notes.

## Before asking Josh to check something

Josh runs Maya off `D:\Repos\cgmToolsPy3` (the ship tree), not a worktree. Work on another branch, or uncommitted in a worktree, is not there until it is in that checkout. Before asking Josh to look at or test anything in Maya:

1. Check that checkout: `git -C D:\Repos\cgmToolsPy3 branch --show-current`, and `git -C D:\Repos\cgmToolsPy3 merge-base --is-ancestor <commit> HEAD` for every commit Josh needs to see (or confirm the uncommitted edits are present in its working tree).
2. If a commit or edit is missing, do not send Josh to check. Ask to merge it in (fast-forward when possible), or ask which branch to check out. Never switch the branch or discard changes without Josh's word.
3. In the request, name the branch and commit the checkout is on, what Josh should see, which reload step is needed (per [`reload.md`](reload.md): tool Reload Dependencies, or full `import cgm.core as CGM; CGM._reload()` after `mClass` edits), and the log lines that prove the new code ran.
4. When Josh pastes Script Editor output, check for those lines first. If they are missing, the new code did not run (stale session, see [`debugging.md`](debugging.md)): say so before diagnosing anything.
