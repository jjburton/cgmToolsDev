---
name: compact-coordinate
description: Compacts a coordinator thread safely. Load it when the context budget warning fires in a coordinator thread, or when Josh asks to compact the coordinator or says "compact-coordinate". It saves state to the branch notes and hands Josh one ready /compact line.
---

# Compacting the coordinator

Rule: "A coordinator compacts instead of handing off" in `.claude/rules/coordinator-workers.md`. This is the procedure.

**Limit.** Claude cannot run `/compact` itself. A `/compact` pasted inside a longer message does not run. So this skill does everything up to that point and hands Josh one line to type.

## Steps

1. **Confirm this thread is a coordinator** (per the rule: Josh started it or pasted a brief into it, not a `start_session` worker). A worker hands off to a fresh worker instead. If this is a worker, stop and say so.
2. **Gather state cheaply. No source reads.**
   - Linked workers: `list_sessions {"linked": true}`. Note id, name, branch, state.
   - Latest commits per worker branch: `git log --oneline -3 <branch>`.
   - Josh's Maya checkout: `git -C D:\Repos\cgmToolsPy3 branch --show-current`, `rev-parse --short HEAD`, and the count of `status --short` lines. Same three for the cgmToolsDev main checkout `D:\Repos\cgmToolsDev`.
   - Which worker currently owns cgmToolsPy3 edits.
   - From the conversation: Josh's settled decisions, open decisions, pending asks.
   - Open PRs (`gh pr list`), if any.
3. **Write or update a `Coordinator state: <slice> (<date>)` section** in the branch notes file (`Branches/Branch_*.md` in cgmToolsDev, per `Guides/NewBranch_Guide.md`), about 20-30 lines:
   - Workers: id, branch, base commit, task, status, and which owns cgmToolsPy3 edits.
   - Josh's settled decisions this round, and open decisions.
   - Both checkouts' state (branch, commit, dirty count).
   - Check-prep: reload step needed and the proof log lines.
   - Pending archive or cleanup, and open tickets.

   Read existing sections only by heading range, never to end of file. Docs commit to cgmToolsDev main. Commit the notes with a short message. Do not push.
4. **Print the compact line** in its own fenced code block. It starts exactly with `/compact ` and then one paragraph, under about 900 characters, naming:
   - the coordinator role reminder (start workers, read no source);
   - the slice;
   - each live worker: name, session id, branch;
   - the branch-notes file and the notes commit hash;
   - both checkouts' state;
   - the next step.

   Tell Josh to type `/compact` by hand, or click-copy the block and make sure it is sent as a command, not as an attachment. Then stop and wait.
5. **After compaction, resume.** Re-read only the new state section by heading range and keep waiting on the workers.

## Example line

```
/compact You are the coordinator: start workers, read no source. Slice: dynsim-bake. Workers: bake-fix (local_abc123, claude/bake-fix, owns cgmToolsPy3 edits), docs (local_def456, claude/bake-docs). Notes: Branches/Branch_Fall26.md "Coordinator state: dynsim-bake (2026-12-07)", commit 1a2b3c4. cgmToolsPy3: claude/bake-fix at 9f8e7d6, clean; cgmToolsDev main clean. Next: wait for bake-fix report, then ask Josh to check in Maya (Reload Dependencies).
```
