# Branch: jburton/Face26

## Quick Info
**Status**: Active  
**Created**: September 1, 2026  
**Last Updated**: November 6, 2026 (Face26 → main review, PR #19 merge-blocker fixes; correction pass against branch tip)
**PR**: [#19](https://github.com/jjburton/cgmToolsPy3/pull/19) — `jburton/Face26` → `main` (open)  
**py3 checkout**: `jburton/Face26` (`__BRANCH` = `main`, `__RELEASE` = `26.11.06.01`)

## Goals
Improve MRS facial block rigging — starting with **muzzle** lip follow/constraints and **eye** prerig parameter cleanup. Broader facial-block work (blockDat remapping when adding prerig handles, cheek controls, brow/face block parity) is in scope for this branch but not started yet. This branch also carries shared **MRS body** and **cgm.core** work used by face-adjacent rigs: **scaleSetup** dyn-parent defaults from **attachPoint**, pivot-result naming, **Segment `followParentBank`** (Limb-style parent pivot bank at module **`rigRoot`**), **Segment `buildEnd`** (dag \| joint skin tip + dag end **`followIK`** via module-end **`*_ikOrientFrame`**), **Limb roll segment mid IK** (`segmentMidIKSetup` / **`limb_segment_mid`**), digit-limb ship bypass, **cgmMeta** hierarchy queries that use long DAG paths when returning meta, and a **Closest World Orient** snap on the cgm menu and cgmToolbox (same closest-axis aim as **`ikOrientToWorld`**). MetaHuman solve / project-script work stays on [`Branch_UnrealWorkflow.md`](../Branch_UnrealWorkflow.md) and [`Feature_Metahuman.md`](../../Features/Feature_Metahuman.md) unless we deliberately factor helpers into py3.

## Related Documentation
- **[Feature_MRSMeshCreation.md](../../Features/Feature_MRSMeshCreation.md)** — MRS proxy/puppet/skinned mesh contract (`meshBuild`, `proxyBuild`, batch post, geoGroup invariants)
- **[Feature_DynSimTool.md](../../Features/Feature_DynSimTool.md)** — **cgmDynSimTool** dynFK / `.cgmSim*Dat` library, hair chain segment-length contract, connect/bake
- **[Feature_Metahuman.md](../../Features/Feature_Metahuman.md)** — MetaHuman facial retarget / SDK transfer (Perforce `MetahumanFacial.py`; reference for facial solve patterns)
- **[Feature_MRSWiring.md](../../Features/Feature_MRSWiring.md)** — module/puppet message graphs, block parent wiring
- **[Feature_BezierIK.md](../../Features/Feature_BezierIK.md)** — Segment module IK **`followIK`**, hips **`*_ikOrientFrame`**, **`ml_ikBlendUse`**
- **[Branch_BezierIK.md](Branch_BezierIK.md)** — **`buildEnd`** skin-tip table, Bezier/spline IK matrix (detail not duplicated here)
- **[Feature_CgmMetaAPI.md](../../Features/Feature_CgmMetaAPI.md)** — **`cgmObject`** hierarchy getters, **`_hierarchyQueryFullPath`**
- **[Feature_CgmToolUI.md](../../Features/Feature_CgmToolUI.md)** — Scene browser columns, navigation depth (filesystem walk), scroll-list contracts
- **[Scene.py](../../../cgmToolsPy3/cgm/core/mrs/Scene.py)** — asset browser, `hasSub` / `hasVariant`, `_republish_navigation_lists`, Export Selection directory helpers; Projects/Recent **`LoadProject`** defer; category/subtype popup defer; project-column Query/Clean → **`find_tmpFiles`**
- **[os_Utils.py](../../../cgmToolsPy3/cgm/core/cgmPy/os_Utils.py)** — **`find_tmpFiles`** (full-path hits for `*_batch.py` / `*_MRSbatch.py`)
- **[cgm_Meta.py](../../../cgmToolsPy3/cgm/core/cgm_Meta.py)** — **`getAllChildren`** / **`getDescendents`**, **`_hierarchyQueryFullPath`**
- **[Branch_Jan2026.md](../Branch_Jan2026.md)** — prior muzzle handle / ribbon / face-handle work
- **[Branch_AnimData.md](../Branch_AnimData.md)** — merged into Face26 (cgmAnimClip / mrsAnimClip; not Face26-native)
- **[Branch_SpringCleaning.md](Branch_SpringCleaning.md)** — merged into Face26 (`cgm.lib` → `cgm.core` migration)
- **[NewBranch_Guide.md](../../Guides/NewBranch_Guide.md)** — branch doc format
- **[muzzle.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/muzzle.py)** — primary iteration target
- **[eye.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/eye.py)** — eye / lid prerig
- **[block_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/block_utils.py)** — blockDat load/match (future non-destructive remap); **`form_segment`** (shared form + sub shapers); `block_proxy_mesh_flow`, `puppetMesh_create`, `puppetMesh_normalCheck`, `puppetMesh_colorGeo`, **`block_proxy_skip_shader_assignment`**, **`proxy_geo_cap_enabled`**; **`pivots_setup`** (parents **`pivotResult`** at end of pivot chain)
- **[puppet_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/puppet_utils.py)** — `proxyMesh_verify`, puppet-level `puppetMesh_create`
- **[batch_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/batch_utils.py)** — batch post rig; `resolve_build_output_path`
- **[blockShapes_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/blockShapes_utils.py)** — face handle creation (`mParent` contract)
- **[distance_utils.py](../../../cgmToolsPy3/cgm/core/lib/distance_utils.py)** — `get_normalizedWeightsByDistanceToObj` (muzzle constraint weights)
- **[geo_Utils.py](../../../cgmToolsPy3/cgm/core/lib/geo_Utils.py)** — `is_reversed`, `normalCheck` (proxy/puppet inside-out fix)
- **[curve_Utils.py](../../../cgmToolsPy3/cgm/core/lib/curve_Utils.py)** — `polyline_length_fractions` (joint-length POC sampling on dynFK outCurve)
- **[dynamic_utils.py](../../../cgmToolsPy3/cgm/core/rig/dynamic_utils.py)** — `cgmDynFK` / `chain_create_hair`, cloth attach, profile load
- **[simChain_dat.py](../../../cgmToolsPy3/cgm/core/lib/simChain_dat.py)** — cgmSimHairDat / HairShape / Cloth / Nucleus dat IO + dev library
- **[cgmDynFK_presets.py](../../../cgmToolsPy3/cgm/core/presets/cgmDynFK_presets.py)** — `base` seed + script API (artist hair presets → `cgmDat/sim/hair/`)
- **[cgmNCloth_presets.py](../../../cgmToolsPy3/cgm/core/presets/cgmNCloth_presets.py)** — `base` nc/n seed + script API (artist cloth/nucleus presets → `cgmDat/sim/`)
- **[face_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/face_utils.py)** — `fortniteMetaHuman` pose-buffer schema
- **[builder_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/builder_utils.py)** — `get_dynParentTargetsDat`, scaleSetup dyn-parent helpers; **`control_convertToWorldIK`** calls **`SNAP.orient_closest_world(..., 'z')`**
- **[snap_utils.py](../../../cgmToolsPy3/cgm/core/lib/snap_utils.py)** — **`orient_closest_world`** (closest local axis to world X/Y/Z)
- **[snap_calls.py](../../../cgmToolsPy3/cgm/core/tools/lib/snap_calls.py)** — **`snap_action`** **`closestWorldOrient`**; optionVar **`cgmVar_closestWorldAxis`**
- **[tool_chunks.py](../../../cgmToolsPy3/cgm/core/tools/lib/tool_chunks.py)** — cgm menu **Snap → Closest World Orient** (X/Y/Z)
- **[snapTools.py](../../../cgmToolsPy3/cgm/core/tools/snapTools.py)** — toolbox snap **Closest World:** radio + button
- **[handle.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/simple/handle.py)** — handle dyn parents; pivot result driver; **`proxySetColorAdded`** / **`proxyGeoCap`** proxy mesh paths
- **[limb.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/limb.py)** — limb rigRoot / IK-FK dyn parents; roll **`segmentMidIKSetup`** / **`squashSkipAim`**; digit scaleSetup bypass
- **[rigFrame_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/rigFrame_utils.py)** — **`limb_segment_mid`** (per-roll mid follow; not spine **`segment_mid`**)
- **[segment.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/segment.py)** — segment rigRoot scaleSetup dyn parents; **`followParentBank`**; prerig **`buildEnd`**; **`b_ikNeedEnd`** ikEnd append; **`rig_frame`** end **`followIK`** branch
- **[bezier_ik_block_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/bezier_ik_block_utils.py)** — **`segment_ik_end_orient_follow_setup`**, **`segment_ik_base_orient_follow_setup`**, **`segment_ik_spline_orient_follow_setup`**
- **[head.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/head.py)** — head rigRoot scaleSetup dyn parents; **neck form** `formAim` / `shapersAim` / `shapersAimUp`; **neck `rig_segments`** ribbon / **ribbonLive**
- **[ik_utils.py](../../../cgmToolsPy3/cgm/core/rig/ik_utils.py)** — **`IK.ribbon`** arcLength squash aim-scale hookup (shared with segment blocks)

## Timeline

### November 5, 2026 — Face26 → main code review (PR #19) + merge-blocker fixes

**What**: Code review of the Face26 → main merge, **PR #19** (`jburton/Face26` → `main`, open, https://github.com/jjburton/cgmToolsPy3/pull/19). 151 commits; 90 arrived via the BezierIK merge (`d3c81a3`, already reviewed as PR #18). Unreviewed slice = `origin/main..e0087ca` — 61 commits, 253 files, ~20.5k insertions. Reviewed by domain: bezier/IK, MRS framework, organic blocks, core libs + legacy migration, DynSim, tools/UI. Fixes below are in `cgmToolsPy3`, uncommitted at time of writing.

**Legacy migration verified sound**:
- Zero dangling references to deleted/renamed modules in shipping code; full `mayapy` import sweep of **`cgm/core`** + **`cgm/tools`** passes clean
- All 17 old **`lists.py`** functions present and behaviourally identical in **`cgm/core/lib/list_utils.py`**
- **`cgm/libOld`** is an intentional unimportable archive
- Three latent dangling refs remain, all in **`cgm/projects/`**, unreachable from the toolbox: `lbs/lbs_utils.py:20`, `mk1/mk1_utils.py:19`, `morpheusForUnity/m_utils.py:19` (`from cgm.lib.classes import NameFactory`)

**Merge blockers found and fixed**:
- **Bake Input viewport suspend** — **`dynamic_utils._input_bake_dg_isolate_begin`** stored `mc.refresh(query=True, suspend=True)`, which returns **None** (mayapy-verified; does not raise), so the `if _refresh_su is not None:` guard in **`_input_bake_dg_isolate_end`** never fired and the viewport stayed suspended for the session. Now a plain bool; restore is unconditional
- **Mesh ▸ Unified did not unite** — **`block_utils.puppetMesh_create`** unskinned path: `elif ml_skinned:` extended **`ml_mesh`** with no `polyUnite` (the `polyUnite` below covers only **`ml_proxy`**), so N separate meshes shipped with only the first renamed `*_unified_geo`. `origin/main` had an `else: polyUnite(...)` arm the rewrite dropped. Restored
- **`texture_utils.localize` path compare** — **`content`** was `os.path.normpath`'d (backslashes) and tested with `in` against Maya's forward-slash **`fileTextureName`**, so the "already under project content" guard never fired on Windows; every local texture was copied to `<scene>/textures` and replugged. Both sides now normalized via a **`_norm`** helper (`normcase` + `normpath`)

**Other fixes landed**:
- **`simChain_dat.SimChainSetup.apply`** — chains deleted by stored index while **`chain_deleteByIdx`** → **`ATTR.msgList_clean`** compacts and reindexes, orphaning a chain on re-apply. Deletion split into a descending-index pre-pass; **`_apply_chain`** gained **`keepIdx`**
- **`dynamic_utils.chain_create_hair`** — single-target chains hit `IndexError` at `TRANS.closestAxisTowardObj_get(ml[0], ml[1])` before the guards, leaving a half-built dagLocked chain grp. Guard moved ahead of the axis call; **`simpleAxis(fwd)`** fallback for single-target manual upSetup; half-built grp cleaned via **`chain_setup_index`** + **`chain_deleteByIdx`**
- **`dynFKTool` Create ▸ Hair system** — selection round-tripped as a **display label** with a silent fallback to the setup default, so an ambiguous short name or a renamed hairSystem attached the chain to the wrong system. Now a parallel meta list **`_ml_hairSystemMenu`** resolved **by index** (iron rule 2); labels unchanged; **`hair_system_resolve_for_create`** matches node identity before name; every fallback logs a warning
- **`Scene.ExportSelection`** — both arms of the **`_mel_set_project_safe`** branch were identical, and the **`original_dir`** capture had been dropped so an `os.chdir` fallback was never undone. Single `mel.eval`, warning on failure, cwd restored in a `finally`
- **`Scene.CreateVariation`** — **`CreateStartingFile()`** had been outdented and ran for existing variations. Re-gated on **`_is_new_variation`** (captured before the `mkdir`, so the republish still runs for existing variations)
- **`mrsAnimClip.ui.reload`** — reloaded **`ANIMCLIPDAT`** before **`ANIMCLIPDAT.reload_dependencies()`**, re-executing `class ui(CGMDAT.ui)` against the old **`cgm_Dat`**. Dependencies now first
- **`animClip_dat.AnimClip.apply`** — multi-curve paste had no undo chunk; now `mc.undoInfo(openChunk/closeChunk)` with `try/finally`, one Ctrl+Z reverts a paste. 38 `test_ANIMCLIP` tests still pass
- **`muzzle.rig_frame`** — normalized distance weights were clobbered for target 0 by a hard-coded `ATTR.set(_c, targetWeights[0], 1.25)`, de-normalizing the constraint. Removed; normalization wins
- **`ik_utils._ribbon_applySquashStretch`** — **`<base>_aimScaleResult_<i>`** was created locked at 0 and never driven (the **`aimFactor`** attr + `blendTwoAttr` from **`ribbon()`** were lost in the extraction). Driver restored. **`ribbon()`**'s **`zeroTipAimFactor`** has no equivalent in the helper, so the restored attr always defaults to **1.0** — reviewed by owner, not an issue; a `#TODO` in **`_ribbon_applySquashStretch`** marks it to revisit
- **`scaleSetup` on muzzle/brow** — **`ribbon_seal`** accepts **`additiveScaleEnds`** and never reads it, so end-scale compensation was silently never built. **`rig_prechecks`** adds an **`l_precheckWarnings`** entry (advisory, non-blocking); **`rig_dataBuffer`** forces the buffer value off with a `log.warning` and feeds **`b_scaleSetup`** + **`d_squashStretch['additiveScaleEnds']`** from it. The block attribute itself is NOT mutated. **`rig_cleanUp`** (muzzle ~7649, brow ~2722) now reads **`self.b_scaleSetup`** instead of **`mBlock.scaleSetup`**, so cleanUp agrees with the forced-off buffer value. Safe: **`Builder.step()`** dispatches every build step as `getattr(buildModule, fnc)(self.mRigFac)`, so **`rig_dataBuffer`** and **`rig_cleanUp`** receive the same rig-factory instance and dataBuffer runs first
- **Rule 7 reloads in one-shot callbacks** — **`Builder.blockCreate_open`** no longer reloads the live Builder module (the `cgmGEN._reloadMod(HELPERS)` call is kept deliberately: Helpers is a different module from the one the open window runs inside); **`Scene.RemapTextures`** no longer calls `cgmGEN._reloadMod(TEXTURE)`. The `head.py:3274` reload (added before **`IK.ribbon`** in **`rig_segments`**) was also fixed at the tip: `cgmGEN._reloadMod(IK)` was added in the `e0087ca` slice but removed by BezierIK merge commit `1dda01e` ("Fix review blockers and drop reloads from rig build paths"), which also removed the two pre-existing ones still on `origin/main` at head.py:4055 and :4165. No `_reloadMod` remains in head.py. Lesson: slice-scoped findings (`origin/main..e0087ca`) can already be fixed at the tip

**Regressions found only by Maya testing** (both Face26-introduced, both fixed):
- **Mesh build required a rig** — **`build_proxyMesh`** dereferenced **`mPuppet.masterControl`** unguarded, though **`get_puppet`** returns **None** by design when there is no puppet; **`mPuppet`** / **`mMaster`** / **`mPuppetSettings`** are used only for the two **`proxyLock`** → **`overrideDisplayType`** connects. Guarded across all seven blocks (muzzle, brow, eye, head, limb, segment, handle) — wiring skipped and logged when absent, identical behaviour when a puppet exists
- **`skin` kwarg accepted and never read** — `mc.skinCluster` ran unconditionally and bound to **`ml_rigJoints`**. Skinning now guarded on **`skin`**, including the muzzle teeth helper **`_muzzle_build_teeth_proxy_pieces_for_slot`** (gained a **`skin`** param)
- **`raise ValueError("No rigJoints connected")`** now raised only when **`skin=True`** for **muzzle/brow/eye**, where rigJoints are skin-only. NOT relaxed for head/limb/segment, where geometry genuinely indexes rigJoints (`ml_rigJoints[-1]` parenting, **`mesh_proxyCreate`** cast targets, `ml_rigJoints.pop(-1)`) — those blocks do not reach **`build_proxyMesh`** on the unskinned route (limb/segment have no **`create_simpleMesh`** override and take the generic rig-free loft; head and handle have rig-free overrides)
- **Foot pivot lofts silently lost** — Face26 added a fourth suppression `if cap: b_doPivot = False` in **`block_utils.create_simpleLoftMesh`**. **`cap`** defaults **True** and the generic caller never passes it, so **`b_doPivot`** was always False and the **`pivotHelper`** loft branch was unreachable; limb legs built without the loft curves from the feet ends. Fixed by computing **`_b_loftCollapseCap`** first and keying the suppression on it: limb/segment (in **`_l_simpleLoftOpenCapBlockTypes`**) have the collapse cap disabled so they build pivot lofts again, matching `origin/main`; genuine collapse-cap blocks stay suppressed. **Maya-verified**

**Open items carried into main** (not fixed):
- **`ik_utils.py`** `twistType = 'linear'` at three sites (lines 610, 677, 7686; the last is the **`IKHandle_addSplineIKTwist`** `else` branch) sets `mPlug_twistType.twistType` (a Python attr, not the Maya value) — left deliberately; fixing would change twistType on existing non-bezier rigs
- **`Scene.py`** ~5275 **`_scene_maya_file_type_pref`** returns `'mb'` when unset anywhere — deliberate; all four callers abort on a falsy return
- **`arrange_utils.layout_byColumn`** references `objectList` while its parameter is `objList` — pre-existing `NameError`, zero callers
- Rule 11 progress/cancel still missing on ~8 artist actions; **`chain_bake_input_from_targets`** creates an interruptable progress bar but never queries `isCancelled`; **Make Dynamic Chain** and **`puppetMesh_create`** have none
- Rule 6: **`cgmDynFK`** gained four new instance methods (**`bake_nodes`**, **`chain_rebuild_hair`**, **`chain_rebuild_spline_follow`**, **`chain_rebuild_follow`**) — approved by owner; tell the user to run `import cgm.core as CGM; CGM._reload()` before expecting new behavior
- **`puppet_utils.py:2239`** is a LIVE puppet-entry variant of **`puppetMesh_create`**, not a dead copy-paste leftover: **`batch_utils:786`** calls `mPuppet.atUtils('puppetMesh_create', unified=True, skin=True, proxy=True)`, and `cgmRigPuppet.UTILS = PUPPETUTILS` (`RigBlocks.py:3979`) with **`atUtils`** doing `getattr(PUPPETUTILS, func)(self, ...)`, so batch post rig builds run the `puppet_utils` copy (an earlier grep missed it: dispatch is dynamic by name). 182 vs 176 lines, 119 differing — the block version takes a block and resolves the puppet via **`puppet_get`**; the puppet version is entered with `self` already the puppet (`mPuppet = self`), has the moduleTarget lookups commented out, and uses **`_validate_puppet_settings_control`**. Real issue is divergence: both share the un-united `elif ml_skinned:` structure and only the **`block_utils`** copy was fixed, so block-level Unified and batch post now differ on that path. Batch does not hit the bug today (passes `skin=True`, takes the **`polyUniteSkinned`** branch)
- **`includeStatic`** checkbox in **`animClip_dat`** is stored and logged but does not change capture
- **`cgm/lib/zoo/zooMel/zooSetkey.mel:70`** edit approved by owner (zoo is otherwise off-limits per rule 5): retargeted to `ml_breakdownDragger.drag()`, replacing a reference to a deleted module
- Deletion of nine flat **`Red9/packages/pydub/*.py`** modules (`audio_segment`, `effects`, `exceptions`, `generators`, `playback`, `pyaudioop`, `scipy_effects`, `silence`, `utils`) is not recorded in **`Patches/Red9/manifest.json`** (`__init__.py`, `logging_utils.py` and `setup.py` were kept so the package still imports; the nested `Red9/packages/pydub/pydub/` copy that **`Red9_Audio`** imports is intact — harmless, but unrecorded)

**Status**: Fixes in tree (uncommitted) — mesh-without-rig and foot pivot lofts Maya-verified; remaining fixes code-verified

---

### November 2, 2026 — Closest World Orient snap (cgm menu + toolbox)

**What**: The closest-axis aim from MRS **`ikOrientToWorld`** (`control_convertToWorldIK`) is a snap. Each selected transform rotates so the local axis closest to a chosen world axis (including the negative side) aims along that axis. World axis is **`cgmVar_closestWorldAxis`**, default **Z**. **Z** and **X** use scene up (up axis **`y+`**), matching the rig on **Z**. **Y** uses a world-Z up vector so the aim is not parallel to scene up; if the chosen local aim axis is also Z, local up is **`x+`**. The rig still only calls the **Z** path: it creates the **`worldOrient`** group, aims that group, then restores the control.

**Files**:
- EXTENDED: [`snap_utils.py`](../../../cgmToolsPy3/cgm/core/lib/snap_utils.py) — **`orient_closest_world(obj, worldAxis='z')`**
- EXTENDED: [`builder_utils.py`](../../../cgmToolsPy3/cgm/core/mrs/lib/builder_utils.py) — **`control_convertToWorldIK`** aims via **`orient_closest_world(mGrp_zero.mNode, 'z')`**
- EXTENDED: [`snap_calls.py`](../../../cgmToolsPy3/cgm/core/tools/lib/snap_calls.py) — **`closestWorldOrient`** on each selected; explicit **`worldAxis`** stores the optionVar
- EXTENDED: [`tool_chunks.py`](../../../cgmToolsPy3/cgm/core/tools/lib/tool_chunks.py) — **Snap → Closest World Orient → X/Y/Z** (checked item is the optionVar; pick snaps)
- EXTENDED: [`snapTools.py`](../../../cgmToolsPy3/cgm/core/tools/snapTools.py) — snap frame row: **Closest World:** **X / Y / Z** radio + **Closest World Orient** button

**Verify in Maya**: Select one or more transforms. CGM menu **Snap → Closest World Orient → Z** aims the closest local axis at world +Z. Toolbox radio **X** or **Y**, then the button, uses that axis (menu pick updates the same optionVar). **`ikOrientToWorld`** rebuild still parents a **`worldOrient`** group and leaves the control’s world rotate unchanged.

```python
import cgm.core.cgm_General as cgmGEN
import cgm.core.lib.snap_utils as SNAP
import cgm.core.tools.lib.snap_calls as SNAPCALLS
import cgm.core.tools.lib.tool_chunks as UICHUNKS
import cgm.core.tools.snapTools as SNAPTOOLS
import cgm.core.mrs.lib.builder_utils as BUILDERUTILS
cgmGEN._reloadMod(SNAP)
cgmGEN._reloadMod(SNAPCALLS)
cgmGEN._reloadMod(UICHUNKS)
cgmGEN._reloadMod(SNAPTOOLS)
cgmGEN._reloadMod(BUILDERUTILS)
```

**Status**: Code in tree — Maya verify (reopen CGM menu and relaunch toolbox after reload)

---

### October 30, 2026 — Scene tmp cleanup: every `*_MRSbatch.py`

**What**: Query/Clean (`find_tmpFiles`) already matched `_MRSbatch.py` and `_batch.py`. Hits were stored by basename, so a second `rig_MRSbatch.py` in another folder replaced the first path. Query listed one file and Clean deleted one. Hits are keyed by full path (suffix matches and the long `.ma` / `.mb` junk in the same walk). A missing path token on a walked root no longer raises before the report or delete. Scene project-column Query called `self.self.directory` and raised before the walk; it now passes `self.directory`, same as Clean.

**Files**:
- EXTENDED: [`os_Utils.py`](../../../cgmToolsPy3/cgm/core/cgmPy/os_Utils.py) — `find_tmpFiles` full-path keys; `break` on first suffix; skip the debug path slice when `_base` is not in the tokens
- EXTENDED: [`Scene.py`](../../../cgmToolsPy3/cgm/core/mrs/Scene.py) — project-column Query uses `self.directory`

**Verify in Maya**: Reload `os_Utils`, then `scene_utils`, then relaunch Scene (Query is built with the project column). Content with the same scene name in several folders (`rig_MRSbatch.py`) → Query lists every path; Clean removes all of them.

```python
import cgm.core.cgm_General as cgmGEN
import cgm.core.cgmPy.os_Utils as CGMOS
import cgm.core.mrs.lib.scene_utils as SCENEUTILS
cgmGEN._reloadMod(CGMOS)
cgmGEN._reloadMod(SCENEUTILS)
```

**Status**: Code in tree — Maya verify

---

### October 30, 2026 — Segment `buildEnd` (dag skin tip) + dag end `followIK` orient frame

**What**: **Segment** block gains Limb-parity **`buildEnd`** = **`dag`** \| **`joint`** (prerig UI; **`simple`** profile default **`dag`**). **`dag`** drops the terminal **`moduleJoint`** in **`skeleton_build`** but keeps tip **`jointHelper`** for prerig / **`ikEndHandle`**. **`rig_dataBuffer`** sets **`b_ikNeedEnd`** when **`buildEnd=dag`** and **`jointHelpers` > `moduleJoints`**; **`rig_skeleton`** appends tip **ikEnd** joint (limb-style). **`followParentBank`** mid position uses **`jointHelpers[-2]`** when **`buildEnd=dag`**. **`buildEnd=joint`**: FK cast cull for **`shapes_fromCast`** (last target popped). Legacy **`hasEndJoint`** is not migrated — use **`buildEnd`**.

**End `followIK` (module `rig_frame`, bezier + spline):**

| **`buildEnd`** | End follow wiring |
|----------------|-------------------|
| **`joint`** | **`segment_ik_spline_orient_follow_setup`** on **`ml_ikJoints[-1]`** + solver **`mIKSplineEnd`** (unchanged). |
| **`dag`** | **`segment_ik_end_orient_follow_setup`** — same pattern as hips base **`segment_ik_base_orient_follow_setup`**: **`{moduleEnd}_ikOrientFrame`** under **module-end ik joint** (parent of appended **ikEnd**); **`followIK`** orient blend on the **frame**, not on the ik chain joint directly; **`ml_ikBlendUse`** module-end index → orient frame. Solver / **`ml_ikUse`** tip unchanged. |

Direct orient on the appended **ikEnd** or **`mIKSplineEnd`** span does not work for **`dag`** — artists need the orient-frame path.

**Files**:
- EXTENDED: [`segment.py`](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/segment.py) — attrs, **`skeleton_build`** / **`skeleton_check`**, **`rig_dataBuffer`**, **`rig_skeleton`** **`b_ikNeedEnd`**, **`rig_frame`** follow branch
- EXTENDED: [`bezier_ik_block_utils.py`](../../../cgmToolsPy3/cgm/core/mrs/lib/bezier_ik_block_utils.py) — **`segment_ik_end_orient_follow_setup`**; **`segment_ik_spline_orient_follow_create_parts`** (create-only helper for manual wiring tests)

**Verify in Maya**: Segment **`buildEnd=dag`**, **`ikSetup`** bezier or spline, **`tipEnd`** (or config that sets **`b_ikNeedEnd`**) → step **`rig_skeleton`** (ik chain + ribbon drivers on full **`ikJoints[-1]`** tip); full build → end **`controlIK.followIK`** drives **`*_ikOrientFrame`** on module-end ik joint; stretch / IK solve unchanged on **`ml_ikUse`**. Toggle **`buildEnd=joint`** → end follow returns to spline skin-joint setup.

```python
import cgm.core.cgm_General as cgmGEN
import cgm.core.mrs.lib.bezier_ik_block_utils as BEZIERIKBLOCK
import cgm.core.mrs.blocks.organic.segment as SEGMENT
cgmGEN._reloadMod(BEZIERIKBLOCK)
cgmGEN._reloadMod(SEGMENT)
# MRS module rebuild from prerig after toggling buildEnd
```

**Status**: Code in tree — Maya verify (dag end **`followIK`** + stretch at base; no ribbon **`indices`** change)

---

### October 28, 2026 — Segment / Head prerig POC (multi-shape + local attachToCurve)

**What**: Segment **prerig** (`create_jointHelpers`) failed when **`drivenCrv_trackCurve`** or prerig **`drivenCurve`** (post-**`rebuildCurve(ch=1)`**) had **multiple** nurbs shapes on one transform — **`nurbs_curve_shape_get`** raised, **`create_pointOnInfoNode`** returned **`False`**, **`asMeta(False)`** crashed. Head uses the same prerig track stack.

**Files**:
- EXTENDED: [`curve_Utils.py`](../../../cgmToolsPy3/cgm/core/lib/curve_Utils.py) — **`nurbs_curve_shape_get`**: skip **`intermediateObject`** shapes; warn + use first non-intermediate when more than one remain (full-path connect unchanged)
- EXTENDED: [`segment.py`](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/segment.py), [`head.py`](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/head.py) — local **`attachToCurve`**: POC from resolved **`mShape.mNode`**; fail loud if POC missing; segment IK track **`mShape`** via **`nurbs_curve_shape_get(mCrv)`**

**Root cause** (prerig):
- Form/prerig **`rebuildCurve(..., ch=1)`** on **`drivenCurve`** leaves intermediate + output nurbs on the same transform — old resolver counted both and hard-failed
- **Segment/Head** duplicated **`attachToCurve`** (not **`BLOCKSHAPES`**) and previously called **`create_pointOnInfoNode(mCrv.mNode)`** even when callers passed explicit **`mShape`**

**Remaining friction** (not changed this pass):
- **Brow / muzzle / eye / hand** — inline **`create_pointOnInfoNode(mJointTrack.mNode)`** / **`mCrv.mNode`** (benefit from choke-point fix; no **`asMeta(False)`** guard)
- **Head** prerig IK **`mShape`** still from **`getShapes()[0]`** at one call site — prefer **`nurbs_curve_shape_get`** for parity with segment

**Verify in Maya**: Spine **segment** block → prerig after reload; duplicate/mirror + form sub shapers; **head** **`neckBuild`** prerig joint helpers + IK mid on **`drivenCrv_trackCurve`**.

**Status**: Code in tree — Maya verify segment + head prerig; Reload **`curve_Utils`** + block module

---

### October 27, 2026 — Muzzle teeth proxy geo (form+, separate upr/lwr)

**What**: Muzzle blocks support **user** upper and lower teeth proxy meshes via Builder **Teeth Proxy Geo** menus (form state and above). Separate `teethUprMeshProxy` / `teethLwrMeshProxy` msgLists and geo groups; prerig parentConstraints to teeth DagHelpers; `build_proxyMesh` skins each duplicate to the matching teeth joint only.

**Files**:
- EXTENDED: `cgm/core/mrs/blocks/organic/muzzle.py` — `teethProxyGeo_*`, `_muzzle_build_teeth_proxy_pieces_for_slot`, `uiBuilderMenu`
- DOC: `Features/Feature_MRSMeshCreation.md` — muzzle teeth proxy subsection + checklist

**Verify in Maya**: Form+ → Builder add geo per jaw; prerig with teeth simple → groups follow handles; rig + puppet mesh → upr/lwr skinned to correct joints.

**Status**: Code in tree — Maya verify

---

### October 13, 2026 — Send To Build: skip open-scene checks unless paths match

**What**: Scene **Send To Build** queues a browser file into MRS Build (`ui_toStandAlone.l_files`). **Build** no longer runs interactive rig prechecks or dirty-save gating against the wrong open scene. When the queued path **matches** the open scene (`loc` / `sn`, `normpath`), behavior is unchanged (prechecks + dirty prompt). Batch still opens the queued file in mayapy via `process_blocks_rig`.

**Files**:
- EXTENDED: `cgm/core/mrs/Builder.py` — `ui_toStandAlone.uiFunc_process`: resolve queue before prechecks; `open_matches_queue`; `skip_prechecks` when queue ≠ open path; gate `fileDirtyCheck` on match only

**Decisions**:
- Infer match from `l_files` + path compare — no Scene-side flag
- Empty MRS Build queue (shelf) still falls back to current scene → prechecks + dirty when paths align

**Verify in Maya**: (1) open A, Send To Build on B → Build without precheck abort from A; (2) open B, Send To Build on B → prechecks + dirty if modified; (3) shelf MRS Build, empty queue → unchanged.

**Status**: Code in tree — Maya verify matrix above

---

### October 19, 2026 — Scene: Send To Build menu off for `*_BUILD` scenes + popup crash fix

**What**: RMB **Send To Build** uses `en=False` when the selected row or `versionFile` is an MRS `*_BUILD` output (`is_mrs_build_output_scene`). **Do not** rebuild the file-list `MelPopupMenu` inside `pmc` — crashes Maya on menu item click; toggle `en` only in `pmc`, rebuild popup on selection change.

**Files**:
- EXTENDED: `cgm/core/mrs/lib/batch_utils.py` — `is_mrs_build_output_scene`
- EXTENDED: `cgm/core/mrs/Scene.py` — `_wireFileListScrollSelect`, `_scene_send_to_build_menu_enabled`, `_scene_resolve_list_file_path`
- DOC: [`Features/Feature_CgmToolUI.md`](../../Features/Feature_CgmToolUI.md) — file-list popup lifecycle, Send To Build, pitfalls

**Status**: Maya-verified — reload Scene + `batch_utils`

---

### October 13, 2026 — Scene browser: mixed set + type navigation

**What**: Fixes template **`arm/`** (and similar) where a **set** folder has both variation **subdirectories** (e.g. **`bezierSimple/`**) and a **loose** rig `.mb` at the same level. Browser had been using **set-level mixed** rules from the Oct 9 pass: variation scroll **folders only**, loose scenes in **Version** — so **`Mickey_arm_template_01.mb`** appeared one column too deep while **`+ bezierSimple/`** sat alone in Variation. **Set-level mixed** now lists **dirs + Maya files together in Variation**; **Version** only when a **variation subfolder** is selected (scenes inside that folder). **Type-level mixed** under **`path_subType`** (dirs + loose files at subtype root) stays in **Sets**; guards stop **`path_set`** resolving to the subtype root (stale/empty selection) and skip auto-cascade into child columns until the artist picks a Sets row.

**Files**:
- EXTENDED: `cgm/core/mrs/Scene.py` — **`_path_is_subtype_root`**; **`path_set`** empty-token + subtype-root rejection; **`hasVariant`** false at subtype root; **`LoadSubTypeList`** uses **`_dir_children_dirs`** / **`_dir_maya_files`**, deselect + no cascade when type mixed; **`LoadVariationList`** appends loose Maya files when **`_dir_is_mixed(path_set)`**, skips version load at mixed set root; **`LoadVersionList`** / **`_version_column_should_show`** — version only for variation **subdir** paths, not set-root loose files

**Features**:
- **Sets** (`template` → **`+ arm/`** / base / tail): unchanged — child folders of **`path_subType`**
- **Variation** ( **`arm/`** selected): **`+ bezierSimple/`** + **`Mickey_arm_template_01.mb`** in one scroll ( **`meta/`** still subject to **`dirMask`** )
- **Version**: populated only after selecting a variation **directory** (versions under that folder), not for loose files beside variation folders at set root

**Decisions**:
- Align **set-level mixed** UX with **type-level mixed** (siblings at one depth in one column), not “folders in Variation / files in Version”
- **`path_set == path_subType`** is never a valid set selection when **`hasSub`** — prevents subtype children being promoted to variation tier

**Verify in Maya**: Scene → **`template`** asset → Sets **`+ arm/`** → Variation shows **`bezierSimple`** + arm template `.mb`; Version empty until **`bezierSimple`** (or other var folder) selected; **Reload Dependencies** or relaunch Scene after sync.

**Status**: Code in tree — Maya verify on AnimShare/export template paths

---

### October 9, 2026 — Limb roll segment mid IK (`segmentMidIKSetup`)

**What**: Per-roll **Limb** mid IK controls (`controlSegMidIK_{i}`) get the same follow vocabulary as Segment/Head spine mids, but wired **per roll segment** (not full-chain). Artists split **create** vs **follow** with **`segmentMidIKControl`** vs **`segmentMidIKSetup`**. Roll segment **`IK.ribbon` / `IK.curve`** gain **`squashSkipAim`** + **`setupAimScale`** parity with segment/head.  
**Files**:
- EXTENDED: `cgm/core/mrs/blocks/organic/limb.py` — **`segmentMidIKSetup`** enum (`ribbon`, **`ribbonLive`**, `prntConstraint`, `linearTrack`, `cubicTrack`); **`squashSkipAim`**; **`rig_segments`** (`skipAim`, influences vs follow setup); **`rig_dataBuffer`** (`sectionSpans` for ribbonLive)
- EXTENDED: `cgm/core/mrs/lib/rigFrame_utils.py` — **`limb_segment_mid`** (localized mid follow; track modes use **`CORERIG.create_at`** + **`BLOCKSHAPES.attachToCurve`** on segment boundary **`ml_handleJoints`**, not spine **`segment_mid`**)
- EXTENDED: `cgm/core/mrs/lib/block_utils.py`, `shared_dat.py` — block UI vis for **`segmentMidIKSetup`** / **`squashSkipAim`**
- EXTENDED: `Features/Feature_MRSWiring.md` — Limb segment mid IK contract

**Features**:
- **`segmentMidIKControl`**: mid control + seg mid helpers; mid in roll ribbon **influences** even when **`segmentMidIKSetup`** = **`none`**
- **`segmentMidIKSetup`**: optional follow — ribbon / live ribbon (seg-end live drivers, **`sectionSpans`** default 2) / parentConstraint / linear or cubic track along roll handle pair
- **`squashSkipAim`**: passed to per-roll **`IK.ribbon`** and **`IK.curve`** like segment/head; **`setupAimScale`** when **`segmentStretchBy`** is scale
- **`segmentType` ribbonLive** on limb: **`liveSurface`** on main roll ribbon build

**Decisions**:
- Limb attr name **`segmentMidIKSetup`** (not **`ikMidSetup`**) — sorts with **`segmentMidIKControl`** in rig UI; segment/head keep **`ikMidSetup`**
- No extra seg-mid **dyn-parent** pass in limb **`rig_cleanUp`** (not requested; differs from segment spine mid dyn modes)
- Track curves use **ordered segment handle joints** (roll index `i` → `i+1`), mids attach with **`param`** — same pattern as segment prerig **`attachToCurve`**

**Status**: Code in tree — Maya verify: leg/arm with **`numRoll`**, each **`segmentMidIKSetup`** mode; **`none`** still deforms via influences; **`squashSkipAim`** toggle vs segment; reload **`limb`** + **`rigFrame_utils`** after sync

---

### October 9, 2026 — Handle proxy materials + proxy cap/root documentation

**What**: Optional handle-block control to **skip cgm proxy shaders** on user/imported proxy geo; document **`proxyGeoCap`** (open-end close) vs **`proxyGeoRoot`** (segment/limb base ball/loft).  
**Files**:
- EXTENDED: `cgm/core/mrs/blocks/simple/handle.py` — bool **`proxySetColorAdded`** (default **`True`**); gate **`color_mesh`** / **`colorControl`** / **`mHandleFactory.color`** on proxy geo only; **`d_attrStateMask['proxySurface']`**
- EXTENDED: `cgm/core/mrs/lib/block_utils.py` — **`block_proxy_skip_shader_assignment`**; **`block_puppet_mesh_self_colored`** includes handle when **`proxySetColorAdded`** off
- EXTENDED: `cgm/core/mrs/lib/shared_dat.py` — **`proxySetColorAdded`** in **`proxySurface`** UI list + **`_d_attrsTo_make`**
- EXTENDED: `Features/Feature_MRSMeshCreation.md` — cap vs root table, handle/segment attr guide, checklist

**Features**:
- **`proxySetColorAdded` on** (default): existing behavior — form **`proxyHelper`**, Proxy Geo Add, module/puppet proxy mesh, and batch **`puppetMesh_colorGeo`** assign cgm proxy shaders
- **`proxySetColorAdded` off**: keep source materials; rig **control** colors unchanged
- **`proxyGeoCap`**: **`none`** vs **`both`** — handle **`polyCloseBorder`** after cast/tessellate; segment/limb/head use **`proxy_geo_cap_enabled`** / segment cap helpers in **`block_utils`**
- **`proxyGeoRoot`**: segment default **`loft`** in **`d_defaultSettings`** — not forced on; **`none`** disables root geo in **`build_proxyMesh`** → **`mesh_proxyCreate`**

**Decisions**:
- Inverted naming vs early draft **`proxyNoColorAdded`** — positive flag **`proxySetColorAdded`** default **on**
- Root base on segments is **profile/default driven**, not “always on”

**Status**: Code in tree — reload **`block_utils`** + **`handle`**; attr verify on existing handle blocks; Maya-verify textured Proxy Geo + **`proxyGeoCap none`** on cast props

---

### October 9, 2026 — Scene browser navigation (filesystem depth)

**What**: Scene asset browser columns now follow **what is on disk** under the current type/set path instead of project **`hasSub`** flags. Fixes type-only layouts (`asset/type/*.ma`), mixed folders + loose scenes at the same level, and cases where the version column was forced open or files were listed in the wrong column.  
**Files**:
- EXTENDED: `cgm/core/mrs/Scene.py` — `hasSub` / `hasVariant` / `HasSub()` walk `_dir_children_dirs` (+ project `hasVariant: false` only); type-only files in panel 2 (`subTypeSearchList` via `LoadVersionList`); `_version_column_should_show` (`not hasSub` → no version column); variation list **dirs only**; mixed set loads root scenes in version column without auto-picking variation; `_republish_navigation_lists`, `_navigate_to_scene_*`, `_export_selection_directory` / `_mel_set_project_safe`; `LoadPreviousSelection` + `SetSubType` / `buildAssetForm` column gating; `uiFunc_showAllFiles` reload scope
- EXTENDED: `Features/Feature_CgmToolUI.md` — navigation depth table + revision history

**Features**:
- **asset / type / file** — type menu (panel 2) + file scroll; version panel hidden
- **asset / type / set / …** — sets column when type folder has subdirs; version and optional variation from selection
- **Mixed** — loose `.ma` and subfolders at **type** level: dirs + files in **Sets**; at **set** level (Oct 13): dirs + files in **Variation**; **Version** only inside selected variation subfolder *(Oct 9 had set-root loose files in Version — revised)*
- **Export Selection** — starting directory aligned with save-here (`path_set` when applicable)

**Decisions**:
- Do **not** use project **`hasSub`** for column layout; **`hasVariant: false`** in project content still disables variation tier
- Type-only layout must not hide panel 2 scroll (type menu always on panel 2)

**Status**: Code in tree — reload Scene UI from shelf after sync; verify type-only, set-only files, and mixed folders

---

### October 9, 2026 — Segment `followParentBank` (parent pivot bank)

**What**: Port Limb digit **follow parent bank** rig to organic **Segment** blocks — child modules can bank to parent **`pivotResultDriver`** and blend with parent FK/IK like Limb fingers. Bank anchored on Segment **`rigRoot`** (not **`limbRoot`**). Works with FK-only or IK Segment builds.  
**Files**:
- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py` — block attr **`followParentBank`** (default **`False`**); **`rig_dataBuffer`** (`b_followParentBank`, parent pivot in **`ml_dynParentsAbove`**); skeleton / shapes / controls; **`rig_followParentBankSetup`** after **`rig_frame`**; **`rig_cleanUp`** bank drivers on rig root, first FK, **`controlIK`**, **`controlIKBase`**
- EXTENDED: `Features/Feature_MRSWiring.md` — Segment bank contract (defaults, build table, space UI aliases)
- EXTENDED: `AGENTS.md` — MRS wiring item points at bank build paths

**Features**:
- **Activation**: block **`followParentBank`** on + parent module **`rigNull.pivotResultDriver`**
- **rigNull plugs**: `followParentBankJoints`, `controlFollowParentBank`, `bankParentFKDriver`, `bankParentIKDriver`; settings **`visParentBank`**
- **Space / follow UI**: parent pivot shows as **`{partName}_PivotResult`** (via **`ml_dynParentsAbove`**); blended bank space shows as **`followParentBank`** when parent **`settings.result_FKon` / `result_IKon`** exist
- **Bugfix**: local **`pivotResultDriver`** dyn-parent insert used list meta — now **`getMessageAsMeta`**

**Decisions**:
- Segment default **`followParentBank=False`** (opt in); Limb digit profiles stay default **on**
- No shared `mrs/lib` extract yet — parity copy from Limb **`rig_pivotSetup`** bank block

**Status**: Code in tree — Maya verify: Segment child under Limb/handle with pivot; FK-only and ribbon IK; reload **`segment`** module + full module rebuild

#### cgmMeta hierarchy — `fullPath` when `asMeta`
**What**: **`getAllChildren`** (alias **`getDescendents`**) and other DAG hierarchy getters defaulted to short **`listRelatives`** names while **`asMeta=True`**; force **`fullPath=True`** on the Maya query whenever results are wrapped as meta (unambiguous **`validateObjArg`** / **`validateObjListArg`**).  
**Files**:
- EXTENDED: `cgm/core/cgm_Meta.py` — **`_hierarchyQueryFullPath`**; wired on **`cgmObject`** (**`getParent`**, **`getParents`**, **`getSiblings`**, **`getChildren`**, **`getDescendents`** / **`getAllChildren`**, **`getShapes`**, **`getListPathTo`**) and **`cgmNode`** (**`getParent`**, **`getSiblings`**); **`doName(nameChildren=True)`** uses **`descendents_get(..., fullPath=True)`**
- EXTENDED: `Features/Feature_CgmMetaAPI.md` — hierarchy table + **2026-10-09** revision
- EXTENDED: `.claude/rules/meta-runtime.md` — **`asMeta`** + **`fullPath`** contract
- EXTENDED: `cgm/core/examples/help_cgmObject.py` — **`getAllChildren`** examples

**Features**:
- **`asMeta=True`**: Maya query always long paths; **`fullPath`** kw ignored for the **`TRANS.*`** call
- **`asMeta=False`**: unchanged — e.g. **`getAllChildren()`** still short names by default; **`getChildren()`** still long by default

**Decisions**:
- Centralize in **`_hierarchyQueryFullPath`** at meta layer (not per-caller **`fullPath=True`** in MRS blocks)

**Status**: Code complete — **`import cgm.core as CGM; CGM._reload()`** in Maya

---

### October 7, 2026 — MRS body (scaleSetup dyn-parent, pivot naming)
> **Agent note:** Keep **one** `### October 7, 2026` day block. Add or extend **`####`** subsections below; do **not** replace sibling subsections or delete prior Oct 7 notes.

**Day status**: In progress — Maya verify arm/prop handle attach **end** → wrist; digit builds on temp bypass until finger attach stable.

#### scaleSetup dyn-parent — shared helpers + first rollout (head / segment / handle / limb)
**What**: With block **scaleSetup** on, improve dyn-parent defaults and parent lists on body blocks (started on **head** rigRoot vs part driver).  
**Files**: `cgm/core/mrs/lib/builder_utils.py`, `head.py`, `segment.py`, `handle.py`, `limb.py`

**Features**:
- **`scaleSetup_scaleSpacePuppetDefault`** — when scaleSetup + dyn parent scale mode **space** (and not **parentToDriver**), default **scaleSpace** to **puppet**
- **`scaleSetup_dynParentDefaultIndex`** + **`_scaleSetup_dynParentModeInt`** — set **space** / **orientTo** / **follow** from block **root_dynParentMode** / **dynParentMode** (not dyn group default alone)
- **rigRoot** (scaleSetup): default enum toward **parent-module** driver slot (index **1** after part driver) without reordering parent list; **limb** later experiment keeps rigRoot **scaleSpace** at **0** on scaleSetup
  - Superseded for the limb root (2026-12-29): see [Branch_Fall26.md](../Branch_Fall26.md).
- **IK / FK / mid** (not rigRoot): **`ml_baseDynParents.append(mRoot)`** + **`LISTS.get_noDuplicates`** on composed lists; **`ml_endDynParents.insert(0, mRoot)`** unchanged pattern
- **Limb rigRoot**: extend **ml_dynParentsAbove** when **b_scaleSetupDynSpace** or **root_dynParentScaleMode == space**
- **Handle**: **scaleSetup** on **mHandle** + **rigRoot** when present; **orientTo** / **follow** use block mode attrs

**Decisions**:
- Do **not** prepend **mRoot** onto rigRoot’s own parent list (rigRoot stays part-driver-first)
- Index **1** default is **rigRoot-only**; IK/FK use **{part}_root** on base lists instead

**Status**: Code in tree — verify per block profile in Maya

#### scaleSetup dyn-parent — attachPoint-aware rigRoot / handle defaults
Superseded for the limb root (2026-12-29): see [Branch_Fall26.md](../Branch_Fall26.md).  
**What**: Default **space** / **orientTo** / **follow** from block **attachPoint** against parent-driver menu (shoulder, wrist, limb root on arm, etc.).  
**Files**: `builder_utils.py` (**`scaleSetup_dynParentDefaultIndexFromAttach`**, **`_scaleSetup_attach_driver_target`**, **`_scaleSetup_walk_parent_nondigit_driver_point`**); callers in head/segment/handle/limb **rig_cleanUp**

**Features**:
- Resolve enum index on **rebuilt** **`mDynGroup.msgList_get('dynParents')`** (not pre-dedupe Python build list)
- **Child** modules (prop **handle**, digit under arm): **`mModule.get_driverPoint`** / walk to first non-**digit** parent
- **Non-digit limb rigRoot**: own **rigJoints** base/end → **masterGroup** / **dynParentGroup** when attach maps to local chain
- **end** attach → wrist: prefer driver-point match; fallback **second** slot in **ml_dynParentsAbove** enum order (not last / limb root)
- Avoid stale **`md_dynTargetsParent['end']`** (overwritten in **`get_dynParentTargetsDat`** parent loop)
- If this module has its own **cog** **`rigRoot`** (**`addCog`** handle or cog-named rigRoot), default to that slot when it appears in the control’s parent list — **not** a parent module’s cog from **`ml_dynParentsAbove`**

**Status**: In progress — finger **end** was defaulting to shoulder (index 1); digit path still tuning

#### Pivot result null — module naming + wiring
**What**: Pivot **result** driver nulls include module **partName**; document create/wire path for artists and agents.  
**Files**: `handle.py` (**`rig_frame`**), `segment.py`, `limb.py` (two IK paths); **`block_utils.pivots_setup`** unchanged

**Features**:
- **`cgmName`** **`{partName}_pivotResult`**, **`cgmAlias`** **`{partName}_PivotResult`**
- **Handle**: **`pivotHelper`** in prerig → result null in **`rig_frame`** → **`pivotResultDriver`** → **`pivots_setup(..., pivotResult=...)`** → parented **`mLastParent`**
- **One DAG transform** (message name “driver” is historical); limb **ball** **ikEnd** may use zero **`mPivotResultDriven`** between driver and setup
- Rebuild module for new outliner names

**Status**: Code complete — Maya verify naming on new builds

#### Digit limb — temp skip scaleSetup dyn-space (`b_scaleSetupDynSpace`)
**What**: Ship finger/toe **digit** rigs without scaleSetup dyn-parent / scaleSpace pass while attach defaults are unstable.  
**Files**: `limb.py` — **`_LIMB_TEMP_SKIP_SCALE_SETUP_DIGIT`** (default **True**)

**Features**:
- **`rig_dataBuffer`**: **`b_scaleSetupDynSpace = False`** when **`rigSetup == digit`**; **`b_scaleSetup`** unchanged (squash/stretch, scale blend, toe/ball scale constraints)
- **rig_cleanUp** dyn-parent paths use **`b_scaleSetupDynSpace`** (not **`b_scaleSetup`**) for attach index, **mRoot** on base lists, IK/FK dedupe, scaleSetup-only rigRoot extras

**Decisions**: Set toggle **False** and remove gate when digit **attach end → wrist** is Maya-verified

**Status**: Active temp gate

#### block_utils — datList_validate `None` count guard
**What**: Builder **Edit datList** (and similar) no longer crashes when `checkAttr` (e.g. `numControls`) is missing or unset.  
**Files**: `block_utils.py` — coerce `len_needed` to `int` with fallbacks in **`datList_validate`** / **`nameList_validate`**

**Status**: Code in tree — reload MRS backend in Maya

#### Handle proxy mesh — geoOnly / geoAdd + Proxy Geo unlock
**What**: Handle **proxyType** paths for user-only vs cast+user proxy mesh; imported **Proxy Geo** duplicates unlock override attrs before proxy coloring.  
**Files**: `handle.py` (**`_handle_build_proxy_meshes`**, **`proxyGeo_add`** / **`proxyGeo_replace`**); `shared_dat.py` — **`proxyType`** **`geoAdd`** (legacy **`comboMesh`** → **`geoAdd`** via **`_handle_normalize_proxy_type`**)

**Features**:
- **`geoOnly`** / **`proxyShape` geoOnly**: mesh from **Proxy Geo** only (`proxyMeshGeo` / **`proxyGeoGroup`** / `*_proxyGeo`); skips cast loft/tessellate and **`proxyHelper`** form geo
- **`geoAdd`**: cast proxy + user Proxy Geo duplicates (replaces **`comboMesh`**)
- **`_proxy_geo_unlock_for_edit`**: DAG unlock + **`ATTR.break_connection`** + unlock **`overrideEnabled`** (and related override plugs) on transform + shapes before **`CORERIG.colorControl`** — fixes locked/connected attrs on referenced/imported geo

**Decisions**:
- Handle finalize stays **`polyCloseBorder`** after tessellate (**`_handle_proxy_finalize_mesh`**) — limb/segment Block Mesh caps use separate open-loft + end-cap helpers in **`block_utils`**

**Status**: Code in tree — Maya verify Proxy Geo add/replace on production props; **core reload** if **`proxyType`** enum changed on disk

#### Puppet / module proxy mesh — unify, normals, limb proxy return
**What**: Puppet mesh join across handle skinned geo + limb module proxies; reduce false inside-out flips on unified fingers; limb proxy list return + cap/normal ordering.  
**Files**: `block_utils.py` (**`puppetMesh_create`**, **`create_simpleLoftMesh`**, **`mesh_proxyCreate`**, **`proxy_mesh_cap_simple_loft_ends`**); `puppet_utils.py`; `limb.py` (**`build_proxyMesh`**); `geo_Utils.py`

**Features**:
- **`puppetMesh_create`**: **`polyUniteSkinned`** on handle **`ml_skinned`** + limb **`ml_proxy`**; **`polyUnite(...)[0]`** when validating unite result
- **`limb.build_proxyMesh`**: return **`ml_segProxy`** after **`msgList_connect('proxyMesh')`**
- **`mesh_proxyCreate`**: **`GEO.normalCheck`** after segment caps + **`match_transform`**
- **`GEO.is_reversed`**: unit normal via **`MATH.mag`** (not **`normalizeList`**); skip degenerate vectors; slight ray origin offset for thin tubes
- Unified puppet path: **`puppetMesh_normalCheck`** on handle skinned pre-unite only — avoid re-flipping limb pieces already checked in **`mesh_proxyCreate`** / module **`build_proxyMesh`**

**Status**: Code in tree — Maya verify full puppet mesh (fingers + handle + limbs); limb **Block Mesh** end caps

#### Form / prerig track curves — full-path POC wiring
**What**: Fix track locators on the **wrong** curve when multiple blocks share form (duplicate/mirror) and fix prerig **POC** failures on curves with **rebuild history** (intermediate shapes).  
**Files**: [`curve_Utils.py`](../../../cgmToolsPy3/cgm/core/lib/curve_Utils.py) (`nurbs_curve_shape_get`, **`create_pointOnInfoNode`**); [`blockShapes_utils.py`](../../../cgmToolsPy3/cgm/core/mrs/lib/blockShapes_utils.py) (**`attachToCurve`** / **`attachHandleToCurve`**); [`constraint_utils.py`](../../../cgmToolsPy3/cgm/core/rig/constraint_utils.py) (**`attach_toCurveTrack`**); [`segment.py`](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/segment.py) / [`head.py`](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/head.py) (local **`attachToCurve`**); form via **`block_utils.form_segment`** / **`limb.py`**

**Features**:
- **`nurbs_curve_shape_get`**: single **non-intermediate** nurbsCurve **long DAG path**; skips **`intermediateObject`** (post-**`rebuildCurve`** history)
- **`create_pointOnInfoNode`**: **`inputCurve`** = full-path **`worldSpace[0]`** only
- **`BLOCKSHAPES.attachToCurve`**: POC from resolved **`mShape`**; **`trackCurve`** message unchanged
- **Segment/Head prerig**: joint helpers on **`drivenCurve`** + IK mids on **`{p_nameBase}_drivenCrv_trackCurve`**; explicit POC failure if node creation fails

**Root cause** (debug / agent context):
- Short-plug **`inputCurve`** → wrong curve when **two+** form setups in scene (**`trackCurve`** message does not drive POC)
- **`getUParamOnCurve`** used full-path shapes (param sane, wire wrong)
- **Prerig**: **`rebuildCurve(ch=1)`** on **`drivenCurve`** → two nurbs shapes counted → hard error before intermediate filter (Oct 28)
- **`p_nameBase` / `seg_*_trackCrv` transform renames** — Outliner clarity only

**Decisions**:
- Correctness = full-path shape plugs at POC boundary
- **Existing scenes** keep stale POC until **re-form** / rebuild form null (or re-prerig joint helpers); no auto-repair on **`blockDat_load`**
- Long-term: route segment/head **`attachToCurve`** through **`BLOCKSHAPES`** to avoid drift

**Status**: Code in tree — Maya-verify form (dual block + sub shapers) + **segment/head prerig**; Reload Dependencies after **`curve_Utils`** / **`blockShapes_utils`** / block **`segment`** / **`head`**

#### MRS Builder — scene-load block list refresh
**What**: Retained **mrsBuilder** window now refreshes the left **Rigblocks** scroll list when Maya fires **SceneOpened** (File → Open / New) without closing Builder.  
**Files**: `cgm/core/mrs/Builder.py`; doc note in [`Feature_CgmToolUI.md`](../../Features/Feature_CgmToolUI.md)

**Features**:
- **`setSceneChangeCB`** in **`ui.insert_init`** (same pattern as **setTools**, **cgmDynSimTool** — zoo **`baseMelUI`** → Maya **`scriptJob`** parented to the window)
- **`uiFunc_on_scene_change`**: boundary log → **`mc.evalDeferred(..., lp=True)`** so the new scene DAG exists before **`BLOCKGEN.get_uiScollList_dat`**
- **`uiFunc_refresh_blocks_after_scene_open`**: **`uiFunc_block_clearActive()`** (clear active block, inspector, **`mActive`**) + **`BlockScrollList.rebuild()`**; fallback rebuild on error

**Decisions**:
- Clear active block + right panel on scene change (not list-only refresh) — avoids stale meta on deleted nodes
- Child windows (**blockEditor** / **picker**) out of scope; main Builder list is the file-open contract

**Status**: Code in tree — Maya verify: keep Builder open → Open/New scene → list matches new scene; relaunch Builder or reload MRS if session had old **`Builder.py`**

#### BlockCreate — helpers survive scene open/new
**What**: Retained **BlockCreate** window lost its block helpers after File → Open / New (`Helpers : No helpers found. Reinitialize.` on **Build**) — it held `mDag` / `ml_helpers` meta from the previous scene and never re-read **`mrsHelpers`**.  
**Files**: `cgm/core/mrs/Builder.py` (`ui_createBlock`), `cgm/core/mrs/Helpers.py` (`uiFunc_helper_build`); doc note in [`Feature_CgmToolUI.md`](../../Features/Feature_CgmToolUI.md)

**Features**:
- **`setSceneChangeCB`** in **`ui_createBlock.insert_init`** → **`uiFunc_on_scene_change`** → **`mc.evalDeferred(..., lp=True)`** → **`uiFunc_refresh_helpers_after_scene_open`**
- Refresh clears stale handles, rebinds **`mrsHelpers`** + msgList only if the node exists, updates the Helpers readout; no name-pattern fallback search on scene open
- **`uiFunc_helper_build`** re-syncs from **`mrsHelpers`** (`helpers_ui_update_registered(syncFromDag=True)`) before checking, and validates each helper with **`mc.objExists`**

**Status**: Code in tree — Maya verify: keep BlockCreate open → Initialize helpers → save → New scene (readout 0) → reopen saved scene (readout N) → Build. Relaunch BlockCreate after reloading `Builder.py` (old window has no scene callback)

#### Head block — neck form shaper aim + ribbonLive segment rig
**What**: Head **neck** form setup matches **Segment** shaper aim attrs and **`block_utils.form_segment`** kwargs; neck **`rig_segments`** ribbon dict aligned with **Segment** so **ribbonLive** + squash/aim-scale no longer fails in **`IK.ribbon`** (`scaleZ` connect).  
**Files**: `head.py` (form state mask, `d_attrsToMake` / defaults, neck **`form_segment`** call, **`rig_segments`**); `ik_utils.py` — arcLength per-joint squash loop hardening

**Features**:
- **Form** (when **`neckBuild`**): block attrs **`formAim`**, **`shapersAim`**, **`shapersAimUp`** (same enums/defaults as segment: simple / chain / handle); exposed on form state + box/simple profile masks; passed into **`UTILS.form_segment`** with **`neckShapers`** / **`neckSubShapers`** and **`orientNeckHelper`**
- **`rig_segments`**: always **`settingsControl`** = **`mRigNull.settings`**; **`parentDeformTo`** = **`scaleRoot`** / **`rigRoot`**; **`driverSetup`** from **`ribbonAim`**; **`extendEnds`** from **`ribbonExtendEnds`**; explicit **`setupAimScale`** true/false from **`segmentStretchBy`**; **`ribbonConnectBy`**; guts vis on seg measure curve; **`IK`** reload before call
- **`d_squashStretch`**: **`additiveScaleEnds`** from **`scaleSetup`** commented out on head (matches segment — avoids fighting live-surface aim scale)
- **`ik_utils`**: reset **`l_argBuild`** per joint in arcLength squash loop; **`mPlug_aimResult`** fallback when extra squash on but aim scale off; guard **`scaleZ`** connect when aim plug missing

**Root cause** (ribbonLive failure):
- Neck **`form_segment`** previously used **`form_segment`** defaults (`formAim`/`shapersAim` **`toEnd`**) — no artist-facing aim enums
- Neck ribbon **`_d`** drifted from segment: conditional settings, **`mDeformNull`** parent, **`additiveScaleEnds`** on when **`scaleSetup`**, missing explicit **`setupAimScale=False`** for translate stretch → **`mPlug_aimResult`** could be **`None`** at **`doConnectOut(..., scaleZ)`**

**Status**: Code in tree — Maya verify: head with **`neckBuild`**, **`segmentType`** **ribbonLive**, squash on; re-form neck then full rig rebuild; reload **`ik_utils`** + head block module (or core reload) if session stale

#### TD shell — rig attr flags (toolbox + cgm menu)
**What**: Quick **dagLock** / **dagUnlock** and standard transform **hide/unhide** on selection via existing **`cgmObject.dagLock`** and **`setAttrFlags`** — surfaced in **cgmToolbox** and **cgm → Rigging Utils**.  
**Files**: `cgm/core/lib/rigging_utils.py` — **`dag_lock`**, **`standard_attrs_hide`**, **`standard_attrs_unhide`**; `cgm/core/tools/toolbox.py` — Rigging **Flags:** row; `cgm/core/tools/lib/tool_chunks.py` — **`uiSection_riggingUtils`** **Flags** submenu

**Features**:
- **dagLock** / **dagUnlock** — **`cgmObject.dagLock(True/False)`** on tx–sz + v (TD context **`each`**)
- **Hide Std** — **`setAttrFlags()`** defaults (lock + hide standard transforms)
- **Unhide Std** — **`setAttrFlags(lock=False, visible=True, keyable=True)`**
- Toolbox layout: **Flags:** row directly under **Group:** (before **Attr:**)
- Menu: **Rigging Utils → Flags →** same four items

**Status**: Code in tree — relaunch toolbox / rebuild cgm menu to pick up UI

#### TD shell — Query distance results on status line
**What**: **cgm → Query → Distance** measurement readouts use **`log.warning`** instead of **`print`** so results show on Maya’s status line (e.g. **`|Arc length.each| >> 45.42…`**).  
**Files**: `cgm/core/tools/markingMenus/lib/contextual_utils.py` — **`func_process`** **`resultWarning`** kwarg (popped before backend call); `tool_chunks.py` — **`uiSection_distance`** passes **`resultWarning=True`** on Sum, Ordered, Arc length, Near/Far queries (not **Surface Nodes** create)

**Decisions**:
- Opt-in per menu callback — other **`func_process`** callers unchanged
- Same message format as prior **`print`** lines; only logging channel changes

**Status**: Code in tree — rebuild cgm menu or reload **`contextual_utils`** + **`tool_chunks`** in session

---

### September 22, 2026 - Scene category/subtype popup crash defer
**What**: Scene header **category** and **subtype** popups defer **`SetCategory`** / **`SetSubType`** (same Qt reentrancy pattern as **Projects** / **Recent** **`LoadProject`** defer — Sep 21).

**Files**:
- EXTENDED: `cgm/core/mrs/Scene.py` — deferred popup handlers

**Status**: Code in tree — Maya verify category + subtype header swap (no hard crash)

### September 22, 2026 - Preset dats drop ``name``
**What**: `.cgmSimHairDat` / HairShape / Cloth / Nucleus no longer store `name` — library identity is the filename. Capture/write omit it; read strips legacy `name`. **Setup** `.cgmSimChainSetup` still uses `name` / `baseName`. Stripped from shipped library files under `cgm/cgmDat/sim/`.

**Files**:
- EXTENDED: `cgm/core/lib/simChain_dat.py` — `_empty_dat` / capture / read/write; `_preset_log_label` for logs
- EXTENDED: `cgm/cgmDat/sim/**` — removed `name` from preset JSONs
- EXTENDED: `cgm/core/tests/test_coreLib/test_SIMCHAIN.py`
- DOCS: `Features/Feature_DynSimTool.md`

**Status**: Code complete

### September 22, 2026 - Hair systems basename rename
**What**: Details **Hair systems** rows get an editable basename field (Enter applies). Renames the hairSystem transform to `{name}_hairSys` via module helper; rejects empty / duplicate names among registered systems; refreshes Create → Hair system labels.

**Files**:
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — `hair_system_name_token`, `hair_system_set_name`
- EXTENDED: `cgm/core/tools/dynFKTool.py` — per-row MelTextField + `uiFunc_apply_hair_system_name`
- DOCS: `Features/Feature_DynSimTool.md`

**Features**:
- Basename token (strips `_hairSys`); Enter → `{token}_hairSys`
- Default label still marks which row is setup default

**Status**: Maya-verified

### September 21, 2026 - Library SaveDir / SearchDir split
**What**: Library UIs (cgmDynSimTool **Presets**, MRS **Library**) split directory mode into **SaveDir** (single radio for write target) and **SearchDir** (per-root checkboxes for load scan). Both SearchDir roots on → collective presets; duplicate keys show both with ` [dev]` / ` [workspace]` labels. Shared helpers in `cgm_Dat`; sim scan via `get_library_rows` / multi-mode options. Generic File → StartDir unchanged.

**Files**:
- EXTENDED: `cgm/core/cgm_Dat.py` — `library_options_merge`, `get_ext_options_multi`, `uiMenu_addLibrarySaveSearchDirs`
- EXTENDED: `cgm/core/lib/simChain_dat.py` — multi-mode `get_library_options` / `get_library_rows`
- EXTENDED: `cgm/core/tools/dynFKTool.py` — Presets SaveDir/SearchDir; saves use SaveDir OV (`cgmDynSimTool_libraryDirMode`); Search OVs `cgmDynSimTool_librarySearch_dev` / `_workspace`
- EXTENDED: `cgm/core/mrs/MRSDat.py` — Library menu same split + collective Found list
- DOCS: `Features/Feature_DynSimTool.md`

**Features**:
- **SaveDir** — where Save / Capture dat dialogs open (`dev` | `workspace`)
- **SearchDir** — bools per root; collective Load menus; collision labels `name [mode]`; cannot disable both
- Apply-by-filepath so duplicate names from different roots stay distinct

**Decisions**:
- Library UIs only this pass — File → StartDir unchanged
- Default SearchDir both on; SaveDir migrates prior single-mode OV

**Status**: Maya-verified — SaveDir=workspace save dialog; SearchDir both on with labeled duplicates; cannot disable both SearchDirs

### September 1, 2026 - Eye prerig fix + muzzle constraint weights
**What**: First Face26 commit — eye prerig uses the shared `mParent` handle contract; muzzle drops stale nostril influence target and normalizes pointConstraint weights by distance before corner bias.  
**Files**:
- EXTENDED: `cgm/core/mrs/blocks/organic/eye.py` — `create_lidHandle`: `mStateNull` → `mParent`; remove unused `numLidLwrShapers` / `numLidUprShapers` defaults; blendshape weight attrs via `mc.listAttr(..., '.weight')` (no `cgm.lib.deformers`)
- EXTENDED: `cgm/core/mrs/blocks/organic/muzzle.py` — remove `nostril` from lip-corner influence target loop; `DIST.get_normalizedWeightsByDistanceToObj` before hardcoded corner weight tweak

**Features**:
- Eye lid handle creation matches `blockShapes_utils` parent kw (`mParent`)
- Muzzle lip-corner pointConstraint weights distance-normalized, then corner bias (`targetWeights[0] = 1.25`)

**Decisions**:
- Nostril removed from automatic lip-corner influence list (was pulling unrelated targets)
- Weight normalization lives in rig build (not a shared constraint helper yet)

**Status**: Code complete — Maya verify: eye prerig lid handles parent correctly; muzzle rebuild with lip-corner influences

---

### September 1, 2026 - Merge jburton/AnimData
**What**: Brought AnimData branch into Face26 for shared release (`26.09.01.01`). AnimClip / mrsAnimClip work is tracked on [`Branch_AnimData.md`](../Branch_AnimData.md), not duplicated here.  
**Status**: Merge complete

---

### September 2, 2026 - prntConstraint lip mid-follow mode
**What**: Dedicated `lipMidFollowSetup == 'prntConstraint'` path on muzzle; default enum extended with `pntConstraint`; fallback path splits parentConstraint into point+orient; lip-aim block moved under prntConstraint branch (deduped).  
**Files**:
- EXTENDED: `cgm/core/cgm_General.py` — `__BRANCH` = `FaceRigging26`
- EXTENDED: `cgm/core/mrs/blocks/organic/muzzle.py` — `lipMidFollowSetup` enum `ribbon:prntConstraint:pntConstraint:parent`; new `prntConstraint` rig path (corner/center influences + parentConstraint + aim); else path uses `pointConstraint` + `orientConstraint`

**Features**:
- **prntConstraint**: mid lip handles parent to follow null, constrained to two of three influences (left vs right chain); mid-handle aim was per-joint along chain **until Oct 2026** (now **`lipMidAim`**)
- **pntConstraint** (default fallback when not ribbon/parent/prntConstraint): point + orient split instead of parentConstraint
- Enum order documents available modes for artists/TAs

**Decisions**:
- prntConstraint originally kept aim setup inside its branch; **superseded** by shared **`lipMidAim`** gate (see Oct 28, 2026 entry)
- Debug `pprint` removed from prntConstraint / pntConstraint follow loops when **`lipMidAim`** landed

**Status**: Code complete — Maya verify: rebuild muzzle with `lipMidFollowSetup` = `prntConstraint` vs `pntConstraint` vs `ribbon`

---

### October 28, 2026 - `lipMidAim` rig attr (mid lip handle aim)
**What**: Mid side lip **control** aim along the lip chain is no longer implicit on the `prntConstraint` follow path only. New rig bool **`lipMidAim`** (default **True**) gates that aim setup; when off, follow modes unchanged and corner influence aim unchanged. When on, aim runs after **any** `lipMidFollowSetup` mode (`ribbon`, `parent`, `prntConstraint`, `pntConstraint`). Removed debug `pprint` from prntConstraint / pntConstraint follow loops.

**Files**:
- EXTENDED: [`cgm/core/mrs/blocks/organic/muzzle.py`](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/muzzle.py) — `d_attrStateMask['rig']`, `d_attrsToMake`, `d_defaultSettings`; `rig_frame` shared `if mBlock.lipMidAim:` block after follow branches

**Features**:
- **`lipMidAim`**: rig-phase UI next to **`lipMidFollowSetup`**; default on preserves prior prntConstraint + aim behavior
- **`lipMidFollowSetup`**: follow only (ribbon surface, parent, parentConstraint, or point+orient split) — no embedded mid-handle aim

**Decisions**:
- Corner `uprInfluence` / `lwrInfluence` aim stays always on (not gated by `lipMidAim`)
- Prerig lip **driver** aim (~skeleton pass) unchanged — rig controls only
- Ship target: **cgmToolsPy3** (`muzzle.py`); sync legacy `cgmTools` checkout only if still in use locally

**Status**: Code complete — Maya verify: each follow mode × `lipMidAim` on/off; `CGM._reload()` if rig attr missing on block

---

### September 2, 2026 - Merge origin/jburton/SpringCleaning
**What**: Pulled lib→core migration into Face26 so facial blocks build on current `cgm.core` APIs (no live `cgm.lib` in touched paths). Full migration timeline: [`Branch_SpringCleaning.md`](Branch_SpringCleaning.md).  
**Notable for facial callers**: `ModuleControlFactory` / `ModuleShapeCaster` use `CORERIG.group_me` and `CORERIG.shapeParent_in_place`; eye blendshape queries use `mc.listAttr`.  
**Status**: Merge complete

---

### September 2, 2026 - Face proxy / puppet mesh pipeline
**What**: Configurable face-block mesh pipeline — `proxyBuild` toggles colored proxy mesh vs skinned puppet mesh; batch and puppet utils route per block instead of forcing all face blocks through unskinned proxy dupes. Muzzle/brow/eye `build_proxyMesh` refactored with `simpleMeshMode` / `puppetMeshMode`; puppet duplicates copy skin. Build output path helper + Scene send-to-build P4 prepare. Brow final mesh respects `numSplit_u` / `numSplit_v`.  
**Files**:
- EXTENDED: `cgm/core/mrs/blocks/organic/muzzle.py` — `meshBuild` / `proxyBuild` attrs; `create_simpleMesh`; `build_proxyMesh` puppet/module/simpleMeshMode split; skin copy on puppet dup
- EXTENDED: `cgm/core/mrs/blocks/organic/brow.py` — same proxy attrs + mesh refactor; `get_meshFromNurbs` `mode='general'` (uses `numSplit_u` / `numSplit_v`)
- EXTENDED: `cgm/core/mrs/blocks/organic/eye.py` — same proxy attrs + mesh refactor; `create_simpleMesh` calls module `build_proxyMesh` (not `self.build_proxyMesh`)
- EXTENDED: `cgm/core/mrs/lib/block_utils.py` — `block_proxy_mesh_flow`; `puppetMesh_create` separates skinned vs proxy unify paths
- EXTENDED: `cgm/core/mrs/lib/puppet_utils.py` — `proxyMesh_verify` skips face blocks when `proxyBuild` off; matching `puppetMesh_create` routing
- EXTENDED: `cgm/core/mrs/lib/shared_dat.py` — `proxyBuild` in proxySurface UI group
- EXTENDED: `cgm/core/mrs/lib/batch_utils.py` — `resolve_build_output_path` (`*_BUILD.mb` beside version file)
- EXTENDED: `cgm/core/mrs/Scene.py` — `SendToBuild`: `PATHUTIL.prepare_maya_scene_for_save` on existing BUILD output before opening MRS Build

**Features**:
- **`proxyBuild` off** (default on muzzle/brow/eye): batch step 1 skips module proxy; step 2 builds **skinned puppet mesh** via `create_simpleMesh`
- **`proxyBuild` on**: module `proxyMesh` + puppet `puppetProxyMesh` (skin copied to dupes)
- **`meshBuild`**: master on/off for any mesh on the block (default on for face blocks)
- Mixed puppet unify: skinned pieces `polyUniteSkinned`, proxy pieces `polyUnite` (no global `skin=False` override on batch `proxy=True`)
- Brow tessellation: form preview and final mesh both driven by block `numSplit_u` / `numSplit_v` (was hardcoded 3×3 via `get_meshFromNurbs` default mode)

**Decisions**:
- Face blocks follow limb-style `proxyBuild` gate on module proxy; puppet skinned path is the default artist workflow
- Eye `create_simpleMesh` must call module-level `build_proxyMesh(self, …)` — Red9 meta has no `build_proxyMesh` attr on the block node
- Eye lid tessellation uses `get_meshFromNurbs` `mode='general'` (`numLidSplit_u` / `numLidSplit_v`) — matched brow

**Status**: Code complete — Maya verify: Edna muzzle/brow batch post with `proxyBuild` off; brow density via `numSplit_u` / `numSplit_v`

---

### September 3, 2026 - Proxy/puppet mesh normals, shaders, skin-unify routing, timing logs
**What**: Harden face proxy/puppet mesh output — flip inside-out tessellation via `GEO.normalCheck`, apply limb-style proxy shaders through shared helpers, and skip per-block proxy flow when batch skin-unify is active. Centralize human-readable elapsed-time formatting for batch/rig logs.  
**Files**:
- EXTENDED: `cgm/core/cgm_General.py` — `get_timeString`, `get_timeLogString` (e.g. `21m 9.9s`; raw seconds appended when ≥ 1 min)
- EXTENDED: `cgm/core/mrs/lib/batch_utils.py` — post-process time reports + total time use `get_timeString` / `get_timeLogString`
- EXTENDED: `cgm/core/mrs/RigBlocks.py` — contextual rig timing via `get_timeString`
- EXTENDED: `cgm/core/mrs/lib/block_utils.py` — `puppetMesh_normalCheck`, `puppetMesh_colorGeo` (`get_side` + `CORERIG.color_mesh`, `'center'` when side is `none`/empty); `GEO` / `TRANS` imports; `puppetMesh_create` calls helpers after `create_simpleMesh`; `_blockProxyFlow` gated with `and not _skinUnify`; `create_simpleMesh` runs `GEO.normalCheck` on loft output
- EXTENDED: `cgm/core/mrs/lib/puppet_utils.py` — same helper usage + skin-unify proxy skip (mirrors `block_utils`)
- EXTENDED: `cgm/core/mrs/blocks/organic/muzzle.py` — `GEO.normalCheck` after `nurbsToPoly`; proxy vis uses `CORERIG.color_mesh` (not `colorControl`)
- EXTENDED: `cgm/core/mrs/blocks/organic/brow.py` — proxy vis `_wireProxyVis`: `CORERIG.color_mesh` + `'center'` side fallback
- EXTENDED: `cgm/core/mrs/blocks/organic/eye.py` — lid proxy mesh shader via `CORERIG.color_mesh` + `'center'` side fallback

**Features**:
- **`puppetMesh_normalCheck`**: per-shape `GEO.normalCheck` after puppet/simple mesh creation (inside-out nurbs tessellation fix)
- **`puppetMesh_colorGeo`**: shared proxy shader path — `CORERIG.color_mesh(..., proxy=True)` with block side (or `'center'`)
- **Skin-unify**: `block_proxy_mesh_flow` / `verify_proxyMesh` skipped when `skin=True` (unified skinned puppet path only)
- **Timing logs**: batch post-process step reports and totals use human-readable durations

**Decisions**:
- Proxy/puppet display shaders match limb/segment — `color_mesh` + `proxy=True`, not `colorControl`
- Unknown / empty block `side` → `'center'` for shader lookup (same pattern as `_wireProxyVis` on face blocks)
- Skin-unify and per-block proxy dup are mutually exclusive in `puppetMesh_create`

**Status**: Code complete — Maya verify: batch post skin-unify puppet mesh (normals + side-colored geo); proxyBuild on path still uses `color_mesh`; batch timing log readability

---

### September 4, 2026 - geoGroup stability + Feature_MRSMeshCreation doc
**What**: Intermittent loss of puppet `geoGroup` during `puppetMesh_create` when head `neckBuild` ran internal `polyUniteSkinned` on meshes parented under geoGroup. Safe puppet mesh delete/unite filters; `puppet_geoGroup_get`; head keeps intermediate geo at world until final parent. Feature doc captures full mesh contract.  
**Files**:
- EXTENDED: `cgm/core/mrs/blocks/organic/head.py` — `create_simpleMesh`: no intermediate parent to geoGroup; cleanup guards
- EXTENDED: `cgm/core/mrs/lib/block_utils.py` — `puppet_geoGroup_get`, `puppet_mesh_filter_nodes`, `puppet_mesh_delete_existing`
- EXTENDED: `cgm/core/mrs/lib/puppet_utils.py` — same helpers via `BLOCKUTILS`
- ADDED: `Features/Feature_MRSMeshCreation.md` — design contract for proxy/puppet/skinned mesh

**Status**: Maya-verified — geoGroup stable on repeat puppet mesh create with `neckBuild`

---

---

---

### September 9, 2026 - cgmSimChain setup dat (Phase 2)
**What**: **`SimChainSetup`** (`.cgmSimChainSetup`) captures a full cgmDynFK recipe (mapped nucleus/cloth/hair, chain targets, options, optional `presetRefs`) and re-wires the setup when scene nodes still exist.  
**Files**:
- EXTENDED: `cgm/core/lib/simChain_dat.py` — `SimChainSetup`, `resolve_library_filepath`, `apply_preset_ref`, setup library scan
- EXTENDED: `cgm/core/tools/dynFKTool.py` — **Presets → Setups**, **File → Capture Setup Dat**, **Tools → Apply Setup Dat**
- EXTENDED: `cgm/core/tests/test_coreLib/test_SIMCHAIN.py` — setup schema + library resolve tests
- EXTENDED: `Features/Feature_DynSimTool.md` — Phase 2 setup contract

**Features**:
- **Capture**: loaded cgmDynFK → JSON under `cgmDat/sim/setups/`
- **Apply**: find/create setup → map nodes → rebuild hair/clothAttach chains → apply `presetRefs`
- **Library**: **Presets → Setups** dev scan (parallel to preset Library)

**Status**: Code complete — Maya verify: capture setup on production rig → reload scene → Apply Setup Dat

---

### September 9, 2026 - cgmSimChain dat presets (Phase 1)
**What**: cgmSimChain preset **file** transport — `SimHairDat` / `SimClothDat` / `SimNucleusDat` under `cgm/cgmDat/sim/`. Library scan + Save/Load in dynFKTool; dict apply via `profile_apply_section`. *(Artist menu cutover to library-only: September 10, 2026.)*  
**Files**:
- ADDED: `cgm/core/lib/simChain_dat.py` — dat classes, capture/apply, library scan, `seed_dev_library()`
- EXTENDED: `cgm/core/lib/nCloth_utils.py` — `profile_apply_section()` for nc/n dict apply
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — `profile_apply_section()` for hs/n dict apply
- EXTENDED: `cgm/core/tools/dynFKTool.py` — Presets → Library, File Load/Save/Apply Dat; Library submenu rebuild fix (no `MelMenuItem.clear`)
- ADDED: `cgm/cgmDat/sim/{hair,cloth,nucleus}/*.cgmSim*Dat` — seed presets (bob, bangs_firm, cotton, solver_balanced, wind_calm)
- ADDED: `cgm/core/tests/test_coreLib/test_SIMCHAIN.py` — seed read, module export, JSON round-trip
- EXTENDED: `Features/Feature_DynSimTool.md` — dat preset contract + Phase 2 setup stub

**Features**:
- **Library**: dev scan of `cgmDat/sim` (BlockConfig-style keys e.g. `hair.bob`)
- **Capture/Save**: selection → dat file under kind folder
- **Apply**: reuses skip-list, base seed, gravity remap from Feature_DynSimTool preset contract

**Decisions**:
- Phase 1 = preset attrs only; Phase 2 = `.cgmSimChainSetup` full setup re-wire (schema stub in feature doc)
- Layered fabric+solver remains two dat applies (cloth dat, nucleus dat)
- Library menu populates when **Presets** opens; fresh `MelMenuItem` submenu — never `.clear()` on submenu items

**Status**: Maya-verified — Library load/apply, File Save/Load, capture round-trip; parity with Python Presets menu on test setups

---

### September 9, 2026 - cgmSimChain dynFK segment length + hair/cloth presets
**What**: Hair dynamic chains now match joint spacing on inCurve/outCurve; new **`bob`** / **`bangs_firm`** hair-feel presets and nCloth fabric **`bangs_firm`** for firm short-panel / cage cloth attach. Introduced **`CURVES.polyline_length_fractions`** for chord-length POC placement.  
**Files**:
- EXTENDED: `cgm/core/lib/curve_Utils.py` — **`polyline_length_fractions`**: 0–1 cumulative fractions along a polyline (joint spacing → `turnOnPercentage` POC params)
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — **`chain_create_hair`**: **`curveLinear`** inCurve (was cubic EP); POC nodes use **`parameter` + `turnOnPercentage`** from joint fractions (not `getUParamOnCurve` on extended curve); **`skinCluster`** on full joint chain (was root-only **`bindSkin`**); **`extendEnd` default `False`**; **`extendStart` / `extendEnd`** use explicit `None` handling (falsy `False` no longer overridden by instance defaults); manual **`upSetup`** no longer appends extend CV when **`extendEnd`** is off
- EXTENDED: `cgm/core/presets/cgmDynFK_presets.py` — presets **`bob`**, **`bangs_firm`**; **`d_profileKind`** entries (`hair`)
- EXTENDED: `cgm/core/presets/cgmNCloth_presets.py` — fabric preset **`bangs_firm`** (high stretch/compression, soft bend, moderate damp, subtle **`inputMeshAttract`**); **`d_profileKind`** entry (`fabric`)
- EXTENDED: `Features/Feature_DynSimTool.md` — hair **segment length** contract; bob / bangs / firm-cloth attach patterns; nCloth input-attract anti-pattern

**Features**:
- **Segment length**: linear inCurve through joint CVs; full-chain skin; locators sample outCurve at joint-length ratios
- **Hair feel**: **`bob`** (chin-length volume); **`bangs_firm`** (forehead fringe — root-heavy attract/stiffness)
- **Cloth feel**: **`bangs_firm`** nc — stretch 120 / compression 80 / bend 0.25 / damp 1.0 / mass 0.6 / input attract 0.08 (head-follow panels; not high input lock)

**Decisions**:
- Firm short cloth / hair cages: stretch+compression high, bend relatively low, damp moderate, **`inputMeshAttract` subtle** — high input attract locks rest mesh and kills head follow
- Ponytail-style tip overshoot remains opt-in via **`extendEnd=True`** (script/API); not default on **`chain_create_hair`**

**Status**: Code complete — Maya verify: dynFK chain joint spacing vs inCurve; add chain to **existing** hairSys; **Presets → Hair** `bob` / `bangs_firm`; **Presets → Cloth** `bangs_firm` + nucleus solver on head-follow cage

---

### September 11, 2026 - Hair bind order, post-MCD rebuild, follicle sampling options
**What**: Fixes **Make Dynamic Chain** when adding a hair chain to an **existing** `cgmDynFK` / hairSys (Edna bang + hairTip). Skins inCurve **before** `makeCurvesDynamic`; post-MCD **rebuilds** linear inCurve from joint positions, wires **`follicle.startPosition`**, rebinds skin, **syncs outCurve at rest**. Default follicle **`sampleDensity=1`** (CV-matched collision segments); optional **Fixed segment length** in Create **Options**. Create panel separates hair vs cloth attach with **Cloth Options** header row.
**Files**:
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — ... **last-joint forward tangent aim** when **`extendEnd=False`** (tip **`+fwd`**, aim = tip + tangent × segment length)
- EXTENDED: `cgm/core/tools/dynFKTool.py` — Create layout (hair first, **Cloth Options** header); **Options → Fixed segment length** + segment length field (readable inactive styling per **Feature_CgmToolUI**)
- EXTENDED: `cgm/core/lib/simChain_dat.py` — capture/apply **`fixedSegmentLength`**, **`follicleSegmentLength`**, **`surfaceTrack`** for `clothAttach` only
- EXTENDED: `Features/Feature_DynSimTool.md` — bind-order contract, follicle sampling default vs optional, outCurve rest sync, troubleshooting + verification checklist
- EXTENDED: `Features/Feature_CgmToolUI.md` — disabled **`MelTextField`** anti-pattern on dark template rows

**Features**:
- **Add-to-existing hairSys**: no `inCrv.worldSpace` / skinCluster failure; frame-0 **inCrv** / **outCrv** match joint chain after rebuild
- **Follicle sampling default**: **`fixedSegmentLength=off`**, **`sampleDensity=1`** — one collision segment per inCurve CV / joint span
- **Follicle sampling optional**: Create **Options → Fixed segment length** → **`fixedSegmentLength=on`**, **`segmentLength=1.0`** (scene units)
- **Collision viz finer than joints**: shared hairSystem **`extraBendLinks`** / **`subSegments`** (e.g. **`bob`** preset) — expected; tune on hairSystem AE

**Decisions**:
- **`startPosition`** reads inCurve **`worldSpace`** — inCrv must remain on **chain grp**, not reparented under follicle with **`relative=True`**
- Follicle placement follows rig via **`parentConstraint(mo=True)`** after root joint → follicle parent; no manual follicle snap to root joint
- Fixed 1-unit collision sampling is **opt-in** at build time (not default)
- **Last-joint aim**: when **`extendEnd=False`**, tip **`+fwd`** aim null = tip POC + outCurve tangent × last segment length (same aim axis as interior joints)

**Status**: Code complete — Maya verify: fresh chain + add chain to existing Edna hair setup; frame 0 curve/joint alignment; optional fixed segment length toggle

---

### September 14, 2026 - Hair follow: Spline IK default + Legacy POC
**What**: New default **Spline IK** hair follow (follicle-driven **outCrv**, duplicate **driven** joint chain + **`ik_utils.spline`**, locators parented under driven joints). **Legacy** POC/aim on **outCrv** remains opt-in (**Create Options → Follow mode → Legacy**); chains without **`hairFollowMode`** still rebuild as legacy. Create **Options** add **In curve degree** / **Out curve degree**; spline rebuild uses **`follicle_set_input_curve`** and **`follicle_regenerate_out_curve`** (no forced in→out CV match).
**Files**:
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — follicle I/O helpers, **`chain_rebuild_spline_follow`**, **`chain_rebuild_hair`**, spline follow build/teardown
- EXTENDED: `cgm/core/tools/dynFKTool.py` — Create Options follow mode + degrees; Details **Rebuild Chain** vs **Rebuild Locators**
- EXTENDED: `cgm/core/lib/simChain_dat.py` — capture/apply **`hairFollowMode`**, **`inCurveDegree`**, **`outCurveDegree`**
- EXTENDED: `Features/Feature_DynSimTool.md` — **Hair follow modes** section

**Status**: Code complete — Maya verify per Feature doc checklist (spline default, degrees, rebuild chain, legacy parity)

---

### September 22, 2026 - Scene category / subtype popup hard crash fix
**What**: Maya hard crash when swapping **asset category** or **subtype** via the Scene browser header popup buttons (Character / Environment / … and animation / rig / …). Same Qt reentrancy class as Projects switch and list Refresh/Delete: popup called `SetCategory` / `SetSubType` synchronously, which clears/rebuilds asset + sets/variation/version columns (`ra=True`) and runs `buildAssetForm` while the menu was still active.  
**Files**:
- EXTENDED: `cgm/core/mrs/Scene.py` — category + subtype popup items use `_defer_ui(SetCategory|SetSubType, …)`; subtype Create/Rename utils deferred
- EXTENDED: `Features/Feature_CgmToolUI.md` — category/subtype popup pitfall

**Status**: Code complete — Maya verify: swap category and subtype headers repeatedly; Create/Rename subtype from header menu

**See also**: Sept 21 project-switch entry; [`Feature_CgmToolUI.md`](../../Features/Feature_CgmToolUI.md)

---

### September 21, 2026 - Scene project switch hard crash fix
**What**: Maya hard crash when switching projects from Scene **Projects** menu (or File → **Recent**). Same Qt reentrancy class as browser popup Refresh/Delete: menu callback ran `LoadProject` synchronously, which cleared all four browser columns (`clear()` → `ra=True`) and ran `uiProject_refreshDisplay` (list rebuilds, `setProject`/`openWorkspace`, scriptUI menu clear) while the menu was still active. Crash stack typically Qt → ExtensionLayer → CommandEngine → python.  
**Files**:
- EXTENDED: `cgm/core/mrs/Scene.py` — Projects + Recent menu items use `_defer_ui(LoadProject, path)`; `LoadProject` guards `b_selCommandOn` + `deselectAll` before column clear
- EXTENDED: `Features/Feature_CgmToolUI.md` — project-switch pitfall (defer + clear guard)

**Fix**:
- Defer project load so the menu closes before list/UI mutation
- Defense in depth on initial column clear (match `_refresh_searchable_display`)

**Status**: Code complete — Maya verify: Projects + Recent switch (incl. scriptUI / different content roots)

**See also**: [`Feature_CgmToolUI.md`](../../Features/Feature_CgmToolUI.md) (popup + `ra=True` pitfall)

---

### September 21, 2026 - Sim preset dats drop meta block
**What**: `.cgmSim*Dat` / `.cgmSimChainSetup` no longer store `meta` (user / date / scene / sourceNode). Capture and write omit it; read strips legacy `meta`. Stripped from 25 library files under `cgm/cgmDat/sim/` (19 already clean).  
**Files**:
- EXTENDED: `cgm/core/lib/simChain_dat.py` — `_empty_dat` / `_build_dat` / setup capture; read/write `pop('meta')`
- EXTENDED: `cgm/cgmDat/sim/**` — removed `meta` from hair / HairShape / cloth / nucleus / setups
- EXTENDED: `cgm/core/tests/test_coreLib/test_SIMCHAIN.py` — assert no meta on empty schema
- EXTENDED: `Features/Feature_SimChain.md` — JSON schema

**Status**: Code complete — library files have no `meta`; new Save Dat… writes without it

---

### September 21, 2026 - Hair feel allowlist + apply attr-change logs
**What**: Hair dat clean-seed / capture was treating **all non-shape** hs groups as feel — including **collisions**, turbulence, iterations/noise. Differential loads reset those to base and could apply structural keys (`bendModel`, …). Feel is now **`dynamicProperties` + `forces` only**; skip `bendModel` / `restLengthScale` / `bendAnisotropy` / `dynamicsWeight`; apply filters legacy dats; compound ramp keys normalized from JSON. Preset apply logs each change as **`attr: old >> new`** (hair / HairShape / cloth / nucleus) with set/changed counts.  
**Files**:
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — `d_attrMap_hs_feel_groups`, `l_skipHairFeelAttrs`, `hair_profile_filter_feel`, `_apply_profile_attr_dict`
- EXTENDED: `cgm/core/lib/nCloth_utils.py` — `_apply_attr_dict` old>>new lines
- EXTENDED: `cgm/core/lib/simChain_dat.py` — `SimHairDat.apply` uses feel filter
- EXTENDED: `Features/Feature_SimChain.md` — feel allowlist

**Status**: Code complete — Maya verify: load differential hair dat → collide/iterations unchanged; Script Editor shows `mass: 1 >> 8.5` style lines + dropped-key warnings

---

### September 21, 2026 - cgmSimChain Init Sim + preset apply isolation
**What**: Three related cgmSimChain fixes so setup create and preset loads stay section-isolated.

1. **Init Sim / header New** — `setup_sim_dynFK` passes `objs=[]`; `cgmDynFK.__init__` only falls back to Maya selection when `objs is None`. New setup = nucleus only (no auto hair chain from selection).
2. **Hair dat vs HairShape** — `.cgmSimHairDat` `clean=True` seeds **dynamic** `base.hs` only (was seeding full `base.hs` and resetting `hairWidth` / clump / `subSegments`). `.cgmSimHairShapeDat` drops dynamic feel keys on apply. Module `profile_load` hair kind matches.
3. **Cloth / nucleus / HairShape isolation** — cloth apply forced `fabric`→`nc`; nucleus library apply only `solver`/`wind` overlay (never utility/base full `base.n`); unknown nCloth kind = overlay only; cross-kind table in Feature doc.

**Files**:
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — selection guard; `_base_hs_seed_for_kind`; `hair_profile_partition_shape_only`; `profile_apply_section` / `profile_load`
- EXTENDED: `cgm/core/lib/nCloth_utils.py` — `profile_apply_section` unknown-kind overlay
- EXTENDED: `cgm/core/lib/simChain_dat.py` — `SimClothDat.apply` / `SimNucleusDat.apply` forced sections
- EXTENDED: `Features/Feature_SimChain.md` — Init Sim + hair/HairShape + cross-kind isolation

**Decisions**:
- `differential: true` is a **capture** flag only — apply boundaries are by `datKind` / `profileKind`, not by differential
- **Reset → Base** still full-resets nucleus + all hairSystems (intentional); does not touch cloth

**Status**: Code complete — Maya verify: joints selected → New (no chain); differential hair dat leaves `hairWidth`; cloth ↔ nucleus ↔ hair ↔ HairShape loads do not quash each other

---

### September 15, 2026 - cgmSimChain Details UX (refresh, rename, nested lists)
**What**: cgmSimChain header **refresh** re-reads the loaded setup from scene; per-chain **Name** field renames `chain_*_grp` and hair infrastructure via **`chain_set_name`**; Targets/Locators/Joints use zebra sub-header collapsibles under each chain frame.  
**Files**:
- EXTENDED: `cgm/core/tools/dynFKTool.py` — refresh icon (`refresh.png`), `uiFunc_refresh_loaded_setup`, chain Name row, nested list chrome
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — `chain_cgm_name`, module `chain_set_name(mDynFK, …)`, `_chain_rename_hair_infrastructure`
- EXTENDED: `Features/Feature_DynSimTool.md` — UI surface rows

**Status**: Code complete — Maya verify: refresh after scene edit; rename hair chain; collapse chain hides sub-lists; **Reload Dependencies** logs Red9 + **`cgm_Meta`** + **`dynamic_utils`**

**Docs**: **`Feature_CgmMetaAPI.md`** § Session reload (core **`CGM._reload`** for **`mClass`**); **`reload.md`** — no partial meta reload in tools

---

### September 15, 2026 - Multi hairSystem + Details dat presets
**What**: Per-chain **`mHairSysShape`** and setup **`msgList mHairSystems`**; Create **Hair system** (New / Default / registered); Details **Hair systems** block with per-shape **Load Dat** / **Save Hair Dat…** (same **`.cgmSimHairDat`** library as top **Presets** menu — Maya **`nodePreset`** removed from **`dynFKTool`**). Nucleus connect dedupe for playback perf when re-registering hair systems.  
**Files**:
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — hair registry, `chain_create_hair` modes, `hair_system_resolve_for_chain`, nucleus dedupe on register
- EXTENDED: `cgm/core/tools/dynFKTool.py` — hair system rows, `uiFunc_sim_dat_capture_save_for_target`, library-only preset option menus
- EXTENDED: `cgm/core/lib/simChain_dat.py` — `SimHairDat` per-target apply/capture; setup dat `hairSystems[]`
- EXTENDED: `Features/Feature_DynSimTool.md` — multi-hair patterns, UI surface, verification #25–28

**Status**: Code complete — Maya verify: two chains, two hairSystems, independent **Load Dat** per row; **Presets → Hair** still default-only

---

### September 18, 2026 - cgmDynSimTool load UX + Create/chain UI polish
**What**: **Load progress bar** on autoload (**LastDynFK**) and header **load selected** while **`uiFunc_update_details`** rebuilds (sync → **`get_dat()`** → setup/baking UI → per chain; cancel supported). **Create → Hair** layout aligned with chain **Build** rows; **Follicle** / **Hair system** use Project-style centered sub-headers (not nested frames). Per-chain **Targets** action row label (was Connect). Removed redundant per-chain **HairShape** collapsible (shape presets stay on **Details → Hair systems** menus).  
**Files**:
- EXTENDED: `cgm/core/tools/dynFKTool.py` — `_dynfk_progress_*`, **`with_progress`** on load/details; Create Hair + empty Details chrome
- EXTENDED: `Features/Feature_DynSimTool.md`, `Features/Feature_CgmToolUI.md`, `.claude/rules/ui-progress.md`

**Status**: Code complete — Maya verify: multi-chain autoload shows progress; refresh without bar; HairShape only on hair-system rows

---

### September 17, 2026 - cgmSimChain Details layout + File menu
**What**: Polish **cgmSimChain** Details/header UI to match **Project → Paths** row chrome: pinned AnimClip-style **status row** (help **`MelButton`** setup name + **set_25** load selected); map rows use **set_25** / **select** + read-only help status buttons (not `<<` or disabled text fields). Reorganize **Baking** (label + stretch separator: **All Inputs** / **All Targets**, **Connect All** / **Disconnect All**) and per-chain rows (**Build** + **Push Settings to Build Menu**; **Advanced twist** + end-joint on one row; **Input** / **Connect** / **Chain** action rows). **File** menu: load applies on pick, save captures setup; **Setup** menu removed (dock + relaunch under **File → Tool**); duplicate **Tools → Apply Setup Dat** removed.  
**Files**:
- EXTENDED: `cgm/core/tools/dynFKTool.py` — `uiBuild_setup_status_row`, `uiFunc_make_load_row`, baking + chain action layout, `uiFunc_chain_push_build_to_create_options` on Build row
- EXTENDED: `Features/Feature_DynSimTool.md` — UI surface table, layout chrome note, changelog

**Features**:
- Header **Dynamic Chain System** label + icon cluster (refresh, load selected, select, clear)
- Details nucleus/cloth/hair/register rows: `MelSeparator` h=3, padding 5, help status + map/select icons
- Per-chain **Rebuild** / **Delete** on **Chain** row; hair **Input → Bake**; **Connect** bake/connect/disconnect trio

**Decisions**:
- Map **values** = non-interactive help **`MelButton`** (same bgc family as header status), not `MelTextField` or instruction-template stretch labels
- **Push build → Create** folded into **Build** row as **Push Settings to Build Menu** (no separate push row)

**Status**: Code complete — Maya verify: map row spacing/icons; cloth status label refresh; baking + chain actions; push-to-create after **Reload Dependencies**

---

### September 14, 2026 - cgmSimChain hair create hardening (Maya-verified)
**What**: Face26 bang/fringe **Make Dynamic Chain** path stabilized after spline-default rollout: **`addEndJoint`** through ensure/skin/MCD; sim joints parented **root→tip**; spline **driven** chain from **duplicate sim root**; incomplete chains surfaced in Details; dev reload split (backend vs tool UI); **`mc.*`** accepts DAG **strings** only at API edge.  
**Files**:
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — `_hair_reparent_sim_chain_ordered`, sim **`p_parent`** create, `_hair_chain_integrity_missing`, `_dag_str` / follicle constraint driver strings, driven duplicate-root contract
- EXTENDED: `cgm/core/tools/dynFKTool.py` — broken-chain UI, **Push build → Create**, **Reload Dependencies** vs **Relaunch Tool**, **`getMessageAsMeta('mFollicle')`** on load
- EXTENDED: `Features/Feature_DynSimTool.md` — sim/driven contract, reload, broken chain, anti-patterns, checklist #21–22
- EXTENDED: `.claude/rules/maya-cmds.md`, `.claude/rules/meta-runtime.md` — **`asMeta=False`** / **`.mNode`** at **`mc.*`**

**Status**: ✅ Maya-verified — Edna 4-target bang + add end; spline IK past 3-joint gate; broken partial chain delete/recreate

---

### September 10, 2026 - cgmSimChain dat library (artist presets)
**What**: Shipped and tuned **`.cgmSim*Dat`** preset library under `cgm/cgmDat/sim/`; **Presets → Hair / Cloth / Nucleus** in dynFK now loads library files only (Python module menus removed). Capture fix for cloth/hair/nucleus from loaded setup **`mCloth`** / hair / nucleus messages. Hair and nucleus presets Maya-tuned on Edna test hair.  
**Files**:
- EXTENDED: `cgm/core/tools/dynFKTool.py` — library-first Presets menu; **Reset → Base**; `uiFunc_library_apply_by_name` (Details per-hair row dat menus added later — see Sept 15 multi hairSystem entry)
- EXTENDED: `cgm/core/lib/simChain_dat.py` — capture resolves mapped nodes from loaded cgmDynFK
- ADDED/EXTENDED: `cgm/cgmDat/sim/hair/*.cgmSimHairDat` — `bob`, **`bob_hold`**, `bangs_firm`, `shoulder`, `ponytail`, `long_flow`, `ribbon`, `tail`, **`tail_firm`**, `limb`, `rope` (+ user `bobTest` capture on disk)
- ADDED/EXTENDED: `cgm/cgmDat/sim/cloth/*.cgmSimClothDat` — Autodesk seeds: silk, chiffon, cotton, denim, leather, burlap; user `bangs_firm`, `bangs_2`
- ADDED/EXTENDED: `cgm/cgmDat/sim/nucleus/*.cgmSimNucleusDat` — `solver_balanced`, `solver_quality`, **`solver_high`**, `wind_calm`
- EXTENDED: `cgm/core/presets/cgmDynFK_presets.py` — synced **`bob`**, **`bob_hold`**, **`tail_firm`**, **`ponytail`** tuning; module header notes library is artist source
- EXTENDED: `cgm/core/tests/test_coreLib/test_SIMCHAIN.py` — library seed list + scan asserts
- EXTENDED: `Features/Feature_DynSimTool.md` — library-first UI, bob/bob_hold, solver tiers, verification checklist

**Features**:
- **Hair feel** (`.cgmSimHairDat`, `hs` only): **`bob`** = lively + blended hold; **`bob_hold`** = bobTest rest-shape; **`tail_firm`** vs legacy **`tail`**; retuned **`ponytail`**, **`ribbon`**
- **Cloth feel** (`.cgmSimClothDat`, `nc` only): material seeds + user bangs cloth dats
- **Nucleus sim** (`.cgmSimNucleusDat`, `n` only): **`solver_balanced`** → **`solver_quality`** → **`solver_high`**
- **Presets → Save * Dat…** — capture to library; **Query Settings** paste block for dat authoring
- **Section isolation**: hair dat never writes nucleus; cloth dat never writes nucleus; nucleus dat never writes hair/cloth

**Decisions**:
- Artist menu = dat library only; **`cgmDynFK_presets` / `cgmNCloth_presets`** kept for **`base`** seed + script `profile_load` / Query Settings diffs
- **`bobTest.cgmSimHairDat`** left as user capture; shipped equivalent is **`bob_hold`**
- Collision / `isDynamic` attrs omitted from library seeds — set in AE per scene

**Status**: Code complete — Maya verify: Edna **`bob`** / **`bob_hold`**; ponytail/ribbon/tail_firm on test chains; cloth + **`solver_high`** layered apply

---

## Deliverables

### Muzzle lip follow (in progress)
- [x] Distance-normalized lip-corner pointConstraint weights
- [x] Remove nostril from lip-corner influence targets
- [x] `prntConstraint` lip mid-follow rig path
- [x] `pntConstraint` split (point + orient) for default mid-follow
- [x] **`lipMidAim`** rig bool (default on) — mid side lip handle aim after any `lipMidFollowSetup` mode; corner influence aim unchanged
- [ ] Maya-verify `lipMidFollowSetup` modes × **`lipMidAim`** on/off on production muzzle profile
- [x] Remove debug `pprint` from prntConstraint / pntConstraint follow loops

### Eye block cleanup
- [x] `mParent` kw on lid handle creation (matches blockShapes_utils)
- [x] Drop unused lid shaper count defaults
- [x] Blendshape weight query without `cgm.lib.deformers`
- [x] `proxyBuild` / puppet mesh routing; `create_simpleMesh` module call fix
- [x] Eye lid tessellation — `get_meshFromNurbs` `general` mode (`numLidSplit_u` / `numLidSplit_v`)
- [ ] Broader eye rig constraint audit (if issues surface in production)

### Handle proxy geo + puppet unify (Oct 7–9)
- [x] **`geoOnly`** / **`geoAdd`** handle proxy paths; **`comboMesh`** → **`geoAdd`** normalize
- [x] **`_proxy_geo_unlock_for_edit`** before proxy geo **`colorControl`**
- [x] **`proxySetColorAdded`** (default on) — skip proxy/puppet geo shaders when off; batch **`puppetMesh_colorGeo`** via **`block_proxy_skip_shader_assignment`**
- [x] **`proxySetColorAdded`** on **`shared_dat`** **`proxySurface`** UI list
- [ ] Maya-verify **`proxySetColorAdded` off** on textured Proxy Geo props
- [ ] Maya-verify **`proxyGeoCap none`** on handle castMesh (open ends)
- [x] **`puppetMesh_create`** skinned + proxy **`polyUniteSkinned`**; unite result **`[0]`** fix
- [x] **`GEO.is_reversed`** mag-based normal (no **`normalizeList`** ZeroDivisionError)
- [x] Puppet normal-check routing on unified mesh (handle pre-unite; skip limb over-flip)
- [x] **`limb.build_proxyMesh`** returns **`ml_segProxy`**
- [ ] Maya-verify prop/handle **geoOnly** + **geoAdd** on production assets
- [ ] Maya-verify unified puppet mesh finger normals vs per-module proxy

### Face proxy / puppet mesh (in progress)
- [x] `meshBuild` + `proxyBuild` attrs on muzzle, brow, eye
- [x] `block_proxy_mesh_flow` + split skinned/proxy paths in `puppetMesh_create`
- [x] Muzzle `create_simpleMesh` (skinned puppet path)
- [x] Skin copy to puppet proxy dupes (muzzle, brow, eye)
- [x] Brow `numSplit_u` / `numSplit_v` on final mesh (`get_meshFromNurbs` general mode)
- [x] Eye lid tessellation parity with brow
- [x] `GEO.normalCheck` after mesh creation; `puppetMesh_normalCheck` / `puppetMesh_colorGeo` helpers
- [x] Proxy/puppet shaders via `CORERIG.color_mesh` (`'center'` fallback); skin-unify skips proxy mesh flow
- [x] Human-readable batch/rig timing (`get_timeString` / `get_timeLogString`)
- [ ] Maya-verify `proxyBuild` on (two skinned sets) vs off (single puppet mesh) on production face rigs
- [ ] Maya-verify inside-out normals fixed on muzzle lip nurbs tessellation + unified puppet mesh
- [x] Document face mesh contract — [`Feature_MRSMeshCreation.md`](../../Features/Feature_MRSMeshCreation.md)

### Build / Scene (Face26)
- [x] `resolve_build_output_path` in batch utils
- [x] `SendToBuild` P4 prepare on existing BUILD output path
- [x] Scene **Projects** / File → **Recent** project switch — deferred `LoadProject` (Qt reentrancy hard crash; Sep 21)
- [x] Scene category / subtype header popups — deferred `SetCategory` / `SetSubType` (Sep 22)
- [x] MRS Build `uiFunc_process`: skip interactive prechecks / dirty gate when queued path ≠ open scene (match path → unchanged)
- [x] `is_mrs_build_output_scene` — Send To Build RMB `en=False` on `*_BUILD` selection (Oct 19)
- [x] Scene browser mixed **set** folder — variation subdirs + loose `.mb` in **Variation** column (Oct 13)
- [x] Scene browser **`path_set`** / type-root guards + type-level mixed Sets reload (Oct 13)
- [ ] Maya-verify Projects + Recent project switch (incl. scriptUI / different content roots)
- [ ] Maya-verify category + subtype header swap (no hard crash)
- [ ] Maya-verify Send To Build mismatch / match / empty-queue shelf (see Oct 13 timeline)
- [ ] Maya-verify template **`arm/`** Variation lists **`bezierSimple`** + arm template scene; Version after var folder pick

### MRS form / prerig — track curve POC (Oct 7 + Oct 28)
- [x] **`{p_nameBase}_seg_{i}_trackCrv`** rename in **`limb.py`** form sub-shaper loop (Outliner clarity; not required for POC correctness)
- [x] Same rename in **`block_utils.form_segment`** (handle / head / segment)
- [x] **`nurbs_curve_shape_get`** + full-path **`create_pointOnInfoNode`**; **`attachToCurve`** / **`attachHandleToCurve`** / **`attach_toCurveTrack`** pass **`mShape`** to POC
- [x] **`nurbs_curve_shape_get`**: skip intermediate nurbs after **`rebuildCurve`**; segment/head local **`attachToCurve`** + prerig IK **`mShape`** resolve (**Oct 28**)
- [ ] Maya-verify two limbs in form with sub shapers (POC **`inputCurve`** long path matches that block’s **`trackCurve`** shape)
- [ ] Maya-verify **segment** + **head** prerig (**`create_jointHelpers`**, **`drivenCrv_trackCurve`**, joint helpers on **`drivenCurve`**)
- [ ] Optional follow-up: brow/muzzle/eye/hand inline POC guards; head IK **`mShape`** → **`nurbs_curve_shape_get`** only

### Head neck — form aim + ribbon segment (Oct 7)
- [x] **`formAim`** / **`shapersAim`** / **`shapersAimUp`** on head block + neck **`form_segment`** wiring
- [x] Neck **`rig_segments`** ribbon **`_d`** parity with segment (**ribbonLive**, settings, **`parentDeformTo`**, **`setupAimScale`**, no **`additiveScaleEnds`** on squash dict)
- [x] **`IK.ribbon`** arcLength squash loop guards (**`ik_utils.py`**)
- [ ] Maya-verify head **`neckBuild`** + **ribbonLive** + squash/aim-scale rig build end-to-end
- [ ] Maya-verify neck form shaper loft aim with **`shapersAim`** / **`formAim`** enums vs segment feel

### Closest World Orient snap (Nov 2)
- [x] **`orient_closest_world`** — closest local axis to world **X / Y / Z** (default **Z** matches **`ikOrientToWorld`**)
- [x] **`control_convertToWorldIK`** calls it with **`'z'`** (group + restored control rotate unchanged)
- [x] cgm menu **Snap → Closest World Orient → X/Y/Z** (`cgmVar_closestWorldAxis`)
- [x] cgmToolbox snap row — same optionVar radio + **Closest World Orient** button
- [ ] Maya-verify menu pick and toolbox radio on a rotated control; **Y** when the closest axis is Z

### TD toolbox / cgm menu (Oct 7)
- [x] **`rigging_utils`** — **`dag_lock`**, **`standard_attrs_hide`**, **`standard_attrs_unhide`**
- [x] **cgmToolbox** Rigging **Flags:** row (under **Group:**) — dagLock, dagUnlock, Hide Std, Unhide Std
- [x] **cgm menu** **Rigging Utils → Flags** — same four actions
- [x] **Query → Distance** — **`resultWarning`** on **`func_process`** for status-line readouts
- [ ] Optional: toolbox Near/Far distance buttons — same **`resultWarning`** if artists want parity with menu

### Limb roll segment mid IK (Oct 9)
- [x] **`segmentMidIKSetup`** + **`limb_segment_mid`** (ribbon, ribbonLive, prntConstraint, linear/cubic track)
- [x] **`segmentMidIKControl`** vs **`none`** setup — mid in influences without follow rig
- [x] **`squashSkipAim`** on limb roll **`IK.ribbon` / `IK.curve`**
- [ ] Maya-verify all **`segmentMidIKSetup`** modes on production arm/leg roll setup

### Segment `buildEnd` + dag end `followIK` (Oct 30)
- [x] **`buildEnd`** enum + prerig UI on Segment; **`simple`** profile **`dag`**
- [x] **`skeleton_build`** terminal **`moduleJoint`** delete when **`dag`**
- [x] **`b_ikNeedEnd`** + ikEnd append in **`rig_skeleton`**; **`followParentBank`** / FK cast buffer parity (limb-style)
- [x] **`segment_ik_end_orient_follow_setup`** for **`buildEnd=dag`** end **`followIK`** (**`*_ikOrientFrame`** + **`ml_ikBlendUse`**)
- [x] **`buildEnd=joint`** keeps **`segment_ik_spline_orient_follow_setup`** on last ik + **`mIKSplineEnd`**
- [ ] Maya-verify dag + bezier/spline stretch (base IK chain stable; end **`followIK`** on orient frame)
- [ ] Maya-verify **`buildEnd`** toggle after **`skeleton_build`** (helper / module joint count)

### MRS scaleSetup dyn-parent + pivot naming (Face26)
- [x] Pivot result **`{partName}_pivotResult`** / **`{partName}_PivotResult`** (handle **`rig_frame`**, segment, limb ×2)
- [x] Document pivot result = **`pivotResultDriver`** message + **`pivots_setup`** **`pivotResult`** (same DAG null)
- [x] **`builder_utils`** attachPoint → dyn-parent default index + scaleSpace puppet helper
- [x] Wire head, segment, handle, limb rigRoot (+ handle main control)
- [x] IK/FK/mid **`{part}_root`** on base dyn parents when scaleSetup
- [x] TEMP digit bypass **`b_scaleSetupDynSpace`** (`_LIMB_TEMP_SKIP_SCALE_SETUP_DIGIT`)
- [ ] Maya-verify attach **end** → wrist (arm + prop handle)
- [ ] Maya-verify digit with temp flag off; remove temp when stable
- [ ] Maya-verify handle/segment with **addPivot** — outliner **`{partName}_pivotResult_*`** after module rebuild

### cgmSimChain / dynFK (Face26)
- [x] **`polyline_length_fractions`** + linear inCurve + joint-length POC sampling
- [x] Full-chain **`skinCluster`**; **`extendEnd=False`** default; extend arg **`None`** handling
- [x] Hair library **`bob`**, **`bob_hold`**, **`bangs_firm`**, full `.cgmSimHairDat` seed set
- [x] Cloth library seeds (silk–burlap) + user **`bangs_firm`** / **`bangs_2`** dats
- [x] Nucleus **`solver_balanced`**, **`solver_quality`**, **`solver_high`**
- [x] **`Feature_DynSimTool.md`** — segment-length contract + library preset patterns + Sept 11 bind/rebuild/sampling
- [x] **Hair bind-before-MCD** + post-MCD inCurve rebuild + outCurve rest sync
- [x] **Add-to-existing hairSys** — skinCluster + outCurve POC path (Edna bang/hairTip)
- [x] Create **Options → Fixed segment length** (default CV-matched sampling)
- [x] Create panel — **Cloth Options** header row; **Mesh track** cloth-only gating
- [x] **cgmSim*Dat** — `simChain_dat.py`; **Presets → Hair/Cloth/Nucleus** library-only UI
- [x] **cgmSimChainSetup** Phase 2 — capture/apply setup dat, **Presets → Setups**
- [x] Details UX — status row, Project-style map rows (**set_25** / **select**), Baking + per-chain **Input** / **Connect** / **Chain** action rows (Sept 17)
- [x] **File** menu load/save setup dat; dock + relaunch under **File → Tool**
- [x] **SimClothDat.capture** — resolves **`mCloth`** from loaded setup
- [x] Maya-verify dat capture Save/Load round-trip
- [x] **Init Sim / New** — setup + nucleus only (no auto chain from selection)
- [x] **Hair dat apply** — feel allowlist (`dynamicProperties`+`forces`); does not reset shape / collide / iterations
- [x] **Preset apply isolation** — hair ↔ HairShape ↔ cloth ↔ nucleus do not quash each other
- [x] **Preset apply logs** — `attr: old >> new` + set/changed counts
- [x] **Preset dats** — no `meta` block (capture/write/library strip)
- [x] **Library SaveDir / SearchDir** — SaveDir radio + SearchDir bools; collective load; collision labels (Maya-verified)
- [x] **Hair systems basename** — Details row Enter rename → `{name}_hairSys` (Maya-verified)
- [ ] Maya-verify **`bob`** vs **`bob_hold`** on Edna production hair sim
- [ ] Maya-verify setup dat capture → reload scene → Apply Setup Dat on production rig
- [ ] Maya-verify cloth attach + **`bangs_firm`** on production hair cage / fringe panels
- [ ] Maya-verify Sept 21: selected joints → New (no chain); differential hair leaves shape/collide; cloth↔nucleus↔hair↔HairShape layering; Script Editor old>>new lines

### BlockDat / facial blocks (planned)
- [ ] Non-destructive blockDat remap when adding prerig handles (e.g. cheek on muzzle) — ordered-list match today shifts indices
- [ ] Keyed / tagged handle identity instead of pure list order (design TBD)
- [ ] Document facial blockDat contract in a Feature doc when API stabilizes

### MetaHuman / export (out of scope unless pulled in)
- [ ] Factor stable facial helpers from `MetahumanFacial.py` into `face_utils` / `sdk_utils` (see Feature_Metahuman)

### Testing
- [ ] Muzzle rebuild — `lipMidFollowSetup` modes × **`lipMidAim`** on/off
- [ ] Eye prerig — lid handles with `mParent`
- [ ] Face batch post — `proxyBuild` off (skinned puppet mesh) on muzzle/brow/eye
- [ ] Face batch post — `proxyBuild` on (module + puppet proxy, skinned)
- [ ] Face batch post — skin-unify path (no per-block proxy dup; normals + `color_mesh` on unified geo)
- [ ] Brow mesh density — `numSplit_u` / `numSplit_v` on final geo
- [ ] Regression: existing muzzle blockDat load + rig on shipped character
- [x] cgmSimChain — **Presets → Hair → bob** / **bob_hold** on test hair rig; Save Dat round-trip
- [x] cgmSimChain — add hair chain to **existing** hairSys; frame 0 inCrv/outCrv on joints (Edna verify)
- [x] cgmSimChain — **Presets SaveDir / SearchDir** (workspace save; collective load; labeled duplicates)
- [x] cgmSimChain — Details **Hair systems** basename Enter rename
- [ ] cgmSimChain — cloth attach + nCloth **`bangs_firm`** on head-follow cage
- [ ] cgmSimChain — setup dat capture + **File → Load Dat** / **Apply Setup Dat** on production cloth attach rig
- [ ] cgmSimChain — Sept 21 Init Sim (joints selected → New, no chain) + feel allowlist + preset isolation + `old >> new` apply logs (hair / HairShape / cloth / nucleus)
- [x] cgmDynSimTool — Details map/baking/chain action rows + load progress (Sept 18 polish)
- [ ] Scene — Projects / Recent project switch (no hard crash)
- [ ] Scene — category / subtype header popup swap (no hard crash)

---

## PR Notes

### Face26 — MRS facial block improvements (muzzle, brow, eye)

#### Overview
Face26 work hardens muzzle lip mid-follow (new `prntConstraint` mode, distance-weighted corner influences, optional mid-handle aim via **`lipMidAim`**), aligns eye prerig with the shared `mParent` face-handle contract, adds a configurable face proxy/puppet mesh pipeline for muzzle/brow/eye (normals, `color_mesh` shaders, skin-unify routing), and extends **cgmSimChain** with dynFK hair-chain segment matching, a shipped **`.cgmSim*Dat` preset library** (hair / HairShape / cloth / nucleus), Edna-tuned **`bob`** / **`bob_hold`** hair presets, Init Sim without auto-chain, section-isolated preset apply (feel allowlist vs shape vs fabric vs solver), Script Editor **`attr: old >> new`** apply logs, **Presets SaveDir / SearchDir** (write root vs collective load), and Details **Hair systems** basename rename. Also hardens Scene **Projects** / **Recent** project switch and category/subtype header popups against Maya Qt hard crashes (deferred `LoadProject` / `SetCategory` / `SetSubType`). Branch includes merges from AnimData and SpringCleaning.

#### Major changes

##### 1. Muzzle lip mid-follow
- **`lipMidFollowSetup`**: `ribbon` | `parent` | `prntConstraint` (parentConstraint to influences) | `pntConstraint` (point + orient split)
- **`lipMidAim`** (rig bool, default **True**): mid side lip **handle** aim along chain when on; runs after whichever follow mode is active. Corner `uprInfluence` / `lwrInfluence` aim is **not** gated by this attr.
- Lip-corner influences: distance-normalized weights via `distance_utils.get_normalizedWeightsByDistanceToObj`; `nostril` removed from target list

**Files**: `cgm/core/mrs/blocks/organic/muzzle.py`, `cgm/core/lib/distance_utils.py` (caller only)

##### 2. Eye prerig parameter fix
- `create_lidHandle`: `mStateNull` → `mParent`
- Removed dead `numLid*Shapers` defaults; blendshape attrs via `mc.listAttr`

**Files**: `cgm/core/mrs/blocks/organic/eye.py`

##### 3. Face proxy / puppet mesh pipeline
- **`proxyBuild`** on muzzle/brow/eye: proxy mesh workflow when on; skinned puppet mesh (`create_simpleMesh`) when off (default)
- **`block_proxy_mesh_flow`** in `block_utils`; `puppetMesh_create` / `proxyMesh_verify` honor per-block routing
- `build_proxyMesh`: `simpleMeshMode`, `puppetMeshMode`, skin copy on puppet dupes
- Brow final mesh uses `get_meshFromNurbs` **general** mode (`numSplit_u` / `numSplit_v`)
- **`puppetMesh_normalCheck`** / **`puppetMesh_colorGeo`**: shared post-create normal fix + `CORERIG.color_mesh` proxy shaders (`'center'` when side unknown)
- **`GEO.normalCheck`** after muzzle nurbs tessellation and `create_simpleMesh` loft output
- Skin-unify (`skin=True`): proxy mesh flow disabled — unified skinned puppet path only

**Files**: `muzzle.py`, `brow.py`, `eye.py`, `block_utils.py`, `puppet_utils.py`, `shared_dat.py`

##### 4. Timing log formatting
- **`get_timeString`** / **`get_timeLogString`** in `cgm_General` — human-readable elapsed time in batch post-process reports and rig timing

**Files**: `cgm_General.py`, `batch_utils.py`, `RigBlocks.py`

##### 5. Build output path + Scene send-to-build
- `batch_utils.resolve_build_output_path` — version file → `*_BUILD.mb` sibling
- `Scene.SendToBuild` — `PATHUTIL.prepare_maya_scene_for_save` on existing BUILD output before MRS Build
- `Builder.ui_toStandAlone.uiFunc_process` — when queued build path ≠ open scene, skip interactive rig prechecks and dirty-save prompt; same path as open scene keeps prior behavior
- Scene browser **mixed set** navigation — loose scenes at set root in **Variation** with variation folders; **`path_set`** cannot alias subtype root (Oct 13)

**Files**: `batch_utils.py`, `Scene.py`, `Builder.py`

##### 6. cgmSimChain — dynFK segment length + presets
- **`CURVES.polyline_length_fractions`**: chord-length 0–1 fractions for polyline joint spacing
- **`chain_create_hair`**: **`curveLinear`** inCurve; POC **`turnOnPercentage`** from joint fractions; full-chain **`skinCluster`**; **`extendEnd=False`** default; explicit **`None`** handling for extend args
- **`cgmDynFK_presets`**: **`bob`**, **`bangs_firm`** (hair feel); **`d_profileKind`** mappings
- **`cgmNCloth_presets`**: fabric **`bangs_firm`** (stretch/compression firm, soft bend, damp 1.0, subtle input attract); **`d_profileKind`** mapping
- **`Feature_DynSimTool.md`**: segment-length contract, preset patterns, cloth input-attract anti-pattern

**Files**: `curve_Utils.py`, `dynamic_utils.py`, `cgmDynFK_presets.py`, `cgmNCloth_presets.py`, `Features/Feature_DynSimTool.md`

##### 7. cgmSimChain — cgmSim*Dat preset library (Phase 1 + artist cutover)
- **`simChain_dat.py`**: `SimHairDat` / `SimClothDat` / `SimNucleusDat` JSON under `cgm/cgmDat/sim/`
- **`profile_apply_section`**: dict apply on hairSystem / nCloth / nucleus (section-isolated; same skip/base/gravity contract as module presets)
- **dynFKTool**: **Presets → Hair / Cloth / Nucleus** = library scan + apply; **Save * Dat…** capture; **Reset → Base**; Python preset submenus removed (Sep 10)
- **Shipped seeds**: hair (`bob`, `bob_hold`, `bangs_firm`, `ponytail`, `ribbon`, `tail_firm`, …); cloth (silk–burlap); nucleus (`solver_balanced`, `solver_quality`, `solver_high`, `wind_calm`)
- **Capture fix**: `SimClothDat` / hair / nucleus capture uses loaded setup mapped nodes

**Files**: `simChain_dat.py`, `nCloth_utils.py`, `dynamic_utils.py`, `dynFKTool.py`, `cgm/cgmDat/sim/**`, `test_SIMCHAIN.py`, `Features/Feature_DynSimTool.md`

##### 8. cgmSimChain — hair preset tuning (Edna test hair)
- **`bob`**: lively (low drag/mass) + blended rest-shape hold from bobTest comparison
- **`bob_hold`**: bobTest capture values — max return-to-form when **`bob`** drifts
- **`ponytail`**, **`ribbon`**, **`tail_firm`**: retuned from legacy module seeds (underwater / anti-gravity / appendage defaults)

**Files**: `cgm/cgmDat/sim/hair/*.cgmSimHairDat`, `cgmDynFK_presets.py`, `Features/Feature_DynSimTool.md`

##### 9. cgmSimChain — hair bind/rebuild + add-to-existing hairSys (Sept 11)
- **`chain_create_hair`**: skin inCurve **before** `makeCurvesDynamic`; post-MCD **`_consolidate_hair_incurve_after_mcd`** (rebuild linear inCurve, wire **`startPosition`**, 1:1 CV skinPercent)
- **outCurve rest**: **`restPose`** Same As Start + **`CURVES.match`** inCurve → outCurve at frame 0
- **Follicle sampling**: default **`sampleDensity=1`**, **`fixedSegmentLength=off`**; optional Create **Options → Fixed segment length** (`segmentLength` default 1.0)
- **Existing hairSys**: up/aim POC on **outCurve** (inCurve loses transform **`worldSpace`** after MCD); **`get_dat` `mInCrv`** from chain grp
- **Hierarchy contract**: inCrv on **chain grp**; root sim joint → follicle; **`parentConstraint`** to rig — no follicle snap + relative inCrv reparent

**Files**: `dynamic_utils.py`, `dynFKTool.py`, `simChain_dat.py`, `Features/Feature_DynSimTool.md`, `Features/Feature_CgmToolUI.md`

##### 10. cgmSimChain — Details / Baking UI layout (Sept 17)
- Pinned header status row; map rows aligned with **Project** paths pattern (**set_25**, help status button, **select**)
- Setup **Baking** and per-chain connect/bake/rebuild/delete as label + separator button rows
- **File** menu owns setup dat load/save + tool dock/relaunch

**Files**: `dynFKTool.py`, `Features/Feature_DynSimTool.md`

##### 11. MRS scaleSetup dyn-parent + pivot naming (Oct 7)
- See timeline **October 7, 2026** — amend **`####`** subsections there (shared helpers, attachPoint, pivot naming, digit temp bypass)
- **Files**: `builder_utils.py`, `head.py`, `segment.py`, `handle.py`, `limb.py`, `block_utils.py` (`pivots_setup`)

##### 12. Form / prerig track curves — full-path POC (Oct 7 + Oct 28)
- See timeline **October 28, 2026** (prerig intermediate shapes) and **`#### Form / prerig track curves — full-path POC wiring`**
- **Files**: `curve_Utils.py`, `blockShapes_utils.py`, `constraint_utils.py`, `segment.py`, `head.py`, `limb.py`, `block_utils.py` (`form_segment`)

##### 10. cgmSimChain — Init Sim + preset apply isolation (Sept 21)
- **Init Sim / New**: `setup_sim_dynFK(objs=[])` — no auto `chain_create` from Maya selection
- **Hair feel allowlist**: `dynamicProperties` + `forces` only; skip `bendModel` / `restLengthScale` / `bendAnisotropy` / `dynamicsWeight`; never seed collide / iterations / shape on hair dat apply
- **Hair vs HairShape**: hair `clean` seeds feel keys only; HairShape apply drops non-shape keys
- **Cloth / nucleus**: cloth forced `fabric`→`nc`; nucleus library apply solver/wind overlay only (never full `base.n`)
- **Apply logs**: `_apply_profile_attr_dict` / nCloth `_apply_attr_dict` — `attr: old >> new` + set/changed counts
- **`Feature_SimChain.md`**: cross-kind isolation table; feel allowlist; `differential` = capture flag only

**Files**: `dynamic_utils.py`, `nCloth_utils.py`, `simChain_dat.py`, `Features/Feature_SimChain.md`

##### 11. Scene — project switch + category/subtype popup hard crash (Sept 21–22)
- **Projects** / File → **Recent** called `LoadProject` synchronously during menu exec → `ra=True` column clear + workspace switch → Maya hard crash (Qt / ExtensionLayer / CommandEngine)
- Category / subtype header popups called `SetCategory` / `SetSubType` synchronously → list clears + `buildAssetForm` during `QMenu::exec`
- Fix: `_defer_ui(LoadProject|SetCategory|SetSubType, …)` on those menu items; subtype Create/Rename deferred; `LoadProject` guards `b_selCommandOn` + `deselectAll` before clear

**Files**: `cgm/core/mrs/Scene.py`, `Features/Feature_CgmToolUI.md`

##### 12. Library SaveDir / SearchDir (Sept 21, Maya-verified)
- **SaveDir** radio (`dev` | `workspace`) — Save / Capture dat dialogs
- **SearchDir** checkboxes — collective Load menus; duplicate keys labeled `name [mode]`; ≥1 SearchDir required
- Shared `cgm_Dat` helpers; sim `get_library_rows`; MRS **Library** same pattern
- Generic File → StartDir unchanged

**Files**: `cgm_Dat.py`, `simChain_dat.py`, `dynFKTool.py`, `MRSDat.py`, `Features/Feature_SimChain.md`

##### 13. Hair systems basename rename (Sept 22, Maya-verified)
- Details **Hair systems** row: editable basename + Enter → `{name}_hairSys`
- `RIGDYN.hair_system_set_name` / `hair_system_name_token`; duplicate-name guard; Create menu refresh

**Files**: `dynamic_utils.py`, `dynFKTool.py`, `Features/Feature_SimChain.md`

#### Merged dependencies (separate PR notes)
- **AnimData** — see [`Branch_AnimData.md`](../Branch_AnimData.md)
- **SpringCleaning** — see [`Branch_SpringCleaning.md`](Branch_SpringCleaning.md)

#### Breaking changes
None intended — new enum values and rig paths are opt-in via block attrs. Existing face blocks without `proxyBuild` attr behave as puppet mesh path (off). New blocks default **`lipMidAim=True`** (mid-handle aim on); set **`lipMidAim=False`** to disable without changing follow mode.

#### Next steps
- Maya-verify muzzle **`lipMidFollowSetup`** × **`lipMidAim`** on production characters
- Maya-verify prntConstraint follow on production characters (without assuming aim is tied to that mode)
- Maya-verify eye lid mesh density via `numLidSplit_u` / `numLidSplit_v`
- Maya-verify skin-unify puppet mesh normals + side-colored shaders on production face rigs
- Design blockDat key-based remap for new prerig handles (cheek, etc.)
- Maya-verify cgmSimChain Sept 21 Init Sim + feel allowlist + apply logs on production hair
- Maya-verify Scene Projects / Recent project switch (no hard crash)
- Maya-verify Scene category / subtype header popup swap (no hard crash)
- Maya-verify cgmSimChain **`bangs_firm`** hair + nCloth on production fringe / hair-cage rigs
- Maya-verify Sept 21: Init Sim with selection; feel allowlist (collide unchanged); cloth↔nucleus↔hair↔HairShape layering; Script Editor `old >> new` lines
- Phase 2: **`cgmSimChainSetup`** — shipped; production rig verify pending
- Consider Feature doc for facial MRS blocks when blockDat / mesh contract is settled
- Maya-verify scaleSetup dyn-parent **attachPoint** on limb/handle; remove **`_LIMB_TEMP_SKIP_SCALE_SETUP_DIGIT`** when digit stable

---

## Notes

### Context from prior exploration
Facial blocks store blockDat by **ordered lists**; adding a prerig handle (e.g. cheek) shifts indices and breaks non-destructive load. A keyed remap layer in `block_utils` / per-block `blockDat_load_state` is the likely fix — deferred until after lip-follow stabilization.

### Architectural patterns
- Face handle parent kw is **`mParent`** (not `mStateNull`) — match `blockShapes_utils`
- Lip mid-follow modes: `ribbon` | `prntConstraint` | `pntConstraint` | `parent`
- Mid side lip **handle** aim: **`lipMidAim`** (rig bool, default **True**); independent of follow mode; corner influence aim always on
- Face mesh: **`meshBuild`** (any mesh) + **`proxyBuild`** (proxy vs skinned puppet path); default `proxyBuild=False` on muzzle/brow/eye
- Batch post: `proxyMesh_verify` (module proxy) then `puppetMesh_create(unified=True, skin=True, proxy=True)` — face blocks with `proxyBuild` off skip step 1 and use `create_simpleMesh` in step 2
- Puppet mesh post-create: **`puppetMesh_normalCheck`** → **`puppetMesh_colorGeo`** (`CORERIG.color_mesh`, side or `'center'`)
- Skin-unify: `block_proxy_mesh_flow` skipped when `skin=True` in `puppetMesh_create` (no proxy dup during unified skin path)
- Elapsed-time logs: **`cgmGEN.get_timeString`** / **`get_timeLogString`** (batch totals append raw seconds when ≥ 1 min)
- Brow/eye tessellation: `RIGCREATE.get_meshFromNurbs` — **`mode='general'`** respects `uNumber`/`vNumber`; **`mode='default'`** hardcodes 3×3
- Constraint weight queries: `mc.parentConstraint` / `mc.pointConstraint` with `q=True, weightAliasList=True` only (no invalid query flags)
- **cgmSimChain hair chain**: linear **`curveLinear`** inCurve; bind **before** MCD; post-MCD rebuild + **`startPosition`** wire; outCurve rest sync; inCrv on **chain grp**
- **Follicle sampling default**: **`fixedSegmentLength=off`**, **`sampleDensity=1`** (CV-matched); optional Create **Options → Fixed segment length**
- **Add-to-existing hairSys**: POC / up-aim on **outCurve**; full-chain **`skinCluster`** before MCD
- **Last-joint aim default**: forward tangent offset at tip (**`+fwd`**) when **`extendEnd=False`**
- **cgmSim*Dat library**: `.cgmSimHairDat` / `.cgmSimHairShapeDat` / `.cgmSimClothDat` / `.cgmSimNucleusDat` under **`cgm/cgmDat/sim/`**; **Presets → Hair / Cloth / Nucleus** + **File** Save/Load (Maya-verified); **no `meta`** (user/date/scene/sourceNode)
- **Library dirs**: **SaveDir** (write root) + **SearchDir** bools (collective load; collision labels) — Presets + MRS Library (Maya-verified)
- **Hair systems basename**: Details row Enter rename → `{name}_hairSys` (`hair_system_set_name`)
- **cgmSimChainSetup Phase 2**: `.cgmSimChainSetup` under **`cgm/cgmDat/sim/setups/`**; **File → Load / Save Dat**, **Capture Setup Dat**, **Presets → Setups**, **Tools → Apply Setup Dat** (load applies on pick)
- **Init Sim / New**: setup + nucleus only — Maya selection does **not** auto-build a hair chain (**Make Dynamic Chain** does)
- **Preset apply isolation**: hair feel = `dynamicProperties`+`forces` only (not collide/iterations); HairShape = shape/follicle; cloth = `nc` fabric; nucleus = `n` solver/wind overlay; `differential` = capture only
- **Preset apply logs**: `attr: old >> new` (unchanged at debug); summary `N set | M changed`
- **dynFK hair feel**: **`bob`** (lively volume), **`bob_hold`** (rest-shape), **`bangs_firm`** (fringe) — **Presets → Hair**
- **Nucleus solver tiers**: **`solver_balanced`** → **`solver_quality`** → **`solver_high`** — **Presets → Nucleus** (never bundled into hair/cloth dats)
- **nCloth short panels**: fabric **`bangs_firm`** — high stretch/compression, low bend, moderate damp; **`inputMeshAttract` ≤ ~0.08** on head-follow cages (not **`inputAttract`** preset)
- **scaleSetup dyn-parent**: default enum from block **attachPoint** on rebuilt **`dynParents`**; digit limbs gated by **`_LIMB_TEMP_SKIP_SCALE_SETUP_DIGIT`** until finger attach verified
- **Pivot result naming**: **`{partName}_pivotResult`** on the same DAG null as **`pivotResultDriver`**; created in handle **`rig_frame`** (not prerig); **`pivots_setup`** parents that null at end of pivot chain — rebuild module for new names
- **Segment followParentBank**: Limb-style parent bank at **`rigRoot`**; **`rig_followParentBankSetup`** after **`rig_frame`**; parent pivot in **`ml_dynParentsAbove`**; space menu **`followParentBank`** + parent **`_PivotResult`** alias — default **off** on Segment; see **`Feature_MRSWiring.md`**
- **Segment `buildEnd`**: **`dag`** = no tip **`moduleJoint`**, optional **`b_ikNeedEnd`** ikEnd; end **`followIK`** on module-end **`*_ikOrientFrame`** when **`dag`** (not direct ik joint orient); **`joint`** = full skin chain + spline end follow on last ik — see **`Branch_BezierIK.md`** § **`buildEnd`**
- **cgmMeta hierarchy**: **`asMeta=True`** on **`getParent`** / **`getChildren`** / **`getAllChildren`** / siblings / shapes / **`getListPathTo`** → **`_hierarchyQueryFullPath`** forces **`fullPath=True`** on **`listRelatives`**; string return paths keep per-method **`fullPath`** defaults — see **`Feature_CgmMetaAPI.md`**
- **Handle proxyType**: **`geoOnly`** = Proxy Geo only; **`geoAdd`** = cast + Proxy Geo (legacy **`comboMesh`**); **`proxyGeo_add`** unlocks override attrs before **`color_mesh`** / **`colorControl`**
- **Handle proxy shaders**: **`proxySetColorAdded`** (default **on**) — off = keep source materials on proxy/puppet geo; **`block_proxy_skip_shader_assignment`** in **`block_utils`**
- **Proxy caps vs root**: **`proxyGeoCap`** `none` / `both` — close open tube ends (`polyCloseBorder` on handle cast); **`proxyGeoRoot`** `none` / `loft` / `ball` — segment/limb base piece via **`mesh_proxyCreate`** (segment default **`loft`**, not locked on)
- **Puppet unify**: handle skinned + limb proxies via **`polyUniteSkinned`**; **`puppetMesh_normalCheck`** scoped on unified path to avoid double-flipping limb proxy geo
- **Form / prerig track curves**: full-path non-intermediate nurbs on POC **`inputCurve`** (`nurbs_curve_shape_get`, **`create_pointOnInfoNode`**, **`BLOCKSHAPES.attachToCurve`**, segment/head local **`attachToCurve`**); optional **`{p_nameBase}_seg_{i}_trackCrv`** rename; **`UTILS.form_segment`** + limb inline form; prerig **`drivenCurve`** + **`drivenCrv_trackCurve`**
- **Head neck form aim**: same **`formAim`** / **`shapersAim`** / **`shapersAimUp`** contract as segment — wired through **`form_segment`** when **`neckBuild`**
- **Head neck segment ribbon**: **`rig_segments`** **`IK.ribbon`** kwargs match segment; **`additiveScaleEnds`** not tied to **`scaleSetup`** on head squash dict (live surface + aim **`scaleZ`**)
- **Limb roll seg mid IK**: **`segmentMidIKControl`** = create + influences; **`segmentMidIKSetup`** = follow only; **`limb_segment_mid`** per roll (not **`segment_mid`**); **`squashSkipAim`** on roll ribbons — **`Feature_MRSWiring.md`**
- **TD rig flags**: **`RIGGING.dag_lock`** / **`standard_attrs_*`** → **`cgmObject`**; toolbox + **Rigging Utils → Flags**
- **Query distance UX**: **`func_process(..., resultWarning=True)`** → **`log.warning`** for **Query → Distance** (not **Surface Nodes**)
- **Scene browser mixed set**: under selected set folder (**`arm/`**), variation subdirs + loose `.mb` share **Variation** scroll; **Version** = files inside selected variation **subdir** only — see Oct 13 timeline; type-level mixed stays in **Sets**
- **Mesh build must not require a rig**: **`get_puppet`** returns **None** by design when there is no puppet; **`build_proxyMesh`** guards **`mPuppet`** / **`mMaster`** / **`mPuppetSettings`** and skips + logs the **`proxyLock`** → **`overrideDisplayType`** wiring when absent
- **`skin=False` means no skinCluster**: **`build_proxyMesh`** (and the muzzle teeth helper) call `mc.skinCluster` only when **`skin`** is true; **`No rigJoints connected`** is raised only for **`skin=True`** on muzzle/brow/eye (rigJoints are skin-only there)
- **Pivot-loft suppression**: **`create_simpleLoftMesh`** keys the `b_doPivot` suppression off **`_b_loftCollapseCap`** (computed first), never the **`cap`** arg (defaults True; generic caller never passes it) — limb/segment build pivot lofts

---

*Last Updated: November 6, 2026 (correction pass against branch tip; Face26 → main review, PR #19; mesh-without-rig, skin gating, pivot-loft suppression contracts)*
*Branch Status: Active*
