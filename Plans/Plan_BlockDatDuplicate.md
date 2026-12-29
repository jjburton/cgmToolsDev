# Plan: blockDat save/load and duplicate

> **Being replaced (2026-12-29).** Josh rejected landing this piecemeal. A complete design will replace this file once the
> [data inventory](Plan_BlockDatInventory.md) is finished. Do not implement from it.

**Status**: Superseded proposal, nothing implemented. Written 2026-12-29 after the limb duplicate fault (see `Branches/Branch_Fall26.md`, same date).
Line refs are `cgmToolsPy3` `jburton/Fall26` at `fd4df54` plus that uncommitted fix. From reading only, not run in Maya.

## Recommendation

Save a stable **role key** with every handle and match on that instead of node names. Put matching in one function that both
loaders call, and make rename an explicit step of duplicate. New data is additive, so existing files keep loading.

## How it works today

`block_utils.py`:

1. `duplicate` (`:4545`) prompts for a name, creates a block, takes `getBlockDat()`, writes the new name into it, stores it on
   `mDup.blockDat` (JSON string attr), then calls `blockDat_load(redefine=True)` and the optional `blockDuplicate_post` hook.
2. `blockDat_load` (`:5754`) sets `ud` attrs, sets the block's transform, rebuilds define, then per state: change state, then
   `blockDat_load_state`.
3. `blockDat_load_state` (`:5513`) pairs saved entries with live handles from `controls_get`, then makes three passes setting world
   position, world orient, local scale, loft curves and sub shapers. Three passes because handles are constrained to each other.

`MRSDat.py` has its own `blockDat_get` (`:356`), `blockDat_load` (`:494`) and `blockDat_load_state` (`:740`) for `.cgmBlockDat` files.
It zeroes the block before saving, so its data is relative to the block. The `block_utils` data is world space.

## Weaknesses found

| # | Fault | Where | Effect |
|---|-------|-------|--------|
| 1 | Handles are identified by node name, and names change on rename | `block_utils.py:5354`, `:5590` | The limb bug. The 2026-12-29 fix covers equal handle counts only |
| 2 | Renamed **and** a different handle count still loads only what matches by name | `:5590-5607` | Main handles skipped |
| 3 | Two loaders with different matching rules | `block_utils.py:5513`, `MRSDat.py:740` | A fix in one misses the other |
| 4 | Load warnings are dropped: `if d_warnings:` is False for the empty dict the caller passes | `block_utils.py:5559`, `MRSDat.py` same block | "Couldn't find" never reached the Script Editor, so this bug was silent |
| 5 | Dict keys are int in memory and str after JSON. Lofts read `str(i)`, joint helpers read `i` | `block_utils.py` load loop | From the stored attr, joint helper offsets are skipped. From an in-memory dict (`duplicate2`), lofts are skipped |
| 6 | `duplicate` renames `nameList`, then `blockDat_load` writes the saved `nameList_*` back | `:4636-4656`, ud loop in `blockDat_load` | Renamed entries appear to revert. Only visible when an entry contains the block name |
| 7 | finger/thumb `nameList` clearing tests a tuple, so it never clears | `duplicate`, `blockDat_copy` | Dead code. If it did match, `dict.remove` would raise. `blockDat_copy` also uses an undefined `_v` |
| 8 | `orientHelpers` stores the joint helper dict | `blockDat_getControlDat`, `MRSDat.py:1059` | Wrong data in saved files; the loaders read here do not use it |
| 9 | Sub shapers use the raw list index, not the matched handle | `for i,d_sub in ... _subShapers` | Wrong parent when counts differ |
| 10 | `blockDat_prerigByKey` hook has no block implementing it | `:5499`, `:5547` | Unused path; the role key replaces it |
| 11 | Unused copies: `duplicate2`, `blockDat_load_prefactor`, `blockDat_loadBAK` | `block_utils.py` | Easy to patch the wrong one. No callers found by name in `cgm/core`; check shelves and string calls before removing |

## Design

**Role key.** `controls_get` already knows why it collects each handle, so it can return a key built from the wiring, never the name:
`main.0`, `main.1`, `pivot.base`, `pivot.pivotBack`, `jointHelper.2`, `bezier.1.0`. Saved as a `keys` list next to `positions` and `names`.

**One matcher**, used by both loaders, in this order:

1. Keys, when the data has them.
2. No keys, equal count: names, then index for the rest (the current fix).
3. No keys, different count: names with saved and live block name stripped, as name root is today.
4. Anything left is reported by name in one visible warning. Never skipped silently.

**Duplicate.** Snapshot, then rename the snapshot (`cgmName`, `nameList`) once in one helper, then load. No name edits after that.

**Normalise on read.** Convert index keys to one type when data enters the loader, so attr, file and in-memory data behave alike.

## Steps (each lands and is checked alone)

1. Make warnings visible (4) and normalise index keys (5). Joint helper offsets start applying, so check prerig on limb and segment.
2. One rename helper for duplicate, `blockDat_copy` and `blockDat_createBlock` (6, 7).
3. Write `keys` on save. Loaders ignore them. No behaviour change.
4. Shared matcher in `block_utils`, called by both loaders; sub shapers use the match (1, 2, 3, 9).
5. Remove the byKey hook and unused copies, fix `orientHelpers` (8, 10, 11).

Check after each: limb with `pad`, `foot`, `ball` and no pivot; lever base; segment; handle; same name and new name; mirror; an old `.cgmBlockDat`.

## Compatibility and risk

- **Saved files**: never rewritten. Files without `keys` use steps 2-3 of the matcher. Older tool versions ignore the extra field.
- **Bad duplicates already in scenes are not repaired.** Limbs duplicated with a new name since `659df48` (2026-07-22) hold wrong form
  poses, and any blockDat saved from them stores those poses as if correct. No load change can detect that.
- **Index pairing can be wrong** when old data has the same handle count but a different layout. This was also true before `659df48`.
- **World vs block-relative data must not be mixed.** Unifying the matcher is safe; unifying the two formats is a one-way change to
  saved data and is left out of this plan.

## Decisions for Josh

1. Should a renamed duplicate also rename `nameList` entries containing the old name? The code tries to; loading appears to undo it.
2. With a different handle count, load what matches and warn (recommended), or refuse?
3. Keep two formats (scene attr in world space, file relative to block), or plan a merge later?
