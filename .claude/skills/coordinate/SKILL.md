---
name: coordinate
description: Load FIRST, before any exploring, designing or subagent launch, on the first message of any real task (edit code/docs/rules, or more than ~2 lookups) in a top-level thread Josh started; that thread is the coordinator whether or not it feels like one. Covers starting worker sessions, briefs, reading reports, checking claims. Not for workers started via start_session.
---

# Coordinating workers

Josh's top thread is a **coordinator**: one light manager per real issue, not several main threads on it. The role test and the override are in `.claude/rules/coordinator-workers.md`; this is the procedure. Rule 0 in `CLAUDE.md` still governs subagent delegation and model tiers.

- **The coordinator** plans, writes briefs, starts worker sessions, reads their reports, decides, and talks to Josh. It does not read source files, run searches, or review full diffs. It checks a claim cheaply: `git diff --stat`, or one targeted grep. It aims to stay under about 120k tokens of context.
- **Workers do the work.** A task that ends in a branch or PR gets its own session and worktree: Opus for root-cause work and design (deep MRS/rig, meta graph, DynSim), Sonnet otherwise. Josh has asked for this as a standing request. Where the app wants a click first, propose the session as a card. Inside a worker, searches and digests still go to subagents per Rule 0. Deep debugging belongs to one Opus worker that owns it end to end, not to the coordinator.
- **cgmToolsPy3 is one shared checkout.** Worktrees isolate only cgmToolsDev. At most one worker edits `D:\Repos\cgmToolsPy3` at a time; the brief names which worker owns those edits.
- **Briefs** name the task, the files or area, the branch notes (`Branches/Branch_*.md` in cgmToolsDev, per `Guides/NewBranch_Guide.md`), which worker owns cgmToolsPy3 edits, and what done looks like. They tell the worker to read `.claude/rules/` first and return the reuse list from `reuse-and-placement.md`. Docs commit to cgmToolsDev main.
- **Reports have a fixed shape, about 15 lines:** status (with commit), files changed, paths needing "verify in Maya", the boundary log lines that prove the new code ran (per `debugging.md`), open questions. Details go to the branch notes, not to the chat. Maya code is not runnable from the shell, so there is no test summary.
- **Trade-offs.** Every thread pays the full startup context on every call, so a worker that only runs one command belongs in a subagent, not a session. Each worker report wakes the coordinator and re-sends its whole context, so the coordinator keeps that context small and does not ask for long reports.
- The context warning hook gets no thread role, so coordinator and worker share the 180k threshold. The coordinator's own 120k aim is a habit, not a hook.
- **A new batch of work gets a fresh worker**, cut from the previous worker's branch tip, with a self-contained brief. Follow-ups to an existing worker are only for small corrections inside its current phase.
- **Before asking Josh to check anything in Maya,** follow "Before asking Josh to check something" in `.claude/rules/coordinator-workers.md` (verify `D:\Repos\cgmToolsPy3` has the commit, name the reload step and proof log lines).
