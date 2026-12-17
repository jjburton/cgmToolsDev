# Feature: MRS Known Issues & Gotchas

## 🎯 Status & Overview
- **Status**: In Progress (living log)
- **Last Updated**: 2026-11-10
- **Owners**: Josh Burton (MRS dev/TA)
- **Purpose**: A running log of MRS build behavior that looks like a bug but is by design, or that is easy to misdiagnose. Each entry gives the symptom, the real cause with file and line references, how to confirm it, and what to check first next time. The aim is to stop debugging sessions from patching build code for behavior that is actually intended.

## 📋 Scope
- **In Scope**:
  - MRS block build steps (`form`, `prerig`, `skeleton`, `rig_*`) whose output surprises people
  - Block attribute interactions that change control orientation, position, or shapes
  - A "check this first" list for common MRS misdiagnoses
- **Out of Scope**:
  - Wiring contracts: see [`Feature_MRSWiring.md`](Feature_MRSWiring.md)
  - Mesh and proxy pipeline: see [`Feature_MRSMeshCreation.md`](Feature_MRSMeshCreation.md)
  - Artist-facing manual text (use the `google-doc-capture` skill)

## 🧩 Architecture
### Entry format
Each issue uses the same sections:

| Field | Content |
|-------|---------|
| **Block / step** | Block type and build function (for example `handle` → `rig_shapes`) |
| **Symptom** | What the user sees in Maya |
| **Looks like** | The wrong diagnosis it invites |
| **Actual cause** | Code path, file:line, and the attribute that drives it |
| **Confirm** | The quickest Maya check that tells the two apart |
| **Resolution** | Attribute change, or "by design, no code change" |

## ⚙️ Implementation Details — Issue Log

### MRS-001: Handle main control rotated 180° — mirror setup, not cog/jointHelper
- **Block / step**: `handle` (`cgm/core/mrs/blocks/simple/handle.py`) → `rig_shapes`
- **Symptom**: After `rig_shapes`, the main animation control's orientation doesn't match the joint helper. Seen on a basic-shape handle (not shapers/geoOnly) with `addCog` on and `addPivot = ballRotate`. Creating a transform at the joint helper by hand and shape-parenting the form handle shape onto it gives the correct result.
- **Looks like**:
  - `rotPivotPlace = cog` creating the control at the cog helper instead of the joint helper
  - The basic-shape branch of `rig_shapes` (`shapeParent_in_place(mControl, mMainHandle.mNode, True)`) needing `snapFirst=True`
  - Wrong argument order in `doCreateAt` or `shapeParent_in_place`
  - The ballRotate pivot setup reorienting the handle

  None of these was the cause. The arguments are correct, and `pivotShapes` / `pivots_setup` never touch the main handle.
- **Actual cause**: mirror setup. `rig_dataBuffer` sets `self.b_mirrorSetup` from the block's `mirrorSetup` enum (`auto:on:off`). `auto` turns it on when the module's `mirrorDirection` is Left; `on` always turns it on (`handle.py:1486-1491`). In `rig_shapes`, once the dag is created and before the shape is parented, a mirror-enabled build rotates the control 180° on the third orientation axis, `r{d_orientation['str'][2]}` (`handle.py:1602-1608`). Right after that, `rig_controls` registers the handle with `mirrorAxis = "translateX,translateY,translateZ"` instead of the default `"translateX,rotateY,rotateZ"` (`handle.py:1801-1804`).
- **Confirm**: Check the block's `mirrorSetup` value and the module's side. If it's `on`, or `auto` on a Left block, the 180° flip is expected. Setting `mirrorSetup = off` and rebuilding gives a control that matches the joint helper (confirmed in Maya, 2026-11-10).
- **Resolution**: By design, no code change. The flip lets sided handles mirror on translate only. Set `mirrorSetup = off` on blocks that shouldn't mirror. Changes tried during debugging (control built at the joint helper in `cog` mode, `snapFirst=True` on the basic-shape shape parent) were reverted.
- **Related code facts** (for reference, unchanged):
  - `rotPivotPlace` (`handle:jointHelper:cog`) picks the dag source in `rig_shapes`. `cog` → `cogHelper.doCreateAt()`, `jointHelper` → `jointHelpers[0].doCreateAt()`, otherwise the main form handle. If `cog` is set but `addCog` or `cogHelper` is missing, the build falls through to the form handle, not the joint helper.
  - Shape parent: `CORERIG.shapeParent_in_place(obj, shapeSource, keepSource=True, replaceShapes=False, snapFirst=False)`. Leave `snapFirst` off for rig shapes, because it snaps a copy of the source to the target's whole transform first, which moves the shape. No block builder passes `snapFirst`.

## 🔧 Configuration Guide
### Check-first list for orientation complaints
1. **Mirror setup**: block `mirrorSetup` and module side (MRS-001).
2. **`rotPivotPlace`**: which helper the dag was created at, and whether the `cog` condition fell through to the form handle.
3. **Stale session**: a reload of the block module via `cgmGEN._reloadMod` before trusting a rebuild.

## ✅ Testing & Validation
- MRS-001: build a Left handle block with `mirrorSetup = auto` and confirm the main control is flipped 180° from the joint helper. Set `mirrorSetup = off`, rebuild, and confirm it matches. The `off` case is verified in Maya; the `auto`-on-Left case follows from the code (verify in Maya).

## 🧱 Dependencies & Integration
- `cgm/core/mrs/blocks/simple/handle.py`: `rig_dataBuffer`, `rig_shapes`, `rig_controls`
- `cgm/core/lib/rigging_utils.py`: `shapeParent_in_place`
- `cgm/core/mrs/lib/rigShapes_utils.py`: `rootOrCog`, `pivotShapes`
- `cgm/core/mrs/lib/block_utils.py`: `pivots_setup`

## 📚 Related Documentation
- **[Feature_MRSWiring.md](Feature_MRSWiring.md)**: MRS wiring contract
- **[Feature_MRSMeshCreation.md](Feature_MRSMeshCreation.md)**: MRS mesh pipeline
- **[Branch_Fall26.md](../Branches/Branch_Fall26.md)**: current branch timeline

## 🚀 Future Work / Ideas
- Consider a `log.info` in `rig_shapes` when the mirror flip is applied, so the flip shows up in build logs.
- Add entries as new MRS misdiagnoses come up.

## 📝 Revision History
| Date | Author | Summary |
|------|--------|---------|
| 2026-11-10 | Josh Burton / Claude | Initial doc; MRS-001 handle mirror-setup flip |
