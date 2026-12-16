# Feature: cgm Naming System

## Status & Overview
- **Status**: Shipped (core + MRS wiring); section 5 implemented for limb (2026-12-16)
- **Last Updated**: 2026-12-15
- **Owners**: Josh Burton (design), Claude workers (maintenance)
- **Purpose**: One contract for how cgm names nodes: name tags on the node, one fixed token order, and how MRS blocks, modules, joints and controls feed those tags. Read before touching any `cgmName*` / `cgmDirection` / `cgmPosition` tag, block `doName`, or the Builder block label.

## Scope
- **In**: tag vocabulary and order, `doName` resolution, block -> module -> joint -> control flow, mirror/duplicate of naming attrs, Builder rigBlocks scroll label.
- **Out**: DynSim chain naming (see [`Feature_DynSimTool.md`](Feature_DynSimTool.md)); meta API inventory ([`Feature_CgmMetaAPI.md`](Feature_CgmMetaAPI.md)); scroll-list UI rules ([`Feature_CgmToolUI.md`](Feature_CgmToolUI.md)).

Paths below are under `D:\Repos\cgmToolsPy3\cgm\core\` (`core/`). Line numbers verified 2026-12-15; re-verify after edits.

## 1. Name tags and token order

### 1.1 The order (single source of truth)

`core/lib/shared_data.py:11-20` `l_cgmNameOrder`, divider `str_nameDivider = '_'` (`:21`):

| # | Tag | Typical source |
|---|-----|----------------|
| 1 | `cgmDirection` | block `side` enum (`left`/`right`); module copy |
| 2 | `cgmDirectionModifier` | rare, manual |
| 3 | `cgmPosition` | block `position` string (`front`, `rear`, `upper`, ...) |
| 4 | `cgmPositionModifer` | **sic: typo is the contract**, do not "fix" in one place only |
| 5 | `cgmName` | block `cgmName`, `nameList` entry, `nameIter` |
| 6 | `cgmNameModifier` | per-node role: `form_1`, `roll`, `forward`, `settings` |
| 7 | `cgmIterator` | numeric index, auto or explicit |
| 8 | `cgmTypeModifier` | `rig`, `deform`, `prerigMesh`, `ikBezierSub` |
| 9 | `cgmType` | `joint`, `skinJoint`, `handle`, `preHandle`, `<blockType>Block` |

**Proposed (not implemented, 2026-12-16):** a new first token `cgmNameRoot` ahead of `cgmDirection` (`Paul_L_arm_upper_settings`), set on an MRS block (normally the master) and inherited down the block hierarchy by child blocks and their rig nodes. It must be added to `l_cgmNameTags` too, and the message-`cgmName` branch of `get_objNameDict` must pop it. Inheritance rule, consumers and hardcoded builders: [`Feature_MRSNameRoot.md`](Feature_MRSNameRoot.md).

- `core/lib/nameTools.py:65` `returnCGMOrder()` returns a list copy of that tuple; `:85` `returnCGMDivider()`.
- **Only tags in this tuple reach a name.** `cgm_Meta.py:73` `l_cgmNameTags` is a separate, different list (no `cgmPositionModifer`); it drives tag copy/query only: `cgm_Meta.py:1406` `getCGMNameTags`, `:2628` objectSet duplicate. The two lists must be changed together.
- `cgmModifier` (copied in `limb.py:6490,6583`, `head.py:2403,2554,2610,2809`) is NOT in either list: it is never written by block naming and never reaches a name. Those copy loops are no-ops unless an old scene carries the attr. Do not use it; use `cgmNameModifier`.

### 1.2 Building a name

| Function (`core/lib/nameTools.py`) | Line | Role |
|---|---|---|
| `get_objNameDict(obj, ignore)` = `returnObjectGeneratedNameDict` (`:326`) | 199 | Reads each tag from the node (`SEARCH.get_tagInfo`), applies special cases (see below), returns dict |
| `returnCombinedNameFromDict(nameDict, stripInvalid, removeDups)` = `combineDict` | 156 | Walks the order; skips `false/none/ignore`; `removeDups` drops a token equal to an earlier one; joins with `_`; `stripInvalidChars` |
| `get_combinedNameDict(obj, ignore, ...)` | 196 | dict + combine in one call |
| `returnRawGeneratedName(obj, ignore, removeDups)` | 123 | same, from a node |

`get_objNameDict` special cases (`nameTools.py:199-325`): `cgmTypeModifier` dropped if the attr does not exist on the node; `cgmName` as a **message** attr follows the linked node and drops its Direction/Position; a transform **group** with no `cgmType` gets `cgmType` = `d_cgmTypes['transform']`; a **joint** returns the dict as-is; a **shape** keeps only Name/Type/TypeModifier/Iterator.

Dedup gotcha: `removeDups` makes `cgmName='arm'` + `cgmNameModifier='arm'` collapse to one `arm`.

### 1.3 How `cgmObject.doName()` resolves (py3 core)

`cgm_Meta.py:548` `doName(sceneUnique, nameChildren, fastIterate, fastName=True, **kws)`:

1. **Default path (`fastName=True`)**: `self.getNameDict()` (`:593`, = `nameTools.returnObjectGeneratedNameDict(self.mNode, **kws)`); if no `cgmName` and node is not a group and `cgmName` not in `ignore`, `cgmName` = short name with every tag value stripped, `NAMES.clean`ed (not stored on the node); `returnCombinedNameFromDict`; one `mc.rename`. **No iterator logic**: collision handling is Maya's own uniquifier. `cgmIterator` appears only if the attr is set.
2. **`fastName=False`**: `cgm_Meta.NameFactory(self).doName(...)` (`:4563`, same file; the `libOld` factory is NOT used, see commented import `:94-95`). It stores `cgmName` from the short name if missing (`:4888`), then `getFastIterator` (`:4694`) renames with `_1`, `_2`... until the name is free among siblings (cap 100) and `getIterator` (`:4794`) is the scene-wide variant. Refuses referenced nodes.
3. `nameChildren=True` renames descendents via `mObj.doName()` (fast path) or the factory.

Convention everywhere: **`mObj.doStore('cgmX', value)` for each tag, then `mObj.doName()`.** `doTagAndName(d_tags)` (`cgm_Meta.py:597`) wraps that. To inherit: `doCopyNameTagsFromObject(target, ignore=[...])` (`cgm_Meta.py:617`) copies every tag from `get_objNameDict(target, ignore)` that exists as an attr on the target, with connection support. Typical `ignore=['cgmType']` (keep Name/Direction/Position/NameModifier, set a new type) or `['cgmType','cgmTypeModifier']`. **It copies `cgmNameModifier` unless ignored**, so a derived node inherits its source's modifier by default.

Worked example (left front arm, 3rd form handle, skin joint 2; illustrative):

| Node | Tags | Name |
|---|---|---|
| block | Direction `left`, Position `front`, Name `arm`, Type `limbBlock` | `left_front_arm_limbBlock` |
| form handle | + NameModifier `form_3`, Type `blockHandle` | `left_front_arm_form_3_blockHandle` |
| prerig handle | Name from `nameList_1` = `elbow`, Type `preHandle` | `left_front_elbow_preHandle` |
| skin joint | Name `elbow`, Iterator `1`, Type `skinJoint` | `left_front_elbow_1_skinJoint` |

## 2. MRS blocks -> joints and controls

### 2.1 Block attrs and block `doName`

- Defaults on every block: `mrs/lib/shared_dat.py:36-42` `d_defaultAttrs` (`cgmName`, `cgmDirection`, `cgmPosition` strings). Per block: `side` enum, `position` string, `nameList` (stringDatList, `ATTR.datList_*`), optional `nameIter`; limb adds `nameLever`/`nameBall`/`nameToe` (`limb.py:970-972`; `nameBall`/`nameToe` have no readers in `mrs/` or `rig/` as of this date).
- `mrs/lib/block_utils.py:588` `doName(self)`: `side` enum -> `cgmDirection` (stored; cleared when `none`), `position` -> `cgmPosition`, `cgmName` from the first match of `cgmName`/`baseName`/`puppetName` **with no `break`, so the LAST existing attr wins** (`puppetName` > `baseName` > `cgmName`; harmless today because blocks carry only `cgmName`), `cgmType = blockType + 'Block'`; drops `none`/`None` values; `self.rename(combine)` (no iterator); then `moduleTarget.doName()`, `get_blockDagNodes` children `doName()`, and the form/prerig/define null plugs. A profile-derived `cgmNameModifier` is present only in a commented-out block (`:622-630`). **Intended; left as is (Josh, 2026-12-16).**
- `block_utils.py:489` `set_nameTag` (sets `cgmName`, `doName`, string-replaces the old name inside `nameList`), `:530` `set_nameIter` (sets `nameIter` only, no rename), `:8931` `nameList_uiPrompt`.

### 2.2 Block -> module -> part name

| Step | Where | Behavior |
|---|---|---|
| Block name dict | `block_utils.py:9520` `get_baseNameDict` | `getNameDict(ignore=['cgmType','cgmIterator'])` |
| Module create/verify | `RigBlocks.py:4965-4981` (module init) and `block_utils.py:8672` `module_verify.checkAttrs` | block `getNameDict(ignore='cgmType')`, `cgmName` falls back to `blockType`, `cgmDirection` from `get_side` (deleted when `center`), each non-empty tag `addAttr(lock=True)` onto the module, `mModule.doName()`. A module therefore only has name tags the block had **when verified** |
| Part name | `module_utils.py:70` `get_partName` (via `RigBlocks.py:5045` `get_partNameBase`); block twin `block_utils.py:9523` | combine of module name dict minus type, `stripInvalidChars` |
| Rig build state | `RigBlocks.py:3623` `d_module['partName']` | read as `self.d_module['partName']` by rig steps |

### 2.3 Skeleton joints

- `block_utils.py:2934` `skeleton_getNameDictBase`: Direction/Position from the block, `cgmType='joint'`.
- `:2967` `skeleton_getNameDicts`: per joint dict. Direction/Position from the **module**; `cgmName` = `iterName` kw > `nameIter` > `cgmName` > `blockType`; `cgmType` default `skinJoint`; first and last joints take `nameList[0]` / `nameList[-1]`; middle joints get `cgmIterator` 1..n (an iterator of 0 is back-filled on the previous dict). **No `cgmNameModifier` is produced.**
- `:3183` `skeleton_buildDuplicateChain`: duplicates joints; with `blockNames=True` only `cgmIterator` and `cgmName` are taken from the dicts (`:3222-3225`); `cgmTypeModifier` = `modifier` (`rig`, `fk`, ...) at `:3231`, `:3309`, `:3465`.

### 2.4 Limb (`mrs/blocks/organic/limb.py`)

| Stage | Line | Naming |
|---|---|---|
| Names | `:2299` `get_baseNameAttrs` | `nameList` attrs (+ `nameLever` first when `addLeverBase`) |
| Form handles | `:1407`, `:1492` (`form_lever`), `:1567`, `:1956` | `cgmName` copied from block, `cgmNameModifier = form_N` / `form_N_sub_M`, `cgmType=blockHandle` (twins in `block_utils.py:7396,7497,7896`) |
| Prerig handles | `:2618-2690` | `getNameDict(ignore=['cgmName','cgmType'])` from block; each handle's `cgmName` copied from `nameList` attr i (`NeedAnotherNameAttr` if short); `cgmType=preHandle`; every non-empty block tag copied; `doName` |
| Roll helpers | `:3023` | `cgmNameModifier='roll'`, `cgmIterator=ii`, via `BLOCKSHAPES.addJointHelper(d_nameTags=...)` |
| Skin joints | `:3371` `nameJoint` | helper `getNameDict()` stored on joint, `cgmType='skinJoint'`, `doName` (so a helper's `cgmNameModifier` WOULD flow to the joint) |
| Controls | `:6355-6417`, `:7034-7242` | `doCopyNameTagsFromObject(ml_fkJoints[i], ignore=['cgmType'(,'cgmTypeModifier')])`; IK/FK names inherit joint Name/Direction/Position/NameModifier |
| Spin/other groups | `:8783,8886,9438` | copy from module, `ignore=['cgmName','cgmType']` |
| partName-based roots | `rigShapes_utils.py:289,354,397,416,445`; `rigFrame_utils.py` | `doStore('cgmName', self.d_module['partName'])` (`:397` formats `'{0}_cog'`) |

### 2.5 Known string-concat exceptions (bypass the tag system)

| Site | Pattern | Note |
|---|---|---|
| `limb.py:1538` | `rename(self.cgmName + 'midHandlesTrack_crv')` | no divider, no direction/position |
| `limb.py:1667` | `rename(self.cgmName + 'mainHandlesTrack_crv')` | same |
| `bezier_ik_block_utils.py:1133-1135` | `'{0}_{1}_bezierSubTrack'.format(mMain.p_nameBase, str_nameMod)` | derived from an already-tagged name; any modifier on `mMain` is already inside `p_nameBase` |

### 2.6 Existing per-node `cgmNameModifier`

Writers (value is a per-node ROLE, never a block-wide label):

| File:line | Value |
|---|---|
| `limb.py:1407,1492,1567,1956`; `block_utils.py:7396,7497,7896` | `form_N`, `form_lever`, `form_N_sub_M` |
| `limb.py:3023` | `roll` |
| `limb.py:3861`, `bezier_ik_block_utils.py:2152,2401` | `back` / `forward` (bezier tangent subs, `str_nameMod`) |
| `bezier_ik_block_utils.py:1071` | `bezierChain` (main handle; subs copy with `cgmNameModifier` ignored) |
| `block_utils.py:2450` | per-pivot string `_str` |
| `handle.py:1162` | `main` |
| `post_utils.py:165` | `settings` |
| `rigShapes_utils.py:221` | `hinge` |
| `brow.py:1581`, `eye.py:2511,2535,2560` | handle swap names, `highlight`, `lid` |

**Readers that compare its VALUE (must keep exact `back`/`forward`)**: `bezier_ik_block_utils.py:2035` (`bezier_ik_subs_split_by_modifier`), `rig/bezier_utils.py:342-343`, `:366-367` (skips with a warning at `:373` when neither). Any change to what ends up in a bezier sub's `cgmNameModifier` breaks the tangent split.

## 3. Mirroring and duplicating naming attrs

| Function | Line | Behavior |
|---|---|---|
| `blockMirror_settings` | `block_utils.py:4282`, `_mask` `:4330` | `_mask = ['side','version','blockState','baseAim','baseAimY','cgmDirection','castVector']`: `cgmName`, `cgmPosition` and any other `ud` attr (incl. a future name attr) DO copy to the mirror; `cgmDirection`/`side` do not. `nameList` (+ `rollCount`, `numSubShapers`) is copied separately via `datList_connect` (`:4374-4377`) |
| `duplicate` | `:4011` | prompts a new name; writes `blockDat['ud']['cgmName']` (`:4082`) and clears/resets `nameList` to `nameList_0` (`:4087-4089`) |
| `blockDat_get` | `:4663` | snapshot: `baseName` + all user-defined attrs except `_l_udMask` (`:4672`); `:4757-4764` same `cgmName`/`nameList_0` reset |
| `blockDat_load` | `:5184` | writes `ud` attrs back (`cgmDirection`/`cgmPosition`/`side` handling NOT verified here) |
| UI attr exclusion | `:6931` | `cgmDirection`, `cgmPosition`, `side`, ... removed from the state-visibility attr lists (never shown as editable block attrs) |

Rule: a new block naming attr must be decided on three axes: **mirrored?** (mask), **duplicated?** (does `duplicate` reset it like `nameList`?), **in blockDat?** (automatic if user-defined).

## 4. Builder rigBlocks scroll label

- `mrs/Builder.py:8599` `BlockScrollList`; `rebuild` `:8626-8677`.
- Rows come from `BLOCKGEN.get_uiScollList_dat(showSide=1, presOnly=1)` (`mrs/lib/general_utils.py:243`), which returns the ordered block list (`_ml_scene`) and only the **indent prefix** per row (`presOnly`). Then `rebuild` appends `"[A] "` when `self.mActive == mBlock`, then `block_utils.get_uiString(mBlock)`, and `getString` (`:8651-8657`) appends ` | NAMEMATCH [i]` to duplicate labels.
- `block_utils.py:134` `get_uiString`: `side` short (`_d_scrollList_shorts`, `general_utils.py:229`: `L/R/C`), `position` short, then `"cgmName"` joined by ` - `, then `[STATE]`/`[FRAME]`, `Referenced`; items joined with ` | `, then ` - [BlockType-Profile]` (profile with the cgmName removed, camelCased). Example: `L | Fr | "arm" | [SKEL] - [Limb-Arm]`.
- **Display only.** Selection resolves by index into `_ml_scene` / `_ml_loaded` (set in `rebuild`, `Builder.py:8626-8640`); never parse the label ([`.claude/rules/meta-runtime.md`](../.claude/rules/meta-runtime.md)).
- Name UI: context menu `Builder.py:6699-6715` (`Set Name` -> `set_nameTag`, `Edit NameList` -> `nameList_uiPrompt`, `Edit Iter Name` -> `set_nameIter`); the same calls are repeated in per-block frames (`:1452-1458`, `:2918-2924`, `:9154`, ...).

## 5. Block `cgmNameModifier` (implemented for limb)

**Implemented for limb 2026-12-16.** Detail, deviations and open questions (Implemented section): [`Feature_MRSNameModifier.md`](Feature_MRSNameModifier.md).

- a string attr `cgmNameModifier` on the block, added on demand (absent by default, so existing scenes and names are unchanged), for telling two same-`cgmName` blocks apart (`"arm" upper`).
- it **folds into the name base** (`cgmName` value, e.g. `shoulder_upper`, module partName `L_arm_upper`) via one helper `block_utils.nameBase_fold(self, name)`. It is never written to any node's `cgmNameModifier`, so per-node modifiers (section 2.6: `roll`, `settings`, `form_N`, bezier `back`/`forward`) and their value-comparing readers are untouched.
- Flow: block `doName` (block keeps the tag, `L_arm_upper_limbBlock`) -> module (`checkAttrs` folds into module `cgmName`) -> `partName` -> prerig handle `cgmName` -> skin/rig joints -> controls, using the existing tag copy path in sections 1-2.
- Label: `"arm" upper` in `get_uiString`.
- Consequences to decide there: blockDat/mirror keep-lists (section 3), handle-name matching in `blockDat_matchHandlesByNames`, ball/toe `cgmName` comparisons in limb, `removeDups` collapse (1.2).

## Revision History
| Date | Author | Change |
|------|--------|--------|
| 2026-12-15 | Claude (worker) | Initial contract from limb name-modifier research |
| 2026-12-16 | Claude (worker) | Token order: proposed `cgmPrefix` first token (Feature_MRSNameRoot.md, formerly Feature_MRSNamePrefix.md) |
| 2026-12-16 | Claude (worker) | Proposed first token renamed `cgmNameRoot`, inherited down blocks (Feature_MRSNameRoot.md) |
