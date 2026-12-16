# Feature: MRS Name Prefix (`cgmPrefix`)

## 🎯 Status & Overview
- **Status**: Planning (proposed, awaiting Josh's approval; no code)
- **Last Updated**: 2026-12-16
- **Owners**: Josh Burton (design), Claude workers
- **Purpose**: Let one asset hold two characters built with MRS by putting a per-character token at the very front of every rig node name: prefix `Paul` gives `Paul_L_arm_upper_settings`, `Paul_L_shoulder_upper_skin_joint`. It is separate from, and stacks with, the block name modifier ([`Feature_MRSNameModifier.md`](Feature_MRSNameModifier.md)), which is unchanged.

Code paths are under `D:\Repos\cgmToolsPy3\cgm\core\` (`core/`), read on `jburton/Fall26` @ `7deb6c4`. Line numbers are from research subagents and spot reads; re-verify before editing.

## 📋 Scope
- **In**: one new name tag at the front of `l_cgmNameOrder`; set once per character on the master block; carried to every block, module, handle, joint, control and puppet-level node of that character; Builder popup and scroll label; mirror, duplicate, blockDat.
- **Out**: two characters under ONE puppet (not supported, see Risks 1); Maya namespaces; renaming built rigs in place (names update on rebuild); changing the block name modifier.

## 1. Does something already do this? No.

| Candidate | What it actually does | Verdict |
|---|---|---|
| `l_cgmNameOrder` (`lib/shared_data.py:11`) | Starts at `cgmDirection`; no front token | Needs a new token |
| `cgm_Meta.getReferencePrefix` / `p_referencePrefix` (`cgm_Meta.py:541`, `lib/search_utils.py:880`) | Reads a node's reference namespace | Not a name token |
| Namespaces in MRS (`mrs/Scene.py:5141,6247,8103`; `removeNamespace` export option `Scene.py:2989`) | Only on file reference/import; nothing builds a puppet into a namespace; name generation ignores them | Not used for naming; a namespace gives `Paul:L_arm`, not `Paul_L_arm` |
| Puppet name (master block `cgmName` -> puppet `cgmName`, `block_utils.puppet_verify` ~8822; `RigBlocks.py:4107` puppet `doName`) | Names only the puppet network (`Paul_puppetNetwork`), the main display layer and a few string sites (`puppet_utils.py:2385,2406`) | Does not reach module, joint or control names |
| `block_utils.doName` `cgmName`/`baseName`/`puppetName` loop (`block_utils.py:~807`) | Picks the block's own name base | Not a prefix |
| `animClip` / `PoseManager` `stripPrefix` (`Animate.py:1544`, `PoseManager.py:1323`) | Strips namespaces when matching | Not a name token |
| Block name modifier (`block_utils.nameBase_fold`) | Folds into `cgmName`, so it lands after the side (`L_arm_upper`) | Wrong position; per block, not per character |
| **`SEARCH.get_tagInfo` inheritance** (`lib/search_utils.py:231-265`) | Any tag except `cgmType` that a node lacks is read from the first DAG parent that has it (`get_tagUp`) | **Existing mechanism we reuse**: a tag on a puppet-level DAG node is inherited by its descendants when they are (re)named. Not enough alone, because most rig nodes are named before they are parented |

So a new tag is needed, but once it exists the existing tag machinery (order iteration, tag copy, DAG inheritance) carries it almost everywhere without new code.

## 2. Token

**Recommended name: `cgmPrefix`**, added as the first entry of `l_cgmNameOrder`.

- It sits ahead of `cgmDirection`, so `Paul_L_arm_upper_settings`.
- Name choice: existing tokens are `cgm<Slot>` with an optional `cgm<Slot>Modifier`. A prefix is its own slot, not a modifier of `cgmName`; `cgmNamePrefix` would read as "part of the name base", which is what the modifier already is. Alternatives for Josh: `cgmNamePrefix`, `cgmCharacter`.
- Value rule: same as the modifier (stripped, letters/digits, camelCase allowed); must not be a side token (`L`, `R`, `left`, `right`, `Lf`, `Rt`, any key of `SHARED.d_sideTokenSwap` at `shared_data.py:452`) because name-token side swaps would flip it (Risks 3).
- Absent or empty = names exactly as today. No migration.

### 2.1 Order consumers (`l_cgmNameOrder`, `l_cgmNameTags`)

| Consumer | Picks up the new token? |
|---|---|
| `nameTools.returnCGMOrder` `:81`, `returnRawGeneratedName` `:141`, `returnCombinedNameFromDict` / `combineDict` `:176` (the single join point), `get_objNameDict` `:222` | Yes, iterate the tuple |
| `cgm_Meta.getNameDict` `:593`, `doName` fast path `:548`, `NameFactory` `:4563+`, `doCopyNameTagsFromObject` `:617`, `getNameAlias` `:607` | Yes, all go through the above |
| `cgm_Meta.py:73` `l_cgmNameTags` (hardcoded 8 tags) -> `getCGMNameTags` `:1401` (mirror pairing `module_utils.py:1261,1279,1456`, `puppet_utils.py:286,397,404,1928`) and `cgmObjectSet.copy` `:2628` | **No: add `cgmPrefix`.** Then mirror pairing also requires an equal prefix (safer). `cgm_Meta` edit => Josh runs `import cgm.core as CGM; CGM._reload()` |
| `get_objNameDict` shape branch and no-`cgmType` group branch (`nameTools.py:199-325`) | Drop it, as they already drop `cgmDirection`. **Leave as is** (consistent: shapes follow their transform; such groups have no side today either) |
| `get_objNameDict` message-`cgmName` branch (`nameTools.py:259-272`) | Pops `cgmDirection`/`cgmPosition` because the linked node's base name already holds them. **Must also pop `cgmPrefix`**, else `Paul_Paul_L_...` |
| `libOld/` (`autoname.py:198`, `classes/NameFactory.py:694`, `classes/ObjectFactory.py:94`) | Legacy, unreachable from MRS. Ignore |

### 2.2 Hardcoded name builders (do not iterate the order)

| Site | Today | Change |
|---|---|---|
| `block_utils.py:3055,3139,3189,8897`; `RigBlocks.py:4982` | hand-built `_nameDict` from `cgmDirection`/`cgmPosition` (nameIter / module names) | add `cgmPrefix` from the block |
| `head.py:2403,2554,2610,2809,2863`; `limb.py:6491,6584` | copy loop `('cgmName','cgmDirection','cgmModifier')` onto settings/IK nodes | add `cgmPrefix` (also helper `head._head_module_side_tags_name` ~2548) |
| `bezier_ik_block_utils.py:960` | copies `('cgmName','cgmDirection','cgmPosition')` | add `cgmPrefix` |
| `rigShapes_utils.py:289,354,397,416,445`; `rigFrame_utils.py` roots | `doStore('cgmName', d_module['partName'])` | partName stays prefix-free (2.4), so store `cgmPrefix` from the module on these nodes |
| Organic blocks `d_use['cgmDirection']=side` + `doStore` (brow, eye, muzzle, head, limb) | build tags by hand | add `cgmPrefix` where they also set direction; audit per block |
| Puppet-level hard renames: master null `rename('master')` (`RigBlocks.py:~4170`); groups rig/deform/noTransform/geo/skeleton/parts/worldSpaceObjects/puppetSpaceObjects/spacePivots (`puppet_utils.py:~860,890,1107`); `animSet` (`~1018`); `control` display layer (`~789-798`) | literal names, collide across two puppets today | prefix them when the puppet has `cgmPrefix` (tag + `doName` where the node has tags, else `'{0}_{1}'` via one helper) |
| `puppet_utils.py:2385,2406` unified geo, `general_utils.py:241` `_eyeLook` | built from puppet/parent `cgmName` | carry the prefix (tag or helper) |
| `Animate.py:6369`, `Builder.py:960,2644`, `ModuleShapeCaster.py:1476,1643` | label/name parts from direction+position+name | UI labels: add only where shown to artists; ModuleShapeCaster is legacy |
| `block_utils.py:8339` `get_combinedNameDict(_name,['cgmDirection','cgmType'])` (joint `otherType` label) | would now include the prefix | add `cgmPrefix` to that ignore list so skin-mirror labels stay character-agnostic |

## 3. Scope: one prefix per character, owned by the master block

**Recommended: the master (root) block owns it; every block under it carries a synced copy.**

- Why not per block: a prefix is a per-character value; per-block entry invites typos and half-prefixed rigs.
- Why not puppet-only: the puppet is created from the master block at rig time; blocks, form/prerig handles and the skeleton are named before that.
- Why a synced copy on each block instead of reading the root at every fold point: once each block carries `cgmPrefix` as an ordinary tag, the **existing tag copies** carry it everywhere: block `getNameDict` -> module (`module_verify.checkAttrs` `block_utils.py:8672`, `RigBlocks.py:4965` copy every truthy tag), prerig handles (copy every non-empty block tag, `limb.py:2618-2690`), skin joints (`nameJoint` copies the helper dict, `limb.py:3371`), rig/FK/IK chains (`skeleton_buildDuplicateChain` keeps tags), controls (`doCopyNameTagsFromObject(joint, ignore=['cgmType'...])`). Only section 2.2 needs edits.

### 3.1 Storage
- Master block: string attr `cgmPrefix`, added on demand (keyable=False, not hidden), deleted on Remove. Register in `BLOCKSHARE._d_attrsTo_make` and `d_uiAttrDict['name']` (`mrs/lib/shared_dat.py:162,121`) like the modifier; not in `d_defaultAttrs`.
- Every descendant block (`getBlockChildrenAll`, `RigBlocks.py:545`) and each block's module: same attr, value copied (stored, not a live connection, so blockDat load and attr writes keep working).
- Puppet network and puppet master null: `cgmPrefix` stored too, so puppet-level nodes and anything later (re)named under the master null inherit it through `get_tagInfo` (section 1).

### 3.2 One set of helpers (`mrs/lib/block_utils.py`, functions not mClass methods)
- `namePrefix_get(self)` -> the root's value: `self` if master, else `self.p_blockRoot` (`RigBlocks.py:471/495`); `''` when none.
- `namePrefix_set(self, value)` (master only; from a child it targets the root): validate (2), set/delete on the root, then `namePrefix_sync(root)`; warn at blockState >= skeleton (built rig keeps old names until rebuilt), like `nameModifier_set`.
- `namePrefix_sync(self)`: walk root + `getBlockChildrenAll`; store or delete `cgmPrefix` on each block and its `moduleTarget`; puppet network + master null when present; `doName` each block (which renames module and handles). Progress bar per block ([`ui-progress.md`](../.claude/rules/ui-progress.md)).
- `namePrefix_uiPrompt(self)`: prompt Set/Remove/Cancel, pattern `nameModifier_uiPrompt`.
- **Self-heal**: block `doName` and `module_verify` reconcile the block's copy from `namePrefix_get` before naming, so reparenting a block under another master, duplicating, or loading blockDat cannot leave a stale prefix. Also hook the block-parent setter path if it does not end in `doName`.

### 3.3 Flow (example `Paul`, arm block with modifier `upper`)
| Node | Name |
|---|---|
| master block / puppet network | `Paul_<master cgmName>_masterBlock` / `Paul_<name>_puppetNetwork` (removeDups collapses `Paul_Paul` if the master cgmName is also `Paul`) |
| arm block | `Paul_L_arm_upper_limbBlock` |
| module | `Paul_L_arm_upper_part`; **partName stays `L_arm_upper`** (2.4) |
| form / prerig handles | `Paul_L_arm_upper_form_1_blockHandle`, `Paul_L_shoulder_upper_preHandle` |
| skin / rig joints | `Paul_L_shoulder_upper_skin_joint`, `Paul_L_shoulder_upper_roll_1_skin_joint` |
| controls / settings | `Paul_L_shoulder_upper_fk_anim`, `Paul_L_arm_upper_settings` |
| puppet groups | `Paul_rig_grp`, `Paul_master`, `Paul_animSet` |

The modifier is untouched: it stays folded in `cgmName`; the prefix is a separate slot in front.

### 3.4 partName excludes the prefix (decision to approve)
`module_utils.get_partName` (`:70`) and block twin (`block_utils.py:9743`) add `cgmPrefix` to their ignore list. Reasons: (a) nodes that take `cgmName = partName` (2.2) would otherwise get `Paul_Paul_L_arm_...` once they also carry the tag; (b) puppet settings attrs `{partName}_vis` (`RigBlocks.py:3465`), `show_*`/`snapPoint_*` (`handle.py:2033-2035`), sibling settings attrs (`post_utils.py:526`) live on that character's own puppet, so they don't collide, and keeping them prefix-free keeps animation and MRSDat portable between characters. Cost: ShapeDat file names from partName (`MRSDat.py:2496`) collide in one folder; use the block `p_nameBase` (prefixed) there instead.

### 3.5 Mirror, duplicate, blockDat
- **Mirror**: the mirror block is under the same root, so sync gives it the same prefix. Mask `cgmPrefix` from `blockMirror_settings` copying (`block_utils.py:4282`); sync owns it.
- **Duplicate** (`block_utils.py:4011`): the copy is reconciled from its root on `doName`. Duplicating a whole master tree for a second character then `namePrefix_set('Bob')` on the new master is the intended workflow.
- **blockDat**: master saves `cgmPrefix` as a ud attr; child blocks' saved copies are ignored on load (root wins via self-heal). `blockDat_matchHandlesByNames` (`block_utils.py:4807-4822` / `5006-5025`): **strip the saved and current prefix before comparing**, so Paul's blockDat loads onto Bob. (Unlike the modifier, where no fallback was accepted, this is the core two-character workflow.)

### 3.6 Builder UI
- Popup: `Name Prefix: <v>` / `Add Name Prefix...` near Set Name (`Builder.py ~6699`), on any block; it always edits the root's value, and the prompt says which master it changes.
- Scroll label (`block_utils.get_uiString` `:134`): show it on the master row only (`Paul | C | "char" | ... - [Master]`), not on every child, to keep rows short. Open question.

## 4. Risks

1. **Two characters under ONE puppet is not supported** and a prefix does not fix it: `module_utils.mirror_get` fallback (`:1249-1296`) matches by tags across all puppet modules and raises on >1 match; `mirrorIndex` counters are per puppet (`puppet_utils.py:255-590, 661-688`); one master control / cog / root; one animSet / display layer; `{partName}_vis` and sibling settings attrs collide. Doc and the prompt state: one master block per character.
2. **Puppet-level hard renames** (2.2) collide across two puppets today (Maya appends `1`); fixing them changes names of existing rigs' groups on rebuild (`master` -> `Paul_master` only when a prefix is set; unprefixed rigs unchanged).
3. **Name-token parsers**: `puppet_utils.py:428-449` `find_mirror_name` checks `parts[0] in ['L','R']` (falls to a token scan that still works); `block_utils.py:13835` `p_nameBase.split('_')[0]` handleTag fallback would return `Paul` for every handle. Fix both to strip the prefix first. `animClip_dat._swap_side_name` (`:639-651`) swaps side tokens anywhere: safe unless the prefix is a side token (blocked by validation).
4. **Saved data keyed by node name**: PoseManager / Animate pose lookups by long name (`Animate.py:1684-1698`, `PoseManager.py:1209-1223`) and old animClips won't resolve after a prefix is added to an existing rig. Same class of break as the modifier; accepted on rebuild.
5. **animClip identity key** `(cgmName, cgmType, cgmDirection)` (`animClip_dat.py:339-347, 661-672`) ignores the prefix: a clip captured across both characters pairs ambiguously. Within one puppet context it is fine. Open question whether to add the prefix to the key (breaks old clip pairing).
6. **`l_cgmNameOrder` is shared by all cgm naming** (non-MRS tools too). Adding a first token is a one-way door in the sense that any saved data holding generated names will see the token once a node has the tag; nodes without the attr are unchanged. The DAG inheritance (section 1) means a non-MRS node parented under a prefixed master null and then renamed picks up the prefix: intended, but worth knowing.
7. **Export**: `scene_export_utils.py:14-69` makes one rig FBX name per asset; two characters in one scene need per-character export names. Root joint lookup is per puppet (`puppet_utils.py:925-983`), so no single-root assumption. `Scene.py` / `bakeAndPrep` bodies not audited.

## ⚙️ Implementation outline (after approval)
| File | Change |
|---|---|
| `lib/shared_data.py:11` | `cgmPrefix` first in `l_cgmNameOrder` |
| `cgm_Meta.py:73` | `cgmPrefix` in `l_cgmNameTags` (core reload) |
| `lib/nameTools.py:259-272` | pop `cgmPrefix` in message-`cgmName` branch |
| `mrs/lib/shared_dat.py` | `_d_attrsTo_make`, `d_uiAttrDict['name']` |
| `mrs/lib/block_utils.py` | `namePrefix_get/_set/_sync/_uiPrompt`; self-heal in `doName` / `module_verify`; `_nameDict` sites; `get_partName` ignore; `blockDat_matchHandlesByNames` strip; `:8339` ignore; `:13835` strip; mirror mask; `get_uiString` |
| `mrs/lib/module_utils.py:70` | `get_partName` ignore `cgmPrefix` |
| `mrs/lib/puppet_utils.py` | hard renames prefixed; `find_mirror_name` strip |
| `mrs/RigBlocks.py` | `:4170` master null, `:4982` dict, puppet verify carries `cgmPrefix` |
| `mrs/lib/rigShapes_utils.py`, `rigFrame_utils.py`, `head.py`, `limb.py`, `bezier_ik_block_utils.py`, other organic blocks | carry the tag at 2.2 sites |
| `mrs/MRSDat.py:2496` | ShapeDat file name from `p_nameBase` |
| `mrs/Builder.py` | popup item |

Boundary logs: `|namePrefix_set| >> root | old | new`, `|namePrefix_sync| >> <block> prefix: <v>` per block, `|doName| >> prefix reconciled from root: <v>`.

## ✅ Testing (verify in Maya)
1. No prefix: build to rig; every name identical to before.
2. Master `Paul`: blocks, modules, handles, joints, controls, settings, puppet groups all start `Paul_`; partName and `{partName}_vis` unchanged.
3. With limb modifier `upper`: `Paul_L_arm_upper_settings`, `Paul_L_shoulder_upper_skin_joint`.
4. Second master `Bob` with the same blocks in the same scene: no Maya auto-suffixed names; mirror pairing per character.
5. blockDat from Paul loaded onto Bob: handles match.
6. Reparent a block from Paul's to Bob's master: it renames to `Bob_`.
7. Remove prefix: names return to case 1.

## ❓ Open questions for Josh
- Token name: `cgmPrefix` (recommended) vs `cgmNamePrefix` / `cgmCharacter`.
- Should the prefix default to (or simply be) the master block's `cgmName` (opt-in bool) instead of a second free-text value?
- partName excludes the prefix (3.4): agree?
- Scroll label on master row only, or every row?
- Add the prefix to the animClip identity key (Risk 5)?
- Prefix the puppet-level hard-named groups (Risk 2), or leave them to Maya's suffixing?

## 📝 Revision History
| Date | Author | Summary |
|------|--------|---------|
| 2026-12-16 | Claude (worker) | Initial proposal for approval |
