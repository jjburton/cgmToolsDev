# Feature: MRS Block Name Modifier (`cgmNameModifier`)

## 🎯 Status & Overview
- **Status**: Planning (design awaiting Josh's approval; no code yet)
- **Last Updated**: 2026-12-15
- **Owners**: Josh Burton
- **Purpose**: Let an artist set one name modifier on an MRS rig block (e.g. `upper` on an arm) that carries into the names of the joints and controls the block builds, so two blocks with the same `cgmName` and side get distinct, readable names. Starts with limb; the plumbing is shared so other blocks can adopt it.

## 📋 Scope
- **In scope (phase 2)**: block attr `cgmNameModifier`; flow into limb skin/rig joints and controls through the existing name tokens; one Builder right-click popup to add/edit/remove; modifier shown in the rigBlocks scroll-list label; mirror/duplicate/blockDat carry it.
- **Out of scope**: per-`nameList`-entry modifiers (nameList already does per-joint naming); renaming already-built rig nodes in place (names update on the next skeleton/rig build); non-limb blocks (listed below as follow-up).

## 🧩 Architecture

### Existing pieces this builds on (no new token)
- Token order, `cgm/core/lib/shared_data.py:11` `l_cgmNameOrder`: `cgmDirection, cgmDirectionModifier, cgmPosition, cgmPositionModifer, cgmName, cgmNameModifier, cgmIterator, cgmTypeModifier, cgmType` (divider `_`). Read via `nameTools.returnCGMOrder()`; combined by `nameTools.returnCombinedNameFromDict` (removeDups on).
- `cgm_Meta.py:73` `l_cgmNameTags` includes `cgmNameModifier` (used by name-tag copy helpers).
- `cgmNameModifier` is **not** a block attr today. It is only stored per built node: form handles `form_N` / `form_lever` (limb.py:1407,1492,1567,1956; block_utils.py:7396,7497,7896), roll joints `roll` (limb.py:3023), bezier chains `bezierChain` (limb.py:3861; bezier_ik_block_utils.py:1071,2152,2401), pivots (block_utils.py:2450), settings (post_utils.py:165), hinge (rigShapes_utils.py:221), handle `main` (handle.py:1162), brow/eye (brow.py:1581; eye.py:2511,2535,2560).
- Reads that compare its value: bezier_ik_block_utils.py:2035-2036, rig/bezier_utils.py:342-343,366-367 (detect forward/back tangent subs).
- Precedent: a commented-out block in `block_utils.doName` (block_utils.py:621-629) once set `cgmNameModifier = camelCase(blockProfile)` on the block.
- `cgmModifier` (copied by limb.py:6490,6583 and head.py) is a different attr with no slot in `l_cgmNameOrder`; it never reaches names. Not used by this feature.

### Storage
- One `string` attr `cgmNameModifier` on the block node, one value per block. Added on demand by the popup, deleted on Remove. Blocks without the attr behave exactly as today (backward compatible, no migration).
- Register the type in `BLOCKSHARE._d_attrsTo_make` (shared_dat.py:162) and add `cgmNameModifier` to `d_uiAttrDict['name']` (shared_dat.py:121) so the Builder attr panel shows it only when present (`uiQuery_getStateAttrDict` filters by `hasAttr`). Not added to `d_defaultAttrs`, so new blocks don't get an empty attr.
- Value rules: stripped; empty means remove; letters/digits only, camelCase (no spaces or `_`) so it reads as one token.

### Flow into names
1. **Block node**: `block_utils.doName` (block_utils.py:581) already builds from the block's tags, so the block renames to e.g. `L_arm_upper_limbBlock`.
2. **Module**: `module_verify.checkAttrs` (block_utils.py:8666) and `RigBlocks.py:4960-4980` copy `getNameDict(ignore='cgmType')` to the module. With the attr on the block, the module gets `cgmNameModifier`, so `get_partName` / `d_module['partName']` (module_utils.py:70, RigBlocks.py:3623) become `L_arm_upper`. Everything named from `partName` picks it up (rigShapes_utils.py:289-445, rigFrame_utils.py `*_ikRP` etc., limb.py:7267, 8625).
   - Gap to fix: `checkAttrs` adds attrs with `lock=True` only for non-empty keys and never removes them, so an edit/remove must also update or delete `cgmNameModifier` on `moduleTarget` and re-run `doName`.
3. **Prerig handles → skin joints**: limb prerig copies `self.getNameDict(ignore=['cgmName','cgmType'])` to each handle (limb.py:2618-2682); skin joints copy the helper's name dict (`nameJoint`, limb.py:3340). Verify in phase 2 which helper `nameJoint` reads and that it carries the tag.
4. **nameList joint dicts**: `skeleton_getNameDictBase` (block_utils.py:2934) only adds `cgmDirection`/`cgmPosition`. Add the block's `cgmNameModifier` there when set (reaches limb.py:2916, 3241).
5. **Rig joints**: `skeleton_buildDuplicateChain` (block_utils.py:3183) keeps tags and sets `cgmTypeModifier`, so rig/fk/ik/blend chains inherit it.
6. **Controls**: `doCopyNameTagsFromObject(joint, ignore=[cgmType, cgmTypeModifier])` (limb.py:7034-7242) copies `cgmNameModifier`, so controls built from joints inherit it.

### Collision with per-node modifiers (the main design decision)
`cgmNameModifier` is single-valued. Nodes that store their own (`roll`, `settings`, `hinge`, pivots, `bezierChain`, form handles) would **overwrite** the block value, so two blocks differing only by modifier would again collide on those nodes (e.g. both `L_shoulder_roll_1_skin_joint`).
- **Proposal**: one lib helper in `block_utils`, `nameModifier_get(self, nodeModifier=None)`, returning `'<block>_<node>'`, the block value alone, or `nodeModifier` alone (None when neither). Each limb site that does `doStore('cgmNameModifier', x)` on a build output switches to `doStore('cgmNameModifier', BU.nameModifier_get(mBlock, x))`. Result: `L_shoulder_upper_roll_1_skin_joint`.
- **Excluded**: the bezier tangent-sub sites (bezier_ik_block_utils.py:1071,2152,2401; limb.py:3861), because bezier_ik_block_utils.py:2035 and rig/bezier_utils.py:342,366 compare the stored value. Merging there would break tangent-sub detection. Those nodes keep their own modifier unless the reads are changed to suffix matching (follow-up). Form handles also stay as they are: they live under their own block, and the block name already differs.

### Name order and examples
Order is fixed by `l_cgmNameOrder`: direction, position, name, **nameModifier**, iterator, typeModifier, type.
- Skin joint: `L_shoulder_upper_skin_joint`
- Roll joint (merged): `L_shoulder_upper_roll_1_skin_joint`
- Control from partName: `L_arm_upper_...`
- No modifier: names are unchanged from today.

### Side, mirroring, duplication
- Side still comes from the `side` enum, through `cgmDirection`. The modifier is side-agnostic, so a mirrored block keeps the same modifier (`L_arm_upper` ↔ `R_arm_upper`).
- `blockMirror_settings` (block_utils.py:4282) copies every userDefined attr except `_mask` (4330), so the attr is carried if the copy creates missing attrs on the target. Phase 2 checks this, plus `duplicate` (4011) and `blockDat_get` / `blockDat_load` (4663/5184; not on the 6931 exclusion list). Add the attr on the target where it is missing.

### Builder UI
- **Popup**: one right-click item on the single-block popup (`ui.uiScrollList_block_select`, Builder.py ~6699, beside Set Name / Edit NameList). The label is `Name Modifier: <value>` when set, `Add Name Modifier...` when absent. Wiring: `uiCallback_withUpdate(self,_mBlock,_mBlock.atBlockUtils,'nameModifier_uiPrompt')`, so the list rebuilds afterward.
- `block_utils.nameModifier_uiPrompt(self)` is modeled on `nameList_uiPrompt` (block_utils.py:8931) and `set_nameTag` (489). It opens an `mc.promptDialog` with the current value and buttons `['Set','Remove','Cancel']`. **Remove** appears only when the attr exists; Set with empty text also removes. Both go through `nameModifier_set(self, value)`, which adds, sets or deletes the attr on the block and its `moduleTarget`, then calls `self.doName()` and logs.
- Multi-select popup (Builder.py 6553-6593): no prompt per block. A possible follow-up is "Clear Name Modifier" through `uiFunc_contextBlockCall('atUtils','nameModifier_set', value=None)`.
- Attr panel: shows the field through `d_uiAttrDict['name']` when present. Edits there should also go through `nameModifier_set`, either by a custom button in the name frame (Builder.py ~9120-9190) or by accepting a plain attr set (to be decided).

### rigBlocks scroll label
- `block_utils.get_uiString` (block_utils.py:134) builds `side | position | "cgmName" | [STATE] - [Type-Profile]`. The design puts the modifier inside the name token: `L | Fr | "arm" upper | [SKEL] - [Limb-Arm]`. With no modifier the label is unchanged. The label stays display-only: `BlockScrollList.rebuild` (Builder.py:8625-8677) resolves rows by index into `_ml_scene` / `_ml_loaded`, and nothing parses it. `get_uiString` is also used by Animate.py and other Builder calls, which is acceptable because it is display-only.

## ⚙️ Implementation Details (phase 2 plan)
| File | Change |
|------|--------|
| `cgm/core/mrs/lib/shared_dat.py` | `_d_attrsTo_make['cgmNameModifier']='string'`; add to `d_uiAttrDict['name']` |
| `cgm/core/mrs/lib/block_utils.py` | `nameModifier_get`, `nameModifier_set`, `nameModifier_uiPrompt`; `skeleton_getNameDictBase` adds the tag; `get_uiString` shows it; module sync; mirror/duplicate/blockDat carry |
| `cgm/core/mrs/blocks/organic/limb.py` | per-node `cgmNameModifier` stores on build outputs go through `nameModifier_get` (roll 3023, others found in phase 2) |
| `cgm/core/mrs/lib/post_utils.py`, `rigShapes_utils.py` | settings (165) / hinge (221) stores go through `nameModifier_get` (shared, so this also affects other blocks, though harmlessly when no modifier is set) |
| `cgm/core/mrs/Builder.py` | popup item in single-block popup |
No `mClass` method additions; all new behaviour is `block_utils` functions taking the block (`self`) first. Reload: Builder Reload / module reload, no core reload needed.

### Boundary logs (debugging.md)
- `|nameModifier_set| >> block: <short> | old: <v> | new: <v> | module: <short> | name: <block name>`
- `|nameModifier_get| >> block: <short> | block: <v> | node: <v> | resolved: <v>` (debug level when called per node; one info line per build step)
- `|skeleton_getNameDictBase| >> cgmNameModifier: <v>`

## ✅ Testing & Validation (verify in Maya)
1. Limb arm, no modifier: build to rig; names identical to before.
2. Set `upper`: block and module rename; label shows `"arm" upper`; build skeleton and rig; skin, rig and roll joints and controls carry `upper`; no name collisions with a second arm with no modifier.
3. Mirror the block: mirror has `upper`, R side.
4. Duplicate, blockDat save/load: the modifier survives.
5. Remove: the attr is gone from the block and module; rebuild names match case 1.
6. Bezier limb (ikSplineBezierMode): tangent subs still detected.

## 🧱 Other blocks adopting later
- They get it automatically through module/partName and block `doName` once the attr is set, because the plumbing is shared.
- Per-block work is switching their own `cgmNameModifier` stores to `nameModifier_get`: handle.py:1162, brow.py:1581, eye.py:2511/2535/2560, block_utils.py:2450 (pivots), the head.py rig_shapes sites, and their skeleton naming if it doesn't use `skeleton_getNameDictBase` or helper tag copies.
- String-concat names built from `self.cgmName` (e.g. limb.py:1538,1667) don't get it. Audit them per block.

## 📝 Revision History
| Date | Author | Summary |
|------|--------|---------|
| 2026-12-15 | Claude (worker) | Initial design for approval |
