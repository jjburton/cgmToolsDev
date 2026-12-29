# blockDat rebuild data inventory

**Status**: Shared code only. Per-type tables: [Plan_BlockDatInventory_Types.md](Plan_BlockDatInventory_Types.md), which wins where the two differ. 2026-12-29.
From code reading only, nothing run in Maya. Refs are `cgmToolsPy3` `jburton/Fall26` at `fd4df54` plus the
handle-match fix, since committed as `7e4eef1`. `BU` = `cgm/core/mrs/lib/block_utils.py`, `MD` = `cgm/core/mrs/MRSDat.py`, `M` = `blocks/organic/muzzle.py`.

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

See [Plan_BlockDatInventory_Types.md](Plan_BlockDatInventory_Types.md).

## More findings in shared code

Read directly in code by the worker:

- Scene prerig load never applies scale (`BU:5513` block, `_noScale`); the cancelling loft edit test and the int-key joint helper lookup are as
  described above.
- `controls_get` (`BU:6748`) never reads `ikMidHelpers`, `orientNeckHelper`, muzzle `jointHandles` or `defineSubHandles`.
- `duplicate` (`BU:4545`) copies datLists `numSubShapers` and `rollCount` from the source, **not `loftList` or `nameList`**. It renames entries in the
  new block's own `nameList`, which the load then overwrites with the saved one.
- `rebuild` copies every datList, but does not call `blockDuplicate_post`, the only thing that carries Handle added proxy geo. From code,
  rebuilding a Handle loses that geo. Verify in Maya.
- File create (`MD:243`) applies datLists before loading; file load onto an existing block does not.

