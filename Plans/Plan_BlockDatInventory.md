# blockDat rebuild data inventory

**Status**: Shared code only. Per-type tables: [Plan_BlockDatInventory_Types.md](Plan_BlockDatInventory_Types.md), which wins where the two differ. 2026-12-29.
From code reading only, nothing run in Maya. Refs are `cgmToolsPy3` `jburton/Fall26` at `fd4df54` plus the uncommitted
handle-match fix. `BU` = `cgm/core/mrs/lib/block_utils.py`, `MD` = `cgm/core/mrs/MRSDat.py`, `M` = `blocks/organic/muzzle.py`.

- **Authored**: the artist can set it and nothing else saved implies it.
- **Derived**: the build recomputes it from authored data and settings.
- **Over-default**: starts derived, but is unlocked, so an edit makes it authored.

## Shared core: what each path carries

| Data | Scene blockDat (`BU:5211`, `:5754`) | `.cgmBlockDat` file (`MD:356`, `:494`) |
|------|-------------------------------------|----------------------------------------|
| Space | World | Block zeroed (position, orient, `blockScale` 1) while saving, restored in `finally`; loaded the same way |
| Block attrs | All user attrs in one flat `ud`, enums as strings, messages skipped | Grouped `settings`; leftovers in `unknown`. `baseDat` saved |
| datLists | Flattened attrs inside `ud` | Explicit `datLists` (`numSubShapers`, `rollCount`, `loftList`, `nameList`, `MD:93`); written by `blockDat_createBlock`, not by `blockDat_load` |
| Name root | Applied through `nameRoot_set` | Plain attr set; no `nameRoot_set` call |
| Handle position, orient | Yes, for what `controls_get` returns | Same |
| Handle scale, define and form | Yes | Yes |
| Handle scale, prerig | Saved, **not restored** (`_noScale`) | Restored |
| Joint helper offset | Saved; restored only from an in-memory dict (int keys). From the stored attr (JSON, str keys) **not restored** | Saved with str keys, looked up with int (`MD:870`, `:903`, `:1003`): **never restored** |
| Handle orient helper | Joint helper data written under `orientHelpers` (`MD:1059` and the BU copy); loader never reads it | Same |
| Loft curve transform | Partly, see below. Restored only with str keys, so not from an in-memory dict | Yes, also in `shape` |
| Loft and sub shaper CVs | **Not saved** | Saved in `shape` for limb, segment, handle and head only (`shapeDat_get`) |
| Pivot helper curve shapes | **Not saved** | Pivot helper and `topLoft` CVs, same four types |
| Attrs on handles themselves | **Not saved** | **Not saved** |
| Links to outside nodes | Messages skipped. `duplicate` passes `blockParent` | `blockParent` by name |

A joint helper that is also in the block's `jointHelpers` msgList is a handle in its own right (`BU:6821`), so its position is
restored by that route. `controls_get(prerig=True)` also adds each handle's own `jointHelper`, so in practice position and orient
usually come back even though the offset lookup fails. The lookup bug is real but its effect is small.

## Confirmed in code

1. **Loft edits that cancel out are dropped.** `BU` `blockDat_getControlDat` saves a loft curve's rotate or translate only when the
   **sum** of xyz is non-zero, and scale only when the **product** is not 1. Rotate `(10,-10,0)` or scale `(2,.5,1)` is not saved.
   Translate is no real loss: world position is always saved and applied. A file load with `shape` also restores loft rotate and scale.
2. **Top-level `baseSize` in scene blockDat holds the block state int** (`self.getState(False)`, `BU:5211` block). `ud.baseSize` is right.
3. **Warnings vanish**: `if d_warnings:` is False for the empty dict passed in, in both loaders.
4. **`controls_get(asDict=True)` files pivot helpers under key `None`** (`addPivotHelper` passes no type). `snapShot_set` reads only
   base/define/form/prerig, so a snapshot skips the main pivot helper.
5. **Prerig load passes `overrideMode` twice**, so it also lands in `mainHandleNormalizeScale`.
6. **`create_defineHandles` always rewires `<statePlug>Handles`** (`BU:11546`), default `define`. Muzzle's `form()` calls it without
   `statePlug` (`M:3496`), so `defineHandles` then holds form handles. Brow (`:753`) and eye (`:1137`) have similar second
   calls; whether they pass `statePlug` was not checked.
7. **File loader handle matching** starts from index pairs and uses names only when the block has *more* handles than the data.
   The scene loader is name first, then index at equal counts.
8. **Five separate pose transfer paths**: scene blockDat, file blockDat, `shapeDat`, `snapShot_*`, `controls_mirror`. Each collects,
   matches or scales differently.

## Per block type

| Type | State of the dig | Main losses reported so far |
|------|------------------|-----------------------------|
| muzzle | Done, `inventory_muzzle.md` | Define handles lost once formed; joint helpers, tongue, teeth and mouthMove not reached by `controls_get`; teeth proxy geo; prerig scale |
| brow | Done, `inventory_brow.md` | Temple anchor in no list; prerig scale |
| limb, segment, handle, head, eye, eyeMain, master | Done, not merged or checked | See the dig files named in the handoff in `Branches/Branch_Fall26.md` |
| hand, doodad, example | Reported legacy or unused | hand builds a define state only |

The muzzle and brow rows are a subagent's report. Only item 6 above was re-checked against the code.

## Worker 2 additions (2026-12-29)

Read directly in code by the worker:

- Scene prerig load never applies scale (`BU:5513` block, `_noScale`); the cancelling loft edit test and the int-key joint helper lookup are as
  described above.
- `controls_get` (`BU:6748`) never reads `ikMidHelpers`, `orientNeckHelper`, muzzle `jointHandles` or `defineSubHandles`.
- `duplicate` (`BU:4545`) copies datLists `numSubShapers` and `rollCount` from the source, **not `loftList` or `nameList`**. It renames entries in the
  new block's own `nameList`, which the load then overwrites with the saved one.
- `rebuild` copies every datList, but does not call `blockDuplicate_post`, the only thing that carries Handle added proxy geo. From code,
  rebuilding a Handle loses that geo. Verify in Maya.
- File create (`MD:243`) applies datLists before loading; file load onto an existing block does not.

Reported by digs, **not yet confirmed** (verdict files listed in the handoff):

| Type | Authored data reported lost |
|------|-----------------------------|
| segment | Pivot helpers, ik mid helpers and `param`; cog and pivot CVs |
| handle | Added proxy geo (except duplicate/mirror); basic shape, pivot, cog CVs; snapPoint shape with `hasJoint` 0 |
| head | Neck orient roll, added head geo, ik mid helpers, joint helper `param` and loft curves, `loftList` past 2 entries |
| eye | Iris position with `lidBuild` none; pupil/iris size; eye surface edits; `lidJointDepth` overwritten on full lid |
| master | controlVis and controlSettings positions; rootMotionHelper CVs |
| hand | Define only. No define loss found; drivers and sub blocks are not carried by duplicate |
| eyeMain, doodad | No handles. Doodad cannot reach prerig |
| limb | Dig finished, not read yet |
