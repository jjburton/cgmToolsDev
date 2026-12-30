# Branch: jburton/Fall26_blockDat

## Quick info
**Status**: Not created yet. This is the handoff for the thread that starts it.  
**Repo**: `D:\Repos\cgmToolsPy3`, cut from `jburton/Fall26` at `e4de8e0` or later. The name is a suggestion; Josh can change it.  
**Created**: 2026-12-30  
**PR**: None

## Goal
Test what blockDat loses today, for every live block type, then work through the rework on this branch. Limb goes first.

Josh: "I don't want to piece meal the block dat rework, I want a good design. To look at the data that is necessary to rebuild each kind of
block and then validate that."

## Start here
1. The thread Josh pastes this into is the **coordinator**: load the `coordinate` skill and start workers (Rule 00 in `CLAUDE.md`).
2. Read this page, then [Plan_BlockDatDesign.md](../Plans/Plan_BlockDatDesign.md). Workers read the inventory docs when they need them.
3. Start with phase 1. No blockDat code changes until phase 2 has results.

## Where things stand (2026-12-30)

| Item | State |
|---|---|
| Design | Written, from reading code only. Not proven in Maya. Six open decisions at the end of the plan |
| Validator | `cgm/core/tests/test_MRS/blockDat_roundTrip.py` v1.5, committed by Josh as `e4de8e0`. 68 cases, nine types. **No valid results yet, and the 1.1 to 1.5 changes have not been reviewed** |
| Limb duplicate fix | Committed as `7e4eef1`. Josh confirmed it in Maya |
| `jburton/Fall26` | Clean, level with its remote, includes both commits |
| Rework code | None |

## Rules for this work
- **Do not run Maya or `mayapy` unless Josh clearly asks.** An earlier session ran `mayapy` without being asked and it crashed repeatedly on
  Josh's machine. Josh runs the validator in Maya and pastes the output.
- `D:\Repos\cgmToolsPy3` is the one checkout Josh's Maya runs from. Agree the moment with Josh before switching its branch. One worker edits it
  at a time.
- No rework code on `jburton/Fall26`.
- Build on `MRSDat`. Josh rejected a first design that invented a new format beside it.
- No new `mClass` methods. New behaviour goes in module functions.
- Until this merges, test on scratch scenes or copies. Older tools stop with an error on data saved to a block in the new layout.

## Phases

### 1. Branch and validator review (no Maya)
- [ ] Create the branch from `jburton/Fall26`, and switch to it when Josh says so
- [ ] Review the validator, mainly the recorder, compare code and non-limb cases. v1.1 was never committed, so there is no diff: review the
      whole file against [Plan_BlockDatValidator_Spec.md](../Plans/Plan_BlockDatValidator_Spec.md)
- [ ] Look for tolerances or skipped attrs that could hide a real loss
- [ ] Read the crash logs for a cause (location below). Say so if they don't show one

### 2. Validate today's code (Josh, in Maya)
Save or close the open scene first. The validator opens new scenes, and refuses to start if there are unsaved changes.

```python
import cgm.core.cgm_General as cgmGEN
import cgm.core.tests.test_MRS.blockDat_roundTrip as RT
cgmGEN._reloadMod(RT)
RT.run()                    # one limb case
RT.run(blockTypes='limb')   # every limb case
RT.run(blockTypes='all')    # everything
```

- [ ] Run one at a time, in that order, and only go wider when the last one makes sense
- [ ] Check that the first line shows the current version (`blockDat_roundTrip v1.5.12292026`, or the reviewed one). An older version means a stale session
- [ ] `reopen` must show no differences. If it does, the validator is wrong and the other results don't count
- [ ] Get limb, muzzle, and either eye or brow before treating the design as final
- [ ] Save the results as the baseline for later comparison

Last result from Josh: v1.0 stopped with `limb.pad | BUILD FAILED | RuntimeError: Message attributes have no data values`. That was a fault in
the validator's `_tag`, changed in v1.1. Not rerun since.

### 3. Correct the design
- [ ] Update the inventory and plan from the results, mainly the **[V]** items and "What validation can still change"
- [ ] Get Josh's answers to the decisions below

### 4. Rework
- [ ] Follow "Implementation order" in the plan, one step per worker, starting with `MRSDat` on limb
- [ ] After each step, Josh reruns the validator and the results are compared with the baseline

## Decisions for Josh
Details are in the plan. None of them blocks phases 1 and 2.

| Question | Recommendation |
|---|---|
| Rename matching `nameList` entries on duplicate? | Yes, whole name parts only |
| Handle counts differ on load? | Load what matches, report the rest |
| Save added geo inside files? | Not at first |
| When is data saved to the block? | When an artist asks, or just before a load or rebuild overwrites the block |
| Write new files as JSON? | Not in this work |
| Real `.cgmBlockDat` files and scenes with saved blockDat? | Needed for step 3 of the implementation |

## Things to know
- There are two blockDat implementations today: `cgm/core/mrs/lib/block_utils.py` (duplicate, rebuild, data on the block) and
  `cgm/core/mrs/MRSDat.py` (files). The plan keeps `MRSDat`.
- Limbs duplicated under a new name between 2026-07-22 (`659df48`) and the fix hold wrong form poses. Don't use them as test data.
- BlockConfig Update writes to `dat['config']`, but only `dat['blockEntries']` is saved. Seen in code, not tested.

## Links
- [Plan_BlockDatDesign.md](../Plans/Plan_BlockDatDesign.md): the design
- [Plan_BlockDatInventory.md](../Plans/Plan_BlockDatInventory.md): how the shared code saves and loads
- [Plan_BlockDatInventory_Types.md](../Plans/Plan_BlockDatInventory_Types.md): what each block type needs
- [Plan_BlockDatValidator_Spec.md](../Plans/Plan_BlockDatValidator_Spec.md): validator spec
- [Branch_Fall26.md](Branch_Fall26.md): parent branch
- Crash logs, on Josh's machine only:
  `C:\Users\BURTJ081\AppData\Local\Claude-Data\claude_pzs8sxrjxfjjc\side-session-notes\local_d3a7bbd6-ef19-44ec-ad18-de8b079e220a\blockdat_inventory\mayapy_logs\`

## Timeline

### 2026-12-30 - Handoff written
Planning finished and validator committed. Branch not created yet.
