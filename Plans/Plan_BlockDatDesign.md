# Plan: blockDat, complete design

**Status**: Draft for Josh's review, 2026-12-29. Nothing implemented; the design is not proven in Maya yet.
Second version. The first added a separate snapshot format, attr and module. Josh pointed out that `MRSDat` already does most of that, so
this one builds on it.
Evidence: [Plan_BlockDatInventory.md](Plan_BlockDatInventory.md) (shared code) and
[Plan_BlockDatInventory_Types.md](Plan_BlockDatInventory_Types.md) (each block type).
**[V]** marks a choice the Maya validation can still change. `BU` = `mrs/lib/block_utils.py`, `MD` = `mrs/MRSDat.py`.

Scope: every live block type; blockDat, blockConfig and shapeDat with their UIs; and the data stored on blocks in the scene.

## Goal

Rebuild any block from its saved data and get back what the artist authored, wherever a block is saved, loaded, duplicated, rebuilt or
mirrored. Where something cannot be restored, say so by name.

## In brief

`MRSDat` becomes the only blockDat format and the only save and load code. It gains five things:

1. A **key** for every handle, taken from the block's wiring, so matching no longer depends on names or list order.
2. The **handles and data it misses today**, which each block module lists for itself.
3. A **data version**.
4. A **report** of what was applied, skipped or different.
5. **Every caller.** Duplicate, rebuild and the data on the block move onto it, and the older `BU` copy is retired.

## 1. What is reused

| Existing | Role in the design |
|---|---|
| `MD.blockDat_get`, `blockDat_getControlDat` | The one save. Already block-relative, with grouped `settings`, `datLists`, profiles, `baseDat` |
| `MD.blockDat_load`, `blockDat_load_state` | The one load |
| `MD.blockDat_createBlock` | Makes a block from data. Duplicate uses it too |
| `MD.shapeDat_get`, `shapeDat_set`, `shapes_get`, `shapes_set` | Loft and pivot shapes, for more block types |
| `BlockDat`, `BlockConfig`, `ShapeDat`, `CGMDAT.data` | Classes, file reading and writing, folders |
| `MRSDat.ui` and its three windows | Improved in place |
| `blockDat` attr on the block | Stays. Holds the `MRSDat` layout from now on |
| `BU.controls_get` | Still collects the common handles, order unchanged |
| `BU.blockDat_matchHandlesByNames` | Matches old data that has no keys |
| `blockDuplicate_post` hook | Pattern for block-specific data such as added geo |

**New code:** key lookup, one optional function per block module, a reader for the old scene layout, and the report. All of it goes in `MRSDat`
or next to the function it extends. No new module, file type or attr.

**Retired once nothing calls them:** `BU.blockDat_get`, `blockDat_load`, `blockDat_load_state`, `blockDat_getControlDat`, and the unused
copies `duplicate2`, `blockDat_load_prefactor`, `blockDat_loadBAK`. Check shelves and string-based calls first.

## 2. Changes to the data

Added to today's `MRSDat` dict. Existing fields keep their names and meaning.

| Field | Where | Content |
|---|---|---|
| `datVersion` | Top level | Missing means data from before this work. `version` is already taken by the block's own version |
| `keys` | `define`, `form`, `prerig`, beside `positions` and `names` | One key per handle |
| `attrs` | Same place | Authored attrs on the handle, such as `param` |
| `shapes` | Same place | Curve points, for handles that `shape` does not cover |
| `extras` | Top level | Block-specific data from a hook, such as added geo |

Handles missed today are added **after** the existing ones, so existing entries keep their positions in the lists. **[V]**: confirm an older
version can still load such a file.

Fixed in place:

- Joint helper offsets are looked up with the same key type they are saved with, and `orientHelpers` stores orient data.
- Loft rotate and scale are always saved, not only when their sum or product looks edited.
- Loading a file onto an existing block applies `datLists` before form is built. Only creating a block does that today.
- Name root is set through `nameRoot_set`, as the scene loader does.
- Relative values are computed from matrices, so saving no longer moves the block. Brow locks its transform at prerig, so moving it may fail.

## 3. Handle keys

| Key | Found through |
|---|---|
| `define.<tag>` | `handleTag` |
| `form.lever`, `form.start`, `form.mid.0`, `form.end` | `formHandles` |
| `form.pivot.<link name>` | Pivot helper links |
| `prerig.<place>`, `prerig.settings`, `prerig.cog`, `prerig.jointHelper.<place>` | Prerig lists and links |

- Start and end are named, so a count change keeps them matched. Mids match by number when counts agree; otherwise they keep the build
  default and are reported.
- Pivots use the link name. On limb, the ball and centre pivots share the `cgmName` `ball`.
- Keys are worked out from wiring when needed, not stamped on nodes.
- Three builds need new links, because nothing identifies these handles uniquely: muzzle lip and feature anchors, eye full-lid anchors, brow
  temple anchors. Older scenes fall back to order, and the report says so.
- Muzzle define keys use `defineSubHandles`, because its form step overwrites `defineHandles`.
- The block itself is never one of its own handles. Today handle, head and eye can return it.

**Matching order when loading:** keys; then names; then list position if counts are equal. Anything left is reported.

## 4. What each block module adds

One optional module function, called the way `blockDuplicate_post` is:

```python
def blockDat_controls(self):
    """Authored handles controls_get does not return: {key: mObj}"""
```

| Type | Adds |
|---|---|
| limb | Tilt, spin and ball pivots; proxy helper |
| segment | Pivot helpers, IK mid helpers |
| head | Neck orient helper, IK mid helpers |
| eye | Pupil and iris helpers, iris position helper, lid anchors |
| muzzle | Real define handles, joint helpers, tongue, teeth, mouthMove, anchors |
| brow | Temple anchors |
| master | controlVis and controlSettings helpers |
| handle, eyeMain | No extra handles found |

Two more needs, declared per module:

- **Set again after building:** limb `jointRadius` after form, eye `lidJointDepth` after prerig.
- **Added geo:** handle has `blockDuplicate_post` already. Rebuild must call it too. Head and muzzle need their own.

These are module functions, not `mClass` methods. `controls_get` itself is left alone, because mirror and old data depend on its order.

## 5. One path for every feature

| Feature | Today | Design |
|---|---|---|
| Save, load file | `MD` | `MD` |
| Save, load on block | `BU` layout and loader | `MD` layout and loader |
| Duplicate | `BU` | `MD.blockDat_get`, rename the data, `blockDat_createBlock` |
| Rebuild | `BU` | Same, on the live block's data |
| Shape data | `MD.shapeDat_*` | Same functions |
| Mirror | `BU.controls_mirror`, pairs by index | Keeps its maths, takes its pairs from keys **[V]** |

**Load order:** identity and settings, lists, define, form, prerig, settings to set again, extras, then check. Handle attrs such as `param` are
set before position.

**Rename** changes the data before loading: `cgmName`, and `nameList` entries. Only whole name parts are replaced. Today's substring replace
would turn `forearm` into `foreleg` when `arm` becomes `leg`.

**Load at origin or in place:** `MRSDat` builds at the origin and then moves the block. Kept, unless validation shows it fails. Brow is the
likely problem, because it is locked by the time it would be moved. **[V]**

**Failure part way:** a duplicate stays in the scene and is reported. A load or rebuild over an existing block saves that block's data first.

## 6. Report

Loading returns a result and prints one summary line, then one line per problem:

```
blockDat load | L_arm_limb | applied 41 | skipped 2 | different 1
  skipped    form.mid.1        saved 3 mids, block has 2
  different  prerig.settings   scale y: saved 1.40, now 1.00
```

This replaces the warnings both loaders collect and then drop. Loads show the cancellable Maya progress bar.

## 7. Data on the block, in the window, and on disk

| Place | Today | Design |
|---|---|---|
| On the block | `blockDat` attr, older `BU` layout, nothing shows it is out of date | Same attr, `MRSDat` layout |
| In the window | `uiDat.dat` | Same, and shows its source and unsaved changes |
| On disk | `.cgmBlockDat`, `.cgmBlockConfig`, `.cgmShapeDat` | Same |

All three then hold the same layout, so moving data between them is a plain copy. The data on the block is a restore point: duplicate, rebuild
and mirror read the live block, never this copy.

**Old data on blocks:** the two layouts are easy to tell apart, because the old one has `ud` and `MRSDat` has `settings`. A reader turns the
old layout into the new one: `ud` into `settings` and `datLists`, world values into relative ones. It is rewritten only when the artist saves.

**Old files** already use this layout. They have no keys, so they match by name, then position.

## 8. BlockConfig, ShapeDat and the windows

- **BlockConfig** stays a list of blockDats. Each entry gets an ID, and parent and mirror links use it. Today the parent is found by name, which
  can pick the wrong block. Create all blocks, link them, then load data.
- **ShapeDat** stays its own file type and its own functions. It should support every type with form handles, not four.
- **All three windows** show where data came from, preview what will match before applying, and show the report afterwards with a way to
  select the handles it names. Layout is a separate step with Josh.

Faults seen while reading:

- BlockConfig Update writes to `dat['config']`, but entries live in `dat['blockEntries']` and only those are saved. Verify in Maya.
- `ShapeDat.set` calls `dat_set`, reported as undefined. The window does not use it.

## Alternatives considered

| Alternative | Why not |
|---|---|
| New snapshot format, attr and module (first version of this plan) | Repeats what `MRSDat` does, and every existing file would need converting |
| Build on the `BU` version | World space, no shapes, no grouped settings; files would need converting |
| Keep both and fix each | Every fix is needed twice. That is how duplicate broke while files did not |
| Add missing handles to `controls_get` | Changes the order that old data and mirror depend on |
| Better name matching only | Names are what rename changes |

## What validation can still change

| Question | If it goes the other way |
|---|---|
| Do relative values restore exactly under scaled or constrained parents? | Save local values for those handles as well |
| Do handles attached to surfaces (eye, brow, muzzle) hold restored positions? | Save the surface parameter |
| Does building at the origin then moving work for every type? | Load in place |
| Is each reported loss real, and is anything else lost? | Correct the per-type lists |
| Can older versions load files with the added handles? | Say plainly that they cannot |

Finalise after limb, muzzle and either eye or brow have been validated.

## Risks

- **Older tools stop with an error on data saved to a block in the new layout.** Until this merges, test on scratch scenes or copies.
- **Bad duplicates cannot be detected.** Limbs duplicated under a new name between 2026-07-22 (`659df48`) and the fix hold wrong form poses, and
  so does anything saved from them.
- **Old data stays incomplete.** What was never saved cannot be recovered.
- **Old muzzle data** saved after form has form handles filed under define. The reader must drop that part.
- **Duplicate will restore more than before**, prerig handle scale for example, so results may look different from what artists expect.

## Implementation order

On its own `cgmToolsPy3` branch, after the validator has recorded what today's code loses:

1. `MRSDat`: keys, `datVersion`, report, and the fixes in section 2. Limb first, checked by the validator.
2. `blockDat_controls` for the other types.
3. Reader for old data on blocks, tested on real scenes.
4. Move duplicate, rebuild and block save and load over. Then mirror pairs.
5. BlockConfig links and the windows.
6. Remove the retired `BU` code.

## Decisions for Josh

| # | Question | Recommendation |
|---|---|---|
| 1 | On duplicate, rename `nameList` entries containing the old name? | Yes, whole name parts only |
| 2 | When handle counts differ, load what matches or refuse? | Load what matches and report the rest |
| 3 | Save added geo inside files? | Not at first. Carry it on duplicate, mirror and rebuild; a file load reports it missing |
| 4 | When should data be saved to the block? | When an artist asks, or just before a load or rebuild overwrites the block |
| 5 | Write new files as JSON? | Not in this work. `cgm_Dat.read` falls back to the old format only on `IOError`, so an old file would fail to load once JSON is on. That needs a fix in the shared base class first. Until then, fields where empty text matters must allow for it reading back as None |
| 6 | Can you supply real `.cgmBlockDat` files and scenes with saved blockDat? | Needed for step 3 |

Settled 2026-12-29: build on `MRSDat`; one layout; keep the `blockDat` attr and the existing file types; do the work on its own branch.
