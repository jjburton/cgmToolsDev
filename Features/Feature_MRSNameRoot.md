# Feature: MRS Name Root (`cgmNameRoot`)

## 🎯 Status & Overview
- **Status**: Implemented phase 1 (cgmToolsPy3 jburton/Fall26 08aa392..b4ef7f1, not pushed; tested in Maya 2026-12-17, Josh: good). Phase 2 (deferred by Josh 2026-12-17): animClip/PoseManager identity key.
- **Last Updated**: 2026-12-16
- **Owners**: Josh Burton (design), Claude workers
- **Purpose**: A token at the very front of every rig node name, so one asset can hold two characters built with MRS: name root `Paul` gives `Paul_L_arm_upper_settings`, `Paul_L_shoulder_upper_skin_joint`. The value is set on a block (normally the master) and **inherited down the block hierarchy**: child blocks, their modules, handles, joints and controls take it from their parent. It stacks with the block name modifier ([`Feature_MRSNameModifier.md`](Feature_MRSNameModifier.md)), which is unchanged.
- **History**: this doc was `Feature_MRSNamePrefix.md` (token `cgmPrefix`, master-owned value with synced copies). Josh redirected it on 2026-12-16: rename (to `cgmRootName`, then `cgmNameRoot`), inherited by children and block children.

Code paths are under `D:\Repos\cgmToolsPy3\cgm\core\` (`core/`), read on `jburton/Fall26` @ `7deb6c4`. Line numbers were re-checked by a search subagent on 2026-12-16 where marked; others are from the first pass. Re-verify before editing.

## 📋 Scope
- **In**: one new name tag at the front of `l_cgmNameOrder`; set on any block, resolved for every block from the nearest ancestor that sets it; carried to every module, handle, joint, control and puppet-level node; Builder popup and scroll label; mirror, duplicate, re-parent, blockDat.
- **Out**: Maya namespaces; renaming built rigs in place (names update on rebuild); changing the block name modifier.

## 1. Does something already do this? No.

| Candidate | What it actually does | Verdict |
|---|---|---|
| `l_cgmNameOrder` (`lib/shared_data.py:11`, rechecked) | Starts at `cgmDirection`; no front token | Needs a new token |
| `cgm_Meta.getReferencePrefix` / `p_referencePrefix` (`cgm_Meta.py:541`, `lib/search_utils.py:880`) | Reads a node's reference namespace | Not a name token |
| Namespaces in MRS (`mrs/Scene.py:5141,6247,8103`) | Only on file reference/import; name generation ignores them | Gives `Paul:L_arm`, not `Paul_L_arm` |
| Puppet name (master block `cgmName` -> puppet `cgmName`) | Names only the puppet network and a few puppet-level sites | Does not reach module, joint or control names |
| Block name modifier (`block_utils.nameBase_fold`, `:531-590`) | Folds into `cgmName`, after the side | Wrong position; per block |
| **`SEARCH.get_tagInfo` DAG inheritance** (`lib/search_utils.py:231-265`) | A tag a node lacks is read from the first DAG parent that has it | **Reused** for nodes (re)named under a tagged DAG parent. Not enough alone: most rig nodes are named before they are parented |
| **`RigBlocks.getBlockRoot` / `p_blockRoot`** (`RigBlocks.py:471,495`, rechecked) and `getBlockParent` / `getBlockParents` (`:497,512`) | Walk `blockParent` up the block tree | **Reused** for the resolve walk (section 3.2) |

## 2. Token

**`cgmNameRoot`**, first entry of `l_cgmNameOrder`. (`cgmRootName` was the alternative Josh offered; `cgmNameRoot` was picked because it sits in the `cgmName*` family and is less likely to be read as the MRS root joint, block or control.)

- Sits ahead of `cgmDirection`: `Paul_L_arm_upper_settings`.
- Value rule: stripped, letters/digits, camelCase allowed; must not be a side token (`L`, `R`, `left`, `right`, `Lf`, `Rt`, any key of `SHARED.d_sideTokenSwap`, `shared_data.py:452`), because side-token swaps would flip it (Risk 6).
- Absent or empty everywhere = names exactly as today. No migration.

### 2.1 Collision check (search subagent, 2026-12-16)

- **No collision.** `nameRoot` / `cgmNameRoot` / `name_root`: no hits anywhere in cgmToolsPy3 (`cgm/`, `Red9/`); the nearest is `rename_root`, a file-path kwarg (`cgmPy/os_Utils.py:834`, `mrs/Scene.py:5793`), unrelated. No code reads `cgmName*` tags by wildcard or prefix (`cgmName*`, `startswith('cgmName`), so the `cgmName*` spelling cannot be swept into the name base by accident. The alternative `rootName` / `cgmRootName` / `root_name` / `rootname`: also no hits in `cgm/core`. Only `cgm/libOld/joints.py:61-84`, `libOld/names.py:184-209`, `libOld/surfaces.py:44-183` (`interiorJointRootName`, a local parameter in legacy code) and Red9 `rootNamespace`. None is a Maya attr or name tag.
- **Reader confusion, not collision.** MRS already says "root" for other things:
  - `getBlockRoot` / `p_blockRoot` (`RigBlocks.py:471,495`): the top block. With overrides (section 3) the name root is **not** always the block root's value. Mitigation: helpers named `nameRoot_get/_set/_resolve`, never `getBlockNameRoot`; their docstrings say "nearest ancestor that sets it, not `p_blockRoot`".
  - `rootJoint` (message on master, `master.py:75`; ~45 reads, e.g. `puppet_utils.py:925-1196`, `block_utils.py:234,3551,3605`, `module_utils.py:633,663`) and `rootMotion` (`master.py:715,769,899-904`, `eyeMain.py:694`). Different concept; names come out as `Paul_rootMotion_...`, which reads fine.
  - `cgmTypeModifier 'root'` on module root controls (`limb.py:6499`, `head.py:2866`, `example.py:170`, `rigFrame_utils.py:1266`, `rigShapes_utils.py:447`).
  - Builder UI label: "Name Root" next to "Set Name"; tooltip "front-of-name token, inherited by child blocks". Grep tip for future readers: search `cgmNameRoot` / `nameRoot_`, not `root`.

### 2.2 Order consumers (`l_cgmNameOrder`, `l_cgmNameTags`)

| Consumer | Picks up the new token? |
|---|---|
| `nameTools.returnCGMOrder` `:81`, `returnRawGeneratedName`, `returnCombinedNameFromDict` / `combineDict` (single join point), `get_objNameDict` `:199` (rechecked) | Yes, iterate the tuple |
| `cgm_Meta.getNameDict`, `doName` fast path, `NameFactory`, `doCopyNameTagsFromObject` `:617` (rechecked), `getNameAlias` | Yes, via the above |
| `cgm_Meta.py:73` `l_cgmNameTags` (rechecked: 8 tags) -> loops at `:1406` (`getCGMNameTags`; mirror pairing in `module_utils`, `puppet_utils`) and `:2628` (objectSet copy) | **No: add `cgmNameRoot`.** Mirror pairing then also requires an equal name root (section 3.4). `cgm_Meta` edit => Josh runs `import cgm.core as CGM; CGM._reload()` |
| `get_objNameDict` shape / no-`cgmType` group branches | Leave as is (they already drop `cgmDirection`) |
| `get_objNameDict` message-`cgmName` branch (`nameTools.py:257-273`, rechecked) | Pops `cgmDirection`/`cgmPosition` because the linked node's base already holds them. **Must also pop `cgmNameRoot`**, else `Paul_Paul_L_...` |
| `libOld/` | Legacy, unreachable from MRS. Ignore |

## 3. Inheritance model

### 3.1 The two rules

| | **A. Master only (rejected)** | **B. Nearest ancestor (decided 2026-12-16)** |
|---|---|---|
| Who may set it | Master block only (setting from a child edits the master) | Any block |
| A block's value | `p_blockRoot`'s value | Its own value if it sets one, else the nearest `blockParent` ancestor that sets one, else none |
| Sub-block override | No | Yes; the override flows to that block's own children |
| Behaviour when only the master sets it | `Paul_` everywhere | Identical to A |
| Extra cost | none | a per-block "sets it here" flag; mirror-pair handling (3.4); partName rule (3.5) |

**Decided: B** (Josh, 2026-12-16; A rejected). It is what "inherited below to children" means, and A is the special case "only the master sets it", so B costs nothing in the common case. It covers real cases A cannot: a rider and mount under one puppet (`Paul_L_arm`, `Horse_L_leg_front`), a prop or accessory sub-tree with its own name, and an explicit "no name root below here" break.

### 3.2 Storage and when it is resolved

Two attrs per block, because one string cannot tell "set here" from "inherited copy":

- `nameRootMode` enum `inherit | set` (absent = `inherit`). Registered in `BLOCKSHARE._d_attrsTo_make` and `d_uiAttrDict['name']` (`mrs/lib/shared_dat.py:162,121`), added on demand, not in `d_defaultAttrs`.
- `cgmNameRoot` string: on a `set` block, the authored value (empty string = "stop inheritance here"); on an `inherit` block, a **cached copy of the resolved value**, rewritten by the code below. It is an ordinary name tag, so every existing tag copy (block name dict -> module `module_verify` copy-every-truthy-tag, `RigBlocks.py:4965`; prerig handles copy non-empty block tags, `limb.py:2618-2690`; skin joints from the helper dict; controls via `doCopyNameTagsFromObject(joint, ignore=['cgmType'...])`) carries it without new code.

**Resolve rule** (`nameRoot_resolve(self)`, a `block_utils` function, not an mClass method): walk `self`, then `getBlockParents()` nearest first (`RigBlocks.py:512`); the first block with `nameRootMode == set` gives the value; none gives `''`. Depth is a handful of blocks, so the walk is cheap.

**When**: resolved **live by walking `blockParent` at block `doName`** (and at `module_verify`), then written into the block's cached `cgmNameRoot` before the name dict is built. Not copied once at connect time: a connect-time copy goes stale on blockDat load, duplicate, undo, or a hand-edited `blockParent` message, and nothing would repair it. The connect hook below only triggers renames sooner; the `doName` walk is what makes the value correct.

Module and puppet: the module gets the tag from its block's name dict, as today. The puppet network and master null store the master block's resolved value, so puppet-level nodes and anything later (re)named under the master null inherit it through `get_tagInfo`.

### 3.3 Changing a value, re-parenting

Helpers in `mrs/lib/block_utils.py` (functions, pattern of `nameModifier_set` / `nameModifier_uiPrompt`):

- `nameRoot_get(self)` -> resolved value (calls `nameRoot_resolve`).
- `nameRoot_set(self, value, mode='set')`: validate (section 2); write `nameRootMode` + `cgmNameRoot` on `self` (mode `inherit` clears the override); if `self` has a `blockMirror`, do the same on it (3.4); then `nameRoot_sync(self)`. Warns at blockState >= skeleton: the built rig keeps old names until rebuilt.
- `nameRoot_sync(self)`: walk `self` + `getBlockChildrenAll` (`RigBlocks.py:545`), **skipping any descendant sub-tree whose top block is `set`** (its value doesn't change); per block re-resolve, write the cache, `doName` (which renames the module and handles). If `self` is the master, also update the puppet network + master null. Progress bar per block ([`ui-progress.md`](../.claude/rules/ui-progress.md)).
- `nameRoot_uiPrompt(self)`: Set / Inherit from parent / Stop here (empty) / Cancel; shows the current resolved value and which block it comes from.

| Event | What re-resolves | What renames |
|---|---|---|
| Value set or cleared on a block | That block and its `inherit` descendants (stops at `set` descendants) | Those blocks, their modules and form/prerig handles now; skeleton, rig joints and controls on rebuild |
| Block re-parented | The moved block and its `inherit` descendants. A `set` block keeps its own value wherever it goes | Same. Hook the block-parent setter path (Builder parent change / `blockParent` connect) to call `nameRoot_sync(moved block)`; if a path is missed, the next `doName` self-heals |
| Block duplicated / blockDat loaded | The new block on its first `doName` | Same |

### 3.4 Mirror, mirror indices, the per-puppet root

- **Mirror pairing** (`l_cgmNameTags` loop `cgm_Meta.py:1406` used by `module_utils.mirror_get` and `puppet_utils` pairing): with `cgmNameRoot` in the tag list, a pair must resolve the same value. Under rule B this breaks only if one side of a pair is overridden. Mitigation: `nameRoot_set` on a block with a `blockMirror` writes the same mode and value on the mirror; `blockMirror_settings` copying (`block_utils.py:~4282`) masks both attrs (set owns them); a validation warning in `nameRoot_sync` when a mirror pair resolves differently (e.g. the two sides parented under different overridden parents).
- **Mirror lookup by name**: `puppet_utils.find_mirror_name` (`:425-436`, rechecked) swaps a leading `L_`/`R_` token. With a name root the side is token 2 (`Paul_L_...`), so it falls through to its token scan. Fix: strip the name root first (Risk 4).
- **Mirror indices** are counted per puppet (`RigBlocks.py:4277-4281` -> `puppet_utils.mirror_getNextIndex :661`, `mirror_getDict :690`, rechecked) and are index-based, not name-based. Overrides inside one puppet just draw from the same counter: no clash.
- **Per-puppet root**: the puppet, master control, cog, `rootJoint`, `rootMotion`, animSet and display layer are one per puppet and take the **master's** resolved value. An override sub-tree shares them (rider and mount are one rig with one master control). The old design's "two characters cannot share a puppet" now reads: two **separate** characters (own master control, own export, own animSet) still need two master blocks; an override gives one rig whose parts carry different name roots. `mirror_get`'s tag fallback (`module_utils.py:~1249-1296`) matches on the resolved name root as of cgmToolsPy3 3511b2e (`module_utils.nameRoot_ofModule`), so same-named parts under different name roots no longer raise "Shouldn't have found more than one mirror module!". Before 3511b2e the fallback ignored the root (Risk 14).

### 3.5 partName

`module_utils.get_partName` (`:70`, rechecked) and the block twin (`block_utils.py:9743`, rechecked) build partName, used by `{partName}_vis` puppet settings attrs (`RigBlocks.py:3724`), `show_*`/`snapPoint_*`, sibling settings attrs, and nodes whose `cgmName` is the partName (`rigShapes_utils`, `rigFrame_utils`).

**Rule: partName omits the puppet's (master's) resolved value, and includes the block's value when it differs.** No override: `L_arm_upper` as today (portable animation and MRSDat between characters). Override `Horse` under master `Paul`: `Horse_L_leg_front`, so `{partName}_vis` attrs on the shared puppet don't collide with Paul's parts. Implementation: add `cgmNameRoot` to the partName ignore list, then prepend the block value when it differs from the master's. Nodes named `cgmName = partName` must then **not** also carry the tag when partName already holds it (`removeDups` would collapse `Horse_Horse_`, but don't rely on it: those sites store the tag only when it equals the master value). ShapeDat file names from partName (`MRSDat.py:2496`) collide across characters in one folder: use block `p_nameBase` (carries the name root) there.

### 3.6 Flow (master `Paul`, arm block with modifier `upper`)

| Node | Name |
|---|---|
| master block / puppet network | `Paul_<master cgmName>_masterBlock` / `Paul_<name>_puppetNetwork` (`removeDups` collapses `Paul_Paul` if the master `cgmName` is also `Paul`) |
| arm block | `Paul_L_arm_upper_limbBlock` |
| module | `Paul_L_arm_upper_part`; partName `L_arm_upper` |
| form / prerig handles | `Paul_L_arm_upper_form_1_blockHandle`, `Paul_L_shoulder_upper_preHandle` |
| skin joints | `Paul_L_shoulder_upper_skin_joint` |
| controls / settings | `Paul_L_shoulder_upper_fk_anim`, `Paul_L_arm_upper_settings` |
| leg block under a `Horse` override block | `Horse_L_leg_front_limbBlock`; partName `Horse_L_leg_front` |
| puppet groups | `Paul_rig_grp`, `Paul_master` (if approved) |

### 3.7 Builder UI

- Block > Names: `Name Root | Edit / Inherit / Clear`.
- Right-click popup: a `Name Root: <v> (from <block>)` item that opens the prompt, plus `Inherit` (only on set blocks) and `Clear`.
- Block editor: the Names menu has the same three items.
- The prompt buttons are Set / Inherit / Stop here / Cancel. "Clear" = set mode with an empty value: no root here and on the blocks below that inherit.
- Scroll label (`block_utils.get_uiString`, prefix from `nameRoot_uiPrefix`): the very first characters of the label. A block that sets its own root (master or override) starts `[Paul] `; a block that inherits one starts `<Paul> ` (angle brackets, resolved value); no root anywhere: no prefix. E.g. `[Paul] C | "char" ... - [Master]` and `<Paul> L | "arm" ...`. A set block with an empty value (Clear) shows no prefix. The parent walk is memoised per parent for one scroll refresh (`nameRoot_resolveCached`, dict built in `BlockScrollList.rebuild`), which logs `[nameRoot label] rows: N | set: a | inherited: b | none: c`. Labels refresh with every scroll rebuild, which every name root action (row, menu, popup) already triggers. Label text only: rows still resolve by index.
- **Name Root row (block edit section, `Builder.py` `uiFunc_nameRootRow_*`)**: the Name frame of the loaded block (main Builder `uiFunc_updateBlock` and `ui_blockEditor`) shows one short `Name Root` row (label, field, buttons), three states. The visible label is short so the Builder does not widen; the long text (value, source block, what the buttons do) is in the label and field tooltips:
  - **Set on this block** (`nameRootMode == set`): label `Name Root: set`, editable field. Enter commits through `nameRoot_set` (same path as the menu: renames blocks below with the progress bar; unchanged text is skipped). Buttons `Inherit` and `Clear`. A set block with an empty value reads `(none) (set on this block: stops inheritance)`.
  - **Inherited**: label `Name Root: inherited` (tooltip names the source block, e.g. `inherited from block master`), read-only field with the resolved value, no typing. Button `Override` opens the existing `nameRoot_uiPrompt`.
  - **None anywhere**: label `Name Root: none`, read-only empty field, button `Set` (the prompt).
  - Styling: the row copies the NameList row layout (side spacer, label, field as the stretch widget, buttons, side spacer) with no template of its own, and takes label / button kws from the section (`bgc=_clr_light` / `_clr_button` in the main Builder, `cgmUIInstructionsTemplate` / `cgmUITemplate` in the editor).
  - Refresh: the row is built inside `uiFunc_updateBlock` (so it follows the loaded block) and redrawn in place (`evalDeferred`) after any `nameRoot_*` call from the row, the Names menu (`uiFunc_contextBlockCall`), the popup (`uiCallback_withUpdate`) or the editor's menu / button (`uiFunc_blockCall`). Each redraw logs `[nameRoot row] block: <b> | mode: set|inherit|none | value: <v> | source: <src block>`.
  - Not changed: `ui_blockPicker` (no name root UI there).

## Phase 1 as built (cgmToolsPy3 `jburton/Fall26`, 08aa392..b4ef7f1, not pushed)

### `mrs/lib/block_utils.py`
| Function | Job |
|---|---|
| `nameRoot_isSet` | block has `nameRootMode == set` |
| `nameRoot_resolve` | walk block + block parents, nearest set block wins; returns `(value, source block)` |
| `nameRoot_get` | resolved value only |
| `nameRoot_getPuppetValue` | resolved value of the top block (`p_blockRoot`) |
| `nameRoot_partNamePrefix` | resolved value if it differs from the puppet value, else `''` (section 3.5) |
| `nameRoot_tagPartNode` | tag a partName-named rig node with `cgmNameRoot` (decision b) |
| `nameRoot_cacheWrite` | write the `cgmNameRoot` cache on inherit blocks |
| `nameRoot_validate` | letters/digits only, no side tokens |
| `nameRoot_strip` | strip a root from a name (handle matching) |
| `nameRoot_ofNode` | read a node's own `cgmNameRoot` tag |
| `nameRoot_set` | set/inherit mode, mirror block too, optional sync |
| `nameRoot_clear` / `nameRoot_inherit` | set mode with empty value / back to inherit |
| `nameRoot_sync` | cache write + `doName` per block, skipping sub-trees owned by a lower set block; applies puppet names |
| `nameRoot_uiPrompt` | Set / Inherit / Stop here / Cancel dialog |

### `mrs/lib/puppet_utils.py`
| Function | Job |
|---|---|
| `nameRoot_puppetGroupName` | `<root>_<base>`, or `base` when no root |
| `nameRoot_ofPuppet` | the puppet's value |
| `nameRoot_tag` | tag a puppet-owned node |
| `nameRoot_isMasterNull` | master-null test (replaces the literal `'master'` check) |
| `nameRoot_apply` | retag masterControl, rootJoint and puppet-owned sets, layers, groups; rename groups |

### Commits (cgmToolsPy3)
| Sha | Summary |
|---|---|
| 08aa392 | `cgmNameRoot` token in name order and tags, block attr defs |
| 3cad61a | `block_utils` resolve/set/sync helpers |
| 9434a7e | resolve at `doName` / `module_verify` / name dicts; blockDat, mirror, parent, snapShot, ui hooks |
| 680fdc2 | read inherited handle roots; refresh stale handle tags on sync |
| 5e28e36 | Builder Names menu, popup and block editor items |
| f09f0a9 | puppet groups, master null, sets/layers carry the puppet root |
| c8c1e7c | `tagPartNode` strips override root from cgmName |
| 192bb4b | tag-copy loops and partName rule (face set tagged) |
| a76c084 | partName-named rig nodes carry the root |
| f28b691 | master puppet-level controls carry the root |
| b4ef7f1 | ShapeDat file name carries the resolved root |

### Decisions made during implementation
- (a) Both disputed re-verifications came out as **EXISTS**; the Risk 8 text about not finding the literals was wrong.
  - Literal puppet group renames: `RigBlocks.verify_masterNull` `rename('master')`, and `puppet_utils.groups_verify` `mGroup.rename(attr)` for rig/deform/noTransform/geo/skeleton/parts/worldSpaceObjects/puppetSpaceObjects/spacePivots, plus the armature groups. Now prefixed `<root>_`.
  - blockDat handle matching by name: `blockDat_matchHandlesByNames` and the `MRSDat.blockDat_load_state` duplicate. Both try an exact match first, then compare with the name root stripped from both sides. Old dats still match.
    - With equal handle counts, `block_utils.blockDat_load_state` pairs handles that no name matched by index (2026-12-29, not verified in Maya), so a renamed block still loads. `MRSDat` pairs by index first.
- (b) `nameRoot_tagPartNode`: every partName-named rig node carries its own `cgmNameRoot`. On an override block the root is stripped from the stored cgmName, because the masterNull carries the puppet tag and nodes inherit tags through the DAG. Without this, override nodes would come out `Paul_Horse_`.
- (c) The ShapeDat file name is `<resolved root>_<partName>`, not `p_nameBase`, so existing ShapeDat files are still found when no root is set. Deviation from section 3.5.
- (d) `find_mirror_name` needed no change: the generic token loop finds L/R at any index, and validation bans side tokens as roots.
- (e) `Builder.py:960/2644` and `Animate.py:6369` are dead code, unchanged.
- (f) The literal 'master' checks in `Scene.py` and `post_utils.gather_worldStuff` now call `PUPPETUTILS.nameRoot_isMasterNull`.
- (g) `post_utils.zUpRoot` builds `<root>_rootMotion_jnt`.
- (h) The re-parent hook is in `blockParent_set` (all Builder re-parent paths go through the `p_blockParent` setter). `RigBlocks.__init__` names the block before setting the parent, so the hook is safe at creation.
- (i) Snapshot control matching ignores `cgmNameRoot`.

### Known limits / follow-ups
- Rig-built nodes keep their old explicit tags and names until rebuild. Only masterControl, rootJoint and the puppet-owned sets, layers and groups are retagged by `nameRoot_apply`.
- Literal renames that bypass the name dict are untouched: `limb.py:5804 'ikEnd_jnt'`, `handle.py:1341`, `eye.py:3317`, and `face_utils.py:744-908` legacy control names.
- `{partName}_vis` attrs are unchanged without an override.
- `nameRoot_sync` re-applies the puppet names on every sync that includes the root block. Idempotent.
- blockDat load with a set root calls `nameRoot_set(sync=False)`, so names refresh on the next `doName`.
- Export names (Risk 13) are not done.
- Phase 2 (animClip / pose key, Risk 9): done, cgmToolsPy3 fc76325. See "Phase 2 as built".

## Phase 2 as built: animClip / pose key (cgmToolsPy3 `jburton/Fall26` fc76325, not pushed)

**Status: untested in Maya, deferred by Josh (2026-12-17).** Code is cgmToolsPy3 `fc76325` (jburton/Fall26, unpushed). Not yet run through the test recipe below; treat behavior claims as unverified until Josh confirms.

Josh's decisions (2026-12-16): the key includes the name root; old clips and poses must keep loading with no file rewrite; applying a clip across characters is a feature (warned); poses are in scope without Red9 edits or a pose format change.

### Facts it builds on (lines as of 4c67f63)
- `lib/animClip_dat.py` `_object_identity` stores per control shortName, longName (ns stripped), cgmName/cgmType/cgmDirection (own attr), uuid, metaData, rotateOrder. JSON; readers use `.get()`. The saved uuid is never used for matching.
- Auto mapping (`_auto_pair`, UI default) pairs by passes; `_pair_by_key` pairs an ambiguous key only on equal long names, never first hit.
- `_swap_side_name` swaps whole `_` tokens anywhere; a name root can never be a side token (`nameRoot_validate`), so mirror needs no root strip.
- Poses are Red9 `PoseData` keyed by ns-stripped short name, match method from `cgmVar_poseMatchMethod` (default `base`). Red9 `stripPrefix` is `endswith` + first hit (unsafe: `arm_fk_anim` matches `L_arm_fk_anim`); `commonPrefix` strips one prefix shared by all scene nodes (`Paul_`).

### What changed
| File | Change |
|---|---|
| `lib/nameTools.py` | `nameRoot_strip(name, value)` (moved from block_utils) and `nameRoot_ofNodeStr(node)` (own or inherited `cgmNameRoot` via `SEARCH.get_tagInfo`). `BLOCKUTILS.nameRoot_strip` / `nameRoot_ofNode` delegate, callers unchanged. |
| `lib/animClip_dat.py` | `_CLIP_VERSION = 3` (log only, nothing gates on it). `_object_identity` stores `cgmNameRoot` (own or inherited); old clips lack the key and read `''`. Also in the `from_curve` fixture and the clip UI rows. `_identity_keys(..., withRoot=True)` = `(root, cgmName, cgmType, cgmDirection)`, `''` when that side has no root. `_rootStrip_key`: short name minus its own root. New `_auto_pair` passes. Cross-character and per-pass logs. `_mapping_summary` lists root rules only when they paired something. |
| `mrs/PoseManager.py` | `commonPrefix` in the match-method menu (tooltip: for poses saved before a name root was set). New `poseNodes_fromFile(path)` (the old `get_poseNodes` body, exact steps unchanged) plus a last step `poseNode_matchNameRootStripped(savedShort)`: candidates `*_<saved>`, keep the one whose name minus its own root equals the saved name; several hits = ambiguous, none used. |
| `mrs/Animate.py` | `get_poseNodes` calls `POSEMANAGER.poseNodes_fromFile` (bodies were identical). Animate's own match-method menu is dead code inside a string; the live menu is `POSEMANAGER.uiMenuItem_matchMode`. |
| `tests/test_coreLib/test_ANIMCLIP.py` | 8 `_auto_pair` cases: old clip onto rooted dests, Paul with Paul+Bob dests, Paul onto Bob, mirror with roots, no roots unchanged, identityRoot disambiguation, strip-swap guard, `_identity_keys`. Need Maya to run. |

### Auto pass order
1 name / 2 sideSwap / 3 metaData / 4 identityRoot / 5 identityRoot direction swapped / 6 nameRootStrip / 7 sideSwapRootStrip / 8 identity (3-tuple) / 9 identity swapped / 10 name group order / 11 sideSwap group order / 12 selection order.
- Passes 4-7 run only when some source or dest has a root. With no root anywhere they are skipped: pairs, rules and the summary text are exactly as before.
- Each side strips its OWN root (same rule as phase 1 blockDat matching). The sideSwap blocked guard (a side with exact-name hits is renamed, not mirrored) also applies to passes 5 and 7.
- Old clip onto a rooted rig: pass 6 (`L_arm_fk_anim` == `Paul_L_arm_fk_anim` minus `Paul_`) or pass 8.
- Paul clip with Paul and Bob in the dest pool: Paul pairs first by exact name (pass 1) or root key (pass 4); nothing is left for Bob.
- Paul clip onto Bob only: pairs by pass 6/8, with a warning per root pair.

### Proof log lines
- Capture: `|AnimClip.get| >> nameRoot: <roots|none>`
- Apply: `|AnimClip.apply| >> clip nameRoot: <roots|none> | dest nameRoot: <roots|none>`
- Per pass: `|_auto_pair| >> pass <label>: N pairs` (info when any root exists, debug otherwise)
- Cross character: `|_auto_pair| >> nameRoot cross: Paul -> Bob (N pairs)` (warning)
- Old clip / unrooted source: `|_auto_pair| >> nameRoot: clip has none, dest Paul (N pairs, old clip or unrooted rig)` (info)
- Poses: `|get_poseNodes| >> exact: N | nameRoot stripped: M | missing: K` (only when the MRS context gives no nodes and nodes come from the pose file)

### Known limits
- Old (unrooted) clip with BOTH Paul's and Bob's controls as destinations: keys are ambiguous, so those controls stay unpaired (or fall to selection order when counts match). Select one character.
- Red9 `commonPrefix` derives the prefix from the node list: it helps only when all chosen nodes share one root, and not when they share a longer prefix (e.g. all `Paul_L_`). A Paul pose onto Bob under `base` / `commonPrefix` does not match (different names); no cgm-side remap was added (no Red9 edits, no format change).
- The existing `*<name>` suffix glob in `get_poseNodes` can still hit `xL_arm...`; left as it was.
- `_object_identity` walks the DAG per node for the inherited root (slightly slower capture / auto-map preview).

### Maya test recipe (verify in Maya)
Reload: full core reload (`import cgm.core as CGM; CGM._reload()`), because `lib/nameTools.py` and `mrs/lib/block_utils.py` changed; then relaunch mrsAnimClip / PoseManager / mrsAnimate.
1. **No root anywhere (regression):** capture and apply a clip on an unrooted rig. Paste-map summary reads exactly as before (no root rules listed); no `nameRoot cross` / `clip has none` lines; per-pass lines appear only at debug.
2. **Old clip onto a rooted rig:** on a rig without a root, capture `old.cgmAnimClip` (log `nameRoot: none`). Set master root `Paul` and rebuild/rename. Apply `old` Auto onto Paul's controls. Expect `clip nameRoot: none | dest nameRoot: Paul`, `pass nameRootStrip: N pairs` (or `pass identity`), `nameRoot: clip has none, dest Paul (...)`, every control animated.
3. **Paul -> Paul:** capture on Paul (`|AnimClip.get| >> nameRoot: Paul`). With a second rig `Bob` in the scene, apply with both characters' controls as destinations. Expect pairs by `name`, Paul animated, Bob untouched, no cross warning.
4. **Paul -> Bob:** apply the Paul clip with only Bob's controls as destinations. Expect warning `nameRoot cross: Paul -> Bob (N pairs)`, pairs by `nameRootStrip`, Bob animated.
5. **Mirror:** capture Paul's L arm; apply onto Paul's R arm: pairs by `sideSwap`. Apply onto Bob's R arm: pairs by `sideSwapRootStrip` plus the cross warning.
6. **Old pose onto a rooted rig:** save a pose on the unrooted rig; after setting root `Paul`, load it with match method `base`: controls don't match. Switch PoseManager match method to `commonPrefix` (new menu item) and load: pose applies. With no MRS context selected (nodes from the file), expect `|get_poseNodes| >> exact: 0 | nameRoot stripped: N | missing: 0`.
7. **Old clip regression on a pre-phase-2 file:** apply a clip saved weeks ago (v2) on its original unrooted rig: same result and summary as before.

## 4. Risks (re-run against the inheritance model)

Lines rechecked on 2026-12-16 unless marked "(first pass)".

1. **Double name root** — `nameTools.py:257-273` message-`cgmName` branch: pop `cgmNameRoot` with direction/position. Unchanged by inheritance (the linked node carries the resolved value too).
2. **Hand-built name dicts** — `block_utils.py:3055` (preHandle dict, `:3061-3072`), `:3139` (skeleton dict, `:3145-3151`), `:3189` (`skeleton_getNameDicts`, `:3195-3205`), `:8893-8897` (module dict), `RigBlocks.py:4982` (module name dict, `:4984-4987`): build from `cgmDirection`/`cgmPosition` only. Add `cgmNameRoot` from `nameRoot_get(block)` (the **resolved** value, not the block attr, in case the cache is stale when the dict is built mid-build).
3. **Tag-copy loops** that list tags by hand — `head.py:2403,2554,2610,2809,2863,2884`; `limb.py:6496,6589`; `bezier_ik_block_utils.py:960` (`'cgmName','cgmDirection','cgmPosition'`); also `Builder.py:960,2644`, `Animate.py:6369` (`'cgmDirection','cgmPosition'` labels). Add `cgmNameRoot` (the `cgmModifier` in head/limb loops is a dead tag, see Feature_CgmNaming). Copies via `doCopyNameTagsFromObject` (`head.py:2486-4302`, `limb.py:3863-9444`, `segment.py:2528-4261`) pick it up already; any with `ignore=['cgmName','cgmType']` still carry it, which is wanted. Under B these copy from the nearest node, so an override sub-tree is carried correctly.
4. **Token-by-token readers** — `puppet_utils.find_mirror_name :425-436` (`parts[0] in L/R`) and `block_utils.py:13835` (`p_nameBase.split('_')[0]` handleTag fallback, would return `Paul` for every handle). Strip the name root first. Under B strip the **node's own** value (read its `cgmNameRoot` tag), not the master's.
5. **Hardcoded node names (new)** — `post_utils.py:1460` `zUpRoot(root='rootMotion_jnt')` looks the joint up by literal name; it becomes `Paul_rootMotion_jnt`. Resolve via the puppet `rootJoint`/`rootMotionHandle` message instead, or build the name from the puppet's name root. Grep for other literal `'_jnt'` / `'_anim'` lookups at implementation time.
6. **Side-token swaps** — `animClip_dat._swap_side_name` (`:639-651`, first pass) swaps side tokens anywhere; safe because the value cannot be a side token (validation).
7. **partName-named nodes** — `rigShapes_utils.py:289-445`, `rigFrame_utils.py` roots (first pass): `doStore('cgmName', partName)`. With section 3.5 the tag is stored only when it equals the master value; with an override the partName already holds it. Check each site.
8. **Fixed-name puppet groups** — the first pass found literal renames (master null `rename('master')` `RigBlocks.py:~4170`; rig/deform/noTransform/geo/skeleton/parts/space groups `puppet_utils.py:~860,890,1107`; `animSet ~1018`; `control` layer `~789-798`). This pass's subagent did not find those literals (only `cgmAlias 'puppet'` at `puppet_utils.py:1124`), so **re-verify before coding**. If confirmed: they collide across two puppets today (Maya appends `1`); prefix with the master's value when set; unset rigs unchanged. Override sub-trees don't affect them (one per puppet).
9. **Saved poses and animClips** — animClips key by node uuid (`animClip_dat.py:331-374`) with a `(cgmName, cgmType, cgmDirection)` tag key and a name fallback; mirror matching by exact name (`:731-743`). PoseManager keys imports/modules by name (`PoseManager.py:65,309-314`; `Animate.py:392`). Adding a name root to an existing rig breaks name-keyed pose/clip lookups after rebuild (same class as the modifier). The tag key ignores the name root, so a clip captured across two characters, or across an override sub-tree with same-named parts, pairs ambiguously. Open question (animClip key). **Done in phase 2** (see "Phase 2 as built").
10. **blockDat handle matching** — the first pass cited `blockDat_matchHandlesByNames` (`block_utils.py:~4807-4822 / 5006-5025`); this pass's subagent found only index-based matching (`:13835` handleTag key, `bezier_ik_block_utils.py:959-960`). **Re-verify.** If name matching exists: strip saved and current name roots before comparing, so Paul's blockDat loads onto Bob. blockDat saves `nameRootMode` + `cgmNameRoot` as ud attrs; on load an `inherit` block's saved cache is ignored (the `doName` walk rewrites it), a `set` block's value is restored.
11. **`l_cgmNameOrder` is shared by all cgm naming** — one-way-ish: any node that gains the tag (directly, or by DAG inheritance via `get_tagInfo`) gets the token on its next rename. Non-MRS nodes parented under a tagged master null and renamed pick it up. Intended, but noted.
12. **Joint `otherType` label** — `block_utils.py:~8339` `get_combinedNameDict(_name, ['cgmDirection','cgmType'])` (first pass): add `cgmNameRoot` to the ignore list so skin-mirror labels stay character-agnostic.
13. **Export** — `scene_export_utils.py:14-69` (first pass) makes one rig FBX name per asset; two characters in one scene need per-character export names. Override sub-trees export with their puppet.
14. **Mirror lookup ignored the name root (fixed in cgmToolsPy3 3511b2e, untested in Maya)** — `module_utils.mirror_get`'s tag fallback (`module_utils.py:~1249-1296`) and `siblings_get` now require an equal resolved name root. `module_utils.nameRoot_ofModule(mModule)` returns the module's resolved root (rigBlock `nameRoot_get`, rule B; no block: the node's own `cgmNameRoot` tag). Modules with no root match as before (`''` == `''`).
   - Before the fix the fallback ignored the root. With two characters in one puppet (Bot_/Catcher_) it found two mirror modules and raised "Shouldn't have found more than one mirror module!". The tag list was widened in 659df488 (2026-07-22) without the root; the name-root commits never touched `mirror_get`.
   - `animate_utils.module_get` and `get_buffer_dat` called `mirror_get` eagerly, even with mirror off. `module_get`'s except swallowed the error, so the module returned nothing ("No controls in context"). The call is now wrapped: a failure logs `|module_get| mirror lookup failed for ...` and sets mMirror False. This eager path dates from 2022 (13263a5).
   - Risk: rigs built while the bug existed may lack control mirror pairing (`mirrorControl`/`mirrorIndex`), because puppet `mirror_verify` calls `mirror_get` via `get_mirrorDat`. Re-run mirror verify or rebuild the puppet. A module's stored `moduleMirror` is reused first, so a wrong stored link would survive (unlikely here: the old code raised instead of storing).
   - Proof log line: `|mirror_get| nameRoot: 'Bot' | candidates: N | match: [...]` (log.info; drop to debug once verified if noisy).
   - Follow-up (cgmToolsPy3 0772cf2): mirror_get path (b), `blockMirror.moduleTarget`, now checks the resolved root too. Equal roots log `|mirror_get| blockMirror target: A (root 'X') -> B (root 'X')` and return as before. Different roots log a warning `blockMirror target root mismatch, ignored` and fall through to the root-aware tag search. Reason: blocks persist across a full build, so a block link copied across characters would otherwise survive. A missing moduleTarget now also falls through to the tag search instead of returning nothing.
   - Fresh-build trace: every build-time pairing path goes through mirror_get/siblings_get. Module pairing: puppet `mirror_verify` -> `get_mirrorDat` -> mirror_get. Controls: mirrorControl/mirrorIndex in `mirror_verify`, scoped to one paired module pair. Pickwalk: `puppet_utils.controller_verify` (Maya controller tags; left/right sibling from the control's `mirrorControl` link). So pickwalk follows mirror_verify's pairing. Before 3511b2e mirror_get raised on Bot/Catcher duplicate part names, which aborted mirror wiring and left pickwalk wrong.
   - **Tested in Maya 2026-12-17** (3511b2e + 0772cf2): after a full rebuild of the Bot/Catcher DeliveryStation rig, the IK switch with mirror off works and pickwalk left/right stays within each character.
   - Repair on an existing rig (not yet verified in Maya): Puppet context menu -> Mirror Verify, then Controller Verify. Or a full rebuild. If a module still pairs wrong, delete its `moduleMirror` message attr and rerun.

## ⚙️ Implementation outline (after approval; waits for the name-modifier skeleton fix to land in `block_utils.py` / `limb.py`)

| File | Change |
|---|---|
| `lib/shared_data.py:11` | `cgmNameRoot` first in `l_cgmNameOrder` |
| `cgm_Meta.py:73` | `cgmNameRoot` in `l_cgmNameTags` (core reload) |
| `lib/nameTools.py:257-273` | pop `cgmNameRoot` in message-`cgmName` branch |
| `mrs/lib/shared_dat.py` | `nameRootMode`, `cgmNameRoot` in `_d_attrsTo_make`, `d_uiAttrDict['name']` |
| `mrs/lib/block_utils.py` | `nameRoot_resolve/_get/_set/_sync/_uiPrompt`; resolve in `doName :777` / `module_verify`; name-dict sites; `get_partName :9743`; `:13835` strip; mirror mask; `get_uiString`; blockDat |
| `mrs/lib/module_utils.py:70` | `get_partName` rule (3.5) |
| `mrs/lib/puppet_utils.py` | `find_mirror_name` strip; puppet groups (if confirmed) |
| `mrs/lib/post_utils.py:1460` | `rootMotion_jnt` lookup by message |
| `mrs/RigBlocks.py` | `:4982` dict; puppet verify stores master value; block-parent setter hook |
| `head.py`, `limb.py`, `bezier_ik_block_utils.py`, `rigShapes_utils.py`, `rigFrame_utils.py`, other organic blocks | carry the tag at the Risk 3 / 7 sites |
| `mrs/MRSDat.py:2496` | ShapeDat file name from `p_nameBase` |
| `mrs/Builder.py` | popup item, re-parent hook |

Boundary logs: `|nameRoot_set| >> <block> | mode | old | new`, `|nameRoot_sync| >> <block> nameRoot: <v> (from <source block>)` per block, `|doName| >> nameRoot resolved: <v> (from <source block>)`.

## ✅ Testing (phase 1 tested in Maya 2026-12-17, Josh: good)
1. No name root anywhere: build to rig; every name identical to before.
2. Master `Paul`: blocks, modules, handles, joints, controls, settings (and puppet groups if approved) start `Paul_`; partName and `{partName}_vis` unchanged.
3. With limb modifier `upper`: `Paul_L_arm_upper_settings`, `Paul_L_shoulder_upper_skin_joint`.
4. Second master `Bob` with the same blocks in the same scene: no Maya-suffixed names; mirror pairing per character.
5. Override: a block under Paul set to `Horse`; its children inherit `Horse_`; partName `Horse_...`; no `{partName}_vis` clash; mirror pair both `Horse_`.
6. Change Paul -> Pete on the master: everything renames except the `Horse` sub-tree.
7. Re-parent an `inherit` block from Paul's tree to Bob's: renames to `Bob_`. Re-parent the `Horse` block: stays `Horse_`.
8. blockDat from Paul loaded onto Bob: handles match.
9. Remove the name root: names return to case 1.

## ❓ Open questions for Josh
- Should the master's value default to (or be) the master block's `cgmName` instead of a second free-text value? (rec: no; `Paul_Paul_` collapse aside, it couples the puppet name to every node name)
- partName leaves out the master's value (rec: yes), and under B includes an override value (3.5): agree?
- Scroll label on `set` rows only, i.e. master plus overrides (rec: yes, the "master only" rule extended)?
- ~~Add the name root to the animClip identity key (Risk 9)?~~ Decided 2026-12-16: yes, phase 2 (cross-character apply allowed; poses in scope via commonPrefix + get_poseNodes).
- Prefix the fixed-name puppet groups (Risk 8)? (rec: yes if two puppets in one file clash; re-verify the literals first)

## 📝 Revision History
| Date | Author | Summary |
|------|--------|---------|
| 2026-12-16 | Claude (worker) | Initial proposal as `Feature_MRSNamePrefix.md` (`cgmPrefix`, master-owned, synced copies) |
| 2026-12-16 | Claude (worker) | Redesign per Josh: token `cgmNameRoot` (alternative `cgmRootName`), inherited down blocks (nearest-ancestor rule recommended), resolve-at-`doName`, collision check, risks re-run; doc renamed |
| 2026-12-16 | Claude (worker) | Inheritance rule B decided by Josh; A kept as rejected option |
| 2026-12-16 | Claude (worker) | Phase 1 implemented (worker) |
| 2026-12-16 | Claude (worker) | Phase 2 as built: animClip/pose identity key with the name root (fc76325), Maya test recipe. |
