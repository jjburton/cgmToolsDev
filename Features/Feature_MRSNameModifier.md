# Feature: MRS Block Name Modifier (`cgmNameModifier`)

## 🎯 Status & Overview
- **Status**: Implemented for limb (cgmToolsPy3 7deb6c4, jburton/Fall26) – tested in Maya 2026-12-17 (Josh: good)
- **Last Updated**: 2026-12-16
- **Owners**: Josh Burton
- **Purpose**: Let an artist set one name modifier on an MRS rig block (e.g. `upper` on an arm) so two blocks with the same `cgmName` and side get distinct, readable names. The modifier folds into the **name base** (`cgmName` value); it is never written to a node's `cgmNameModifier` slot. Starts with limb; the plumbing is shared so other blocks can adopt it.

## 📋 Scope
- **In scope (phase 2)**: block attr `cgmNameModifier`; one fold helper; fold points for module, limb prerig handles (and optionally form handles); one Builder right-click popup to add/edit/remove; scroll-list label; mirror/duplicate/blockDat carry it.
- **Out of scope**: per-`nameList`-entry modifiers; renaming built rig nodes in place (names update on next build); non-limb blocks (follow-up below).

## 🧩 Architecture

### Rule
The block's modifier joins the **name base** (`cgmName` value) of the module and of nodes built from nameList/block names. It is never written to any node's `cgmNameModifier`. Node-level modifiers (`roll`, `settings`, `hinge`, pivots, `form_N`, bezier `back`/`forward`) are untouched.
Order follows `l_cgmNameOrder` (shared_data.py:11-19): the folded value sits in the cgmName slot, so node cgmNameModifier/iterator follow it. Examples (illustrative): module partName `L_arm_upper`; settings `L_arm_upper_settings`; skin joint `L_shoulder_upper_skin_joint`; roll `L_shoulder_upper_roll_1_skin_joint`; control `L_shoulder_upper_fk_anim`. No modifier: names unchanged from today.

### Storage
- Block string attr `cgmNameModifier`, added on demand, deleted on Remove. Absent = today's behaviour (no migration). Value: stripped, camelCase letters/digits only; empty = remove.
- Create it keyable=False but **not hidden**, and add it explicitly to the blockDat `ud` keep-list (block_utils.py:6898-6913 keeps string attrs only if keyable / non-hidden / contain `_` / start with `name`) and to `blockMirror_create` (block_utils.py:4183-4197, which creates the mirror from blockProfile/buildProfile/cgmName only).
- Register in `BLOCKSHARE._d_attrsTo_make` (shared_dat.py:162) and `d_uiAttrDict['name']` (shared_dat.py:121); not in `d_defaultAttrs`.
- The block node keeps the tag in its own cgmNameModifier slot (it is the source), so block `doName` (block_utils.py:581) names it `L_arm_upper_limbBlock`. Intended.

### One helper
`block_utils.nameBase_fold(self, name)` -> `'{name}_{modifier}'` when the block has a non-empty `cgmNameModifier`, else `name` unchanged (`self` = block; no mClass methods). Every fold point calls it; nothing else concatenates.

### Fold points (limb + shared)
| Where | Today | Change |
|---|---|---|
| Module: `block_utils.py:8673` `module_verify.checkAttrs`, `RigBlocks.py:4966` | `getNameDict(ignore='cgmType')` copied to module (truthy only, `if v:` 8683) | ignore `cgmNameModifier`; module `cgmName = nameBase_fold(cgmName)`; delete a stale module `cgmNameModifier` like the cgmDirection branch (8680). `get_partName` (module_utils.py:70) / `d_module['partName']` (RigBlocks.py:3623) become `L_arm_upper` unchanged |
| Prerig handles: `limb.py:2618` | `getNameDict(ignore=['cgmName','cgmType'])`, copy loop 2683-2684 | add `cgmNameModifier` to ignore |
| Prerig handle name: `limb.py:2679` | `copy_to(nameList_i -> cgmName)` | value = `nameBase_fold(nameList_i)`; stored `nameList` stays raw |
| Skin/rig joints, controls | `nameJoint` (limb.py:3372) copies handle tags; `skeleton_buildDuplicateChain` keeps tags; controls `doCopyNameTagsFromObject(joint)` (7034-7242) | none – inherit folded cgmName |
| Form handles: `limb.py:1405,1451,1490,1565,1955`; `block_utils.py:7394,7442,7495,7895` | `copyAttrTo('cgmName')` then own `form_*` modifier | optional/cosmetic: fold (`L_arm_upper_form_1`); recommend yes |
| `skeleton_getNameDicts` (block_utils.py:2967) | nameList[i] -> cgmName | fold there too (limb doesn't call it; other blocks do) |
| `skeleton_getNameDictBase` (block_utils.py:2934) | direction/position only | none |
| Spin groups `doCopyNameTagsFromObject(mModule, ignore=['cgmName','cgmType'])` (limb.py:8783,8886,9438; rigFrame_utils.py:113,554,771) | – | SAFE: module carries no cgmNameModifier |

### Risk audit (lookups/comparisons by cgmName / partName / name strings)
| Site | Verdict | Fix |
|---|---|---|
| `limb.py:11137-11151` ball/toe IK found by `mJnt cgmName == 'ball'/'toe'` | BREAKS (`ball_upper`) | compare to `nameBase_fold(mBlock,'ball')` / `'toe'` |
| `post_utils.py:526` sibling settings attr `"{a}_{module cgmName or partNameBase}"` | SAFE with fold (would collide if modifier lived in module cgmNameModifier) | none |
| `animClip_dat.py:339-347,664-672` identity key `(cgmName,cgmType,cgmDirection)` | SAFE, improves (upper/lower distinct) | old clips won't pair to renamed controls |
| `block_utils.py:4807-4822` `blockDat_matchHandlesByNames` matches saved `p_nameBase` | BREAKS for blockDat saved before a modifier change | open: index fallback when unmatched, or re-save blockDat; `nameModifier_set` logs a warning either way |
| Mirror pairing `module_utils.py:1444-1560`, `puppet_utils.py:255-580` (L/R token swap fallback 428-490), `get_sideMirror` (block_utils.py:211) | SAFE (both sides fold identically) | none |
| `block_utils.py:8130-8139` joint `otherType` label = `shoulder_upper` | SAFE, consistent per side | verify label-based skin mirror in Maya |
| `partName`-derived persisted attrs `{partName}_vis` (RigBlocks.py:3465; read Animate.py:4801-4832), `show_*`/`snapPoint_*` (handle.py:2033-2035), MRSDat filenames (MRSDat.py:166,2472,2496) | SAFE in code; renamed on rebuild | existing poses/anim on that block re-target after rebuild |
| `block_utils.py:13615` `p_nameBase.split('_')[0]` | SAFE (first token unchanged) | none |
| Bezier tangent subs `bezier_ik_block_utils.py:2035`, `rig/bezier_utils.py:343,367` compare node cgmNameModifier `back`/`forward` | SAFE (node slots untouched; creation already ignores it at 2148/2397) | none |
| `RigBlocks.py:4941` kw `nameModifier` -> `'cgm'+k.capitalize()` = `cgmNamemodifier` | pre-existing bug, not on our path | follow-up only |

### Editing after build
Changing the modifier renames block + module immediately (`nameModifier_set` -> module sync + `doName`); built skeleton/rig keep old names until rebuilt. Open: warn (coordinator recommends) vs refuse when blockState > form.

### Side, mirroring, duplication
Side comes from the `side` enum via `cgmDirection`; the modifier is side-agnostic, so a mirror keeps it (`L_arm_upper` <-> `R_arm_upper`). `blockMirror_settings` (block_utils.py:4282) copies userDefined attrs but the mirror is created by `blockMirror_create` (see Storage), so the attr must be added explicitly there; check `duplicate` (4011) and `blockDat_get`/`blockDat_load` (4663/5184) too.

### Builder UI
- **Popup**: one single-block item (`Name Modifier: <v>` / `Add Name Modifier...`) near Set Name (Builder.py ~6699) via `uiCallback_withUpdate(self,_mBlock,_mBlock.atBlockUtils,'nameModifier_uiPrompt')`.
- **Menus (f235689)**: popup also gets `Remove Name Modifier` (shown only when set; calls `nameModifier_set(self)`, value None, no prompt). Block menu bar > Names (the `ui` class `buildMenu_block`) gets `Name Modifier | Edit` (`nameModifier_uiPrompt`) and `Name Modifier | Remove` (`nameModifier_set`), both via `uiFunc_contextBlockCall(..., contextMode="self")`: acts on the active block, or the selected scroll-list rows when context start is Selected, never children. Enabled only when the active (or first selected) block is `limb`; Remove only when it has the attr. Menu item loop gained optional `en`. Not on `ui_blockPicker` / `ui_blockEditor` menus.
- `block_utils.nameModifier_uiPrompt(self)` (pattern `nameList_uiPrompt` 8931 / `set_nameTag` 489): `mc.promptDialog` with Set/Remove/Cancel (Remove only when the attr exists). Both go through `nameModifier_set(self, value)`: validate camelCase letters/digits; empty = remove; add/set/delete attr; module sync; `doName`; log.
- Multi-select popup (Builder.py 6553-6593): no prompt; possible follow-up "Clear Name Modifier". Attr panel edits should also route through `nameModifier_set` (to be decided).

### rigBlocks scroll label
`get_uiString` (block_utils.py:134) shows `L | Fr | "arm" upper | [SKEL] - [Limb-Arm]`; no modifier = unchanged. Display-only: rows resolve by index (`BlockScrollList.rebuild`, Builder.py:8625-8677).

## ⚙️ Implementation Details (phase 2 plan)
| File | Change |
|------|--------|
| `cgm/core/mrs/lib/shared_dat.py` | `_d_attrsTo_make['cgmNameModifier']='string'`; add to `d_uiAttrDict['name']` |
| `cgm/core/mrs/lib/block_utils.py` | `nameBase_fold`, `nameModifier_set`, `nameModifier_uiPrompt`; `checkAttrs` fold; `skeleton_getNameDicts` fold; `get_uiString`; ud keep-list + `blockMirror_create`; form handle twins (optional) |
| `cgm/core/mrs/blocks/organic/limb.py` | prerig ignore + fold (2618, 2679); ball/toe compare (11137-11151); form handles (optional) |
| `cgm/core/mrs/RigBlocks.py` | module name dict at 4966 |
| `cgm/core/mrs/Builder.py` | popup item |
No `mClass` additions; reload via Builder/module reload, no core reload.

### Boundary logs (debugging.md)
- `|nameModifier_set| >> block | old | new | module cgmName | block name`
- `|checkAttrs| >> module cgmName folded: <v>`
- limb prerig `|prerig| >> handle <i> cgmName: <folded>`
- ball/toe lookup logs the compared value.

## ✅ Testing & Validation (tested in Maya 2026-12-17, Josh: good)
1. Limb arm, no modifier: build to rig; names identical to before.
2. Set `upper`: block and module rename; label shows `"arm" upper`; build; skin, roll, rig joints and controls carry `upper` in the name base; no collision with an unmodified second arm; settings attrs distinct.
3. Mirror block: mirror has `upper`, R side; mirror pairing still works.
4. Duplicate, blockDat save/load: modifier survives; handle matching by name (see risk audit).
5. Remove: attr gone from block and module; rebuild names match case 1.
6. Leg with ball/toe: IK still found. Bezier limb: tangent subs still detected.

## 🧱 Other blocks adopting later
- segment (`segment.py:2714,2733,2746` copy `getNameDict(ignore=['cgmType'])` onto joints): ignore cgmNameModifier + fold.
- head (`head.py:1349` copies all block tags): ignore + fold.
- handle (`get_baseNameDict` block_utils.py:9520, used at handle.py:1666/1853/1884): ignore + fold.
- String-concat names from `self.cgmName` (limb.py ~1538,1667): audit per block.

## ✅ Implemented (limb, 2026-12-16)
Josh's decisions: warn (not refuse) on edit after build; form handles folded; label `"arm" upper`; no blockDat name-match fallback (old blockDat breakage accepted); `doName` cgmName loop left as is; `RigBlocks.py:4941` typo left.

Deviations from the plan above:
- Helpers in `block_utils`: `nameModifier_get`, `nameBase_fold(self, name, modifier=None)` (only concatenation site), `nameModifier_set`, `nameModifier_uiPrompt`, plus `nameBase_setFromBlock(self, mHandle)` (form handles) and `prerigHandle_nameBase_set(self, mHandle, idx)` / `prerigHandles_nameBase_sync(self, ...)` (prerig handles). Handles' `cgmName` is normally a live connection (block `cgmName` / `nameList_i` -> handle). No modifier: same `copyAttrTo`/`copy_to(driven='target')` as before. With a modifier: connection broken, folded value stored. Remove restores the connection.
- `nameModifier_set` re-folds existing form and prerig handles, then `module_verify` + `doName`; on failure it rolls back to the old modifier and re-raises. Warns at state >= skeleton.
- `nameList_uiPrompt` re-syncs prerig handles when a modifier is set. Not hooked: `set_nameTag` (with a modifier, block cgmName edits don't reach form handles until the modifier is re-set), `set_nameListFromName`, `nameList_validate`.
- `skeleton_getNameDicts` also folds the default (middle-joint) cgmName, not only nameList ends.
- Mirror: `blockMirror_create` unchanged; `blockMirror_settings` masks the attr from the Pos/Neg swap and syncs it via `nameModifier_set`. blockDat: saved as a ud attr; all load paths route it through `nameModifier_set`. The "ud keep-list" at ~6898 is actually the channel-box state lists; both updated anyway.
- Limb lever joint (`mLever.cgmName`) folded.
- `switchMode` ball/toe: folded compare via the module's `rigBlock`; with no block (rig-only scene) a `ball`/`ball_*` prefix match.
- Builder popup item is gated to `blockType == 'limb'` (segment/head/handle copy block tags onto joints and would leak the modifier).
- Module fold in `checkAttrs` / `RigBlocks __verify__` is shared by all block types: any non-limb block that already carries a `cgmNameModifier` attr now folds it into the module cgmName.

Not folded (follow-ups): limb pivot helpers `ball`/`toe` (`limb.py:~2154,6082,6102`), `baseName=self.cgmName` lofts/ribbons (`~2048,2418,2775,3162`), `.rename(self.cgmName+...)` track curves (`~1538,1667,2481`); `ModuleControlFactory.py:185` rotate-order defaults by exact cgmName (cog/master/hips/shoulders) miss a folded name (minor for limbs). `ModuleShapeCaster` name checks are legacy and unreachable from MRS.

### Fix 2026-12-16 (cgmToolsPy3 f77c637)
- **Cause**: block `cgmNameModifier` was inherited by name lookup. `search_utils.get_tagInfo` -> `get_tagUp` walks DAG parents, and prerigNull/formNull sit under the block, so handles and jointHelpers picked up the block modifier. The "never on a node's own slot" rule was broken implicitly.
- **Fix**: `get_tagInfo` returns False for `cgmNameModifier` when its source ancestor is a rigBlock (`_is_rigBlock`: mClass contains `cgmRigBlock`). Other tags, and non-block ancestors (e.g. shapes from their transform), still inherit.
- **Rolls**: limb `skeleton_build` calls `nameJoint(..., mNameSource=<main helper>)`, so roll joints take the folded cgmName from the main helper. Roll jointHelpers hold a static cgmName snapshot from `create_jointHelpers`, which goes stale if the modifier was set after prerig. Roll helper node names stay stale until prerig is regenerated (open item). Rolls keep their own `roll` modifier.
- **Proof log**: `|nameJoint| helper cgmName: ... | block cgmNameModifier: ... | joint cgmNameModifier: ... | name: ...`
- **Existing skeletons**: rebuild needed. Tested in Maya 2026-12-17 (Josh: good).

## ❓ Open questions
- Hook set_nameTag / set_nameListFromName / nameList_validate to re-sync handles when a modifier is set?
- Fold limb pivot/loft/track names (see Implemented)?

## 📝 Revision History
| Date | Author | Summary |
|------|--------|---------|
| 2026-12-15 | Claude (worker) | Initial design for approval |
| 2026-12-15 | Claude (worker) | Revised: block modifier folds into name base (cgmName), node cgmNameModifier untouched; risk audit |
| 2026-12-16 | Claude (worker) | Implemented for limb; deviations listed |
