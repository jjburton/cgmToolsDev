# Agent / developer workflow (cgmTools)

> **Claude Code:** start at [`CLAUDE.md`](CLAUDE.md) — condensed iron rules, rule index, and env notes.
> **Rules:** live in [`.claude/rules/`](.claude/rules/) and load automatically in Claude Code. `CLAUDE.md` holds the condensed iron rules and rule index.

## Keep `cgmToolsPy3` clean

Others sync the **py3** repo into Maya’s `scripts` path. Do **not** commit Cursor config, workspace files, or bridge-only docs **inside `cgmToolsPy3`**. Those belong in **`cgmToolsDev`** only.

## Daily py3 development

1. **Open the multi-root workspace from this repo:**  
   **File → Open Workspace from File…** → [`cgmTools.code-workspace`](cgmTools.code-workspace)  
   That loads **`cgmToolsDev`**, **`cgmToolsPy3`**, and **`cgmDocs`** so the rules in `.claude/rules/` load while you edit py3 code.

2. **Do not** rely on opening only the py3 folder if you want bridge rules active—the rules live here, not in py3.

3. **Module placement:** new general utilities → **`cgm/core/lib/`**; meta/MRS/rig logic → **`mrs/`**, **`rig/`**; do not edit **zooPy** or **Red9** without clearance — see **`.claude/rules/reuse-and-placement.md`**. Before adding a Maya query helper (`mc.ls` / `listConnections` / `keyframe` / name hacks), read [`Features/Feature_CoreLibLookups.md`](Features/Feature_CoreLibLookups.md).

4. **User-facing Google Doc updates** (artist manual): follow [`Guides/GoogleDoc_Capture_Guide.md`](Guides/GoogleDoc_Capture_Guide.md) and the **`google-doc-capture`** skill (`.claude/skills/google-doc-capture/`). Branch docs in `Branches/` are the dev source; the guide produces paste-ready section blocks for your Google Doc.

5. **Export pipeline design contract**: [`Features/Feature_SceneExportFlow.md`](Features/Feature_SceneExportFlow.md) — canonical dev/TA reference for Scene export behavior (modes, tdSets, prep invariants). Update when changing `ExportScene` or `bakeAndPrep`.

6. **cgmDynSimTool design contract** (formerly cgmSimChain): [`Features/Feature_DynSimTool.md`](Features/Feature_DynSimTool.md) — hair vs cloth attach chains, spline/legacy follow, sim/driven joint contract, broken-chain Details, nCloth preset layering, connect/bake invariants (**Bake Input** one-batch bake, auto disconnect, timing logs), Query Settings, addEndJoint, **Reload Dependencies** vs **Relaunch Tool** vs **`CGM._reload`** for **`mClass`** edits. Update when changing `cgmDynFK`, `dynFKTool`, or `nCloth_utils`. Agent rules: [`reuse-and-placement.md`](.claude/rules/reuse-and-placement.md), [`reload.md`](.claude/rules/reload.md) (no partial meta reload in tools), [`debugging.md`](.claude/rules/debugging.md), [`cgm-dynsim-debug`](.claude/skills/cgm-dynsim-debug/SKILL.md), [`maya-cmds.md`](.claude/rules/maya-cmds.md), [`ui-progress.md`](.claude/rules/ui-progress.md).

7. **MetaHuman facial solve design contract**: [`Features/Feature_Metahuman.md`](Features/Feature_Metahuman.md) — joint matching, bridge mapping, `transfer_rig` / `constrain_rig`, rest-pose invariants. Timeline on [`Branches/Branch_UnrealWorkflow.md`](Branches/Branch_UnrealWorkflow.md). Primary code in Perforce `ProjectScripts/MetahumanFacial.py` (factor core to cgm when API stabilizes).

8. **Mocap align snap / bake design contract**: [`Features/Feature_MocapAlignSnap.md`](Features/Feature_MocapAlignSnap.md) — **implemented and Maya-verified** local-TR locator align, single-frame snap, and dual-path timeline bake in `mocapBakeTools` (`mocap_align_utils`). Snap/bake must rebuild locators via `doLoc` on target (rotateAxis invariant). Reload align lib on tool open (`tool_calls.mocapBakeTool`). Update when changing offset capture, CCL schema, or bake loop. Timeline: [`Branches/Branch_UnrealWorkflow.md`](Branches/Branch_UnrealWorkflow.md).

9. **MRS module wiring design contract**: [`Features/Feature_MRSWiring.md`](Features/Feature_MRSWiring.md) — block/module/puppet message graphs, build sync, control rewire, attach points, **Segment `followParentBank`** (default off; Limb digit bank unchanged), **Limb roll `segmentMidIKSetup`** / **`limb_segment_mid`** (per-roll mid follow; segment/head keep **`ikMidSetup`**). Update when changing `puppet_utils`, `module_utils`, `moduleTarget_wire_from_blockParent`, Segment/Limb parent-bank build, or limb roll mid IK (`rigFrame_utils.limb_segment_mid`, `limb.rig_segments`).

10. **cgm tool UI design contract**: [`Features/Feature_CgmToolUI.md`](Features/Feature_CgmToolUI.md) — parallel list data vs scroll display, selection by index, CCL/preset save rules, scroll-list pitfalls; **Scene browser navigation depth** (filesystem `hasSub` / `hasVariant`, type-only files in panel 2); **runtime meta vs strings** (see **`.claude/rules/meta-runtime.md`**); **long-running work** (bake, export, batch) needs progress bar — **`.claude/rules/ui-progress.md`**. Living doc — extend when establishing list/UI patterns in tools. See also [`Feature_MocapAlignSnap.md`](Features/Feature_MocapAlignSnap.md) for link-list + CCL example.

11. **Perforce integration design contract**: [`Features/Feature_PerforceIntegration.md`](Features/Feature_PerforceIntegration.md) — optional P4 layer; **`path_utils.prepare_*`** for saves (including **`prepare_meta_files_for_write`** for Scene meta sidecars); **`preflight_export_output_paths`** before FBX bake when VC=perforce. Timeline on [`Branches/Branch_p4.md`](Branches/Branch_p4.md).

12. **cgm Project Manager design contract**: [`Features/Feature_ProjectManager.md`](Features/Feature_ProjectManager.md) — project `.cfg` schema, path authority, **`dirMask`** (Content/Export scroll lists, Scene, P4 cache), asset structure, Project-tool P4 row. Update when changing `Project.py`, `project_utils`, or shared mask/walk behavior.

13. **cgm.lib → cgm.core migration** (**Phase 2 complete** 2026-09-01; Waves 0–9): [`Features/Feature_LibToCore.md`](Features/Feature_LibToCore.md) — first-party inventory, old→new map, shim rules, unittest contract. Timeline: [`Branches/Archive/Branch_SpringCleaning.md`](Branches/Archive/Branch_SpringCleaning.md). Production `cgm.core` is grep-clean of live first-party `cgm.lib`. First-party modules are parked in **`cgm/libOld`**; `cgm.lib` keeps zoo/ml/bo/openSource. Legacy `cgm/tools` 1.0 UIs deleted; `findTextures` lives in `cgm/core/lib/texture_utils.py`. **Red9 stays** (still maintained). Zoo is unmaintained — own used slices (`SKIN.transfer_fromTo`, `cgm/core/lib/zoo` UI); cgm menus do not launch leftover zoo UIs; `UISMOKE` covers shipped windows. Do not rewrite `baseMelUI` or replace MetaClass. Do **not** revive hollow `attributes`/`search` shims, port `libOld`, or migrate vendored `bo` / `openSource` unless explicitly asked. Update when changing that map.

14. **AnimData design contract**: [`Features/Feature_AnimData.md`](Features/Feature_AnimData.md) — `cgmAnimClip` nested clip/object/channel/curve/key schema; JSON Dat + Phase 0 Dat UI; Phase 1 curve IO; Phase 2 capture (range + relative + boundary samples); Phase 3 Replace/Merge/Insert paste (`apply_to_plug` on dest.attr); Phase 4 Pose mapping (`r9Core.matchNodeLists`). Dest list = Maya selection or global Name (empty sel). **mrsAnimClip** is the MRS context tool (PoseManager chrome; capture and paste dests; empty context warns — no global Name) — **Maya-verified**. **Phase 5** clip file is the clipboard (File Save/Load). **Phase 6** paste onto Base or a specified animLayer (dests added to the layer, then keyed). Timeline: [`Branches/Branch_AnimData.md`](Branches/Branch_AnimData.md). Update when changing clip schema, curve IO, capture, apply modes, matching, Dat UI, or mrsAnimClip.

15. **Red9 local patches design contract**: [`Features/Feature_Red9Patches.md`](Features/Feature_Red9Patches.md) — record every cgm edit to `Red9/` in [`Patches/Red9/manifest.json`](Patches/Red9/manifest.json); after upstream sync run [`Patches/Red9/apply_red9_patches.py`](Patches/Red9/apply_red9_patches.py). Prefer cgm-side workarounds when possible.

16. **MRS mesh creation design contract**: [`Features/Feature_MRSMeshCreation.md`](Features/Feature_MRSMeshCreation.md) — module proxy vs puppet mesh, face `meshBuild`/`proxyBuild`, `block_proxy_mesh_flow`, batch post (`proxyMesh_verify` → `puppetMesh_create`), skin-unify vs proxy dup, `puppet_geoGroup_get` / protected delete, normals and `color_mesh` helpers. Timeline on [`Branches/Archive/Branch_Face26.md`](Branches/Archive/Branch_Face26.md). Update when changing face block mesh attrs, `build_proxyMesh` / `create_simpleMesh`, or puppet-level mesh unify.

17. **cgmMeta API scope**: [`Features/Feature_CgmMetaAPI.md`](Features/Feature_CgmMetaAPI.md) — **`cgmNode`** / **`cgmObject`** / **`mClass`** subclasses; **no new instance methods without explicit user approval**; **`mClass` edits → prompt user for `CGM._reload`** (never partial meta reload in tool `reload_dependencies()`). Rules: [`meta-runtime.md`](.claude/rules/meta-runtime.md) (`msgList_*` / **`ml_*`** for ordered scene-linked lists; `m*` / `ml_*` / `md_*` naming), [`reload.md`](.claude/rules/reload.md), [`reuse-and-placement.md`](.claude/rules/reuse-and-placement.md).

18. **Bezier IK design contract**: [`Features/Feature_BezierIK.md`](Features/Feature_BezierIK.md) — Segment **`ikSetup=bezier`** + **`segmentType=parent`**; **`segmentType=bezier`** / ribbon segment types; **`rig_inflate`** after **`rig_segments`** for direct-parent inflate. Ribbon segment: overlay only (**`leave_joint_volume_wiring`** — do not **`bezier_spline_stretch`** **`replaceExisting`** on seg joints post-**`IK.ribbon`**). **`RIGFRAME.bezier`**, **`bezier_spline_stretch`**, **`segment_inflate_parent_rig_direct_controls`**. Timeline: [`Branches/Archive/Branch_BezierIK.md`](Branches/Archive/Branch_BezierIK.md). Update when changing bezier lib/MRS paths, **`rig_inflate`**, or inflate on ribbon segment.

19. **BlockCreate placement helpers design contract**: [`Features/Feature_BlockCreateHelpers.md`](Features/Feature_BlockCreateHelpers.md) — **`mrsHelpers`** msgList (`helpers_*`), Initialize/Build, height baseline pivots along profile **shapeDirection**, build size/snap, `blockCreate_open` reload. Timeline: [`Branches/Branch_Jan2026.md`](Branches/Branch_Jan2026.md). Update when changing `Helpers.py`, BlockCreate helper UI, or `mrsBlockCreate` entry.

20. **MRS pivots design contract**: [`Features/Feature_MRSPivots.md`](Features/Feature_MRSPivots.md) — block **`addPivot`** (`simple` / `wobble*` / **`ballRotate`**), prerig **`pivotHelper`** → **`RIGSHAPES.pivotShapes`** → **`BLOCKUTILS.pivots_setup`** → **`pivotResult`**; ground frame = **`base_pivotHelper`**; ballRotate **`ballRoll`** (translate) / **`ballSpin`** (rotate at ball center) groups; Handle **joint helper must be aligned to the base pivot space**. Timeline: [`Branches/Branch_Fall26.md`](Branches/Branch_Fall26.md). Update when changing `pivots_setup`, `pivotShapes`, `add_ball_auto_roll`, or block pivot prerig.

21. **Scene browser design contract**: [`Features/Feature_Scene.md`](Features/Feature_Scene.md) — mrsScene column navigation (category → asset → subtype → sets → variation → version) driven by the filesystem (`hasSub` / `hasVariant`), subtype folder resolution incl. **`<asset root>`** for mixed asset folders, file-row actions, and the rule that every scene write goes through **`prepare_maya_scene_for_save`** (P4 checkout prompt). Export internals stay in item 5; list styling in `Feature_CgmToolUI.md`. Timeline: [`Branches/Branch_Fall26.md`](Branches/Branch_Fall26.md). Update when changing `Scene.py` navigation, path properties, or save/replace actions.

22. **MRS block name modifier design contract**: [`Features/Feature_MRSNameModifier.md`](Features/Feature_MRSNameModifier.md) — MRS block name modifier (`cgmNameModifier`): block attr, naming flow, Builder popup and scroll label. Timeline: [`Branches/Branch_Fall26.md`](Branches/Branch_Fall26.md).

23. **cgm naming system contract**: [`Features/Feature_CgmNaming.md`](Features/Feature_CgmNaming.md) — cgm naming system contract: name tags and token order, doName/nameTools, MRS block → joint/control naming, Builder scroll label.

24. **MRS name root design (proposed)**: [`Features/Feature_MRSNameRoot.md`](Features/Feature_MRSNameRoot.md) — front-of-name token `cgmNameRoot` (`Paul_L_arm_settings`), set on a block (normally the master) and inherited by child blocks from the nearest ancestor that sets it. Timeline: [`Branches/Branch_Fall26.md`](Branches/Branch_Fall26.md).
25. **Block loft mesh design contract**: [`Features/Feature_BlockLoftMesh.md`](Features/Feature_BlockLoftMesh.md) — **`block_utils.create_simpleLoftMesh`**, the rig-free generic fallback in **`create_simpleMesh`** for blocks without their own override (**limb**, **segment**). Keeps the three cap concepts apart — **`cap`** (argument, default `True`, never passed by the generic caller), **`_b_loftCollapseCap`** (forced `False` for **`_l_simpleLoftOpenCapBlockTypes`**), **`b_doPivot`** (pivotHelper foot/top sections) — plus `loftDegree`/`loftSplit`/`loftSides` attr dependencies and the **`loft plan`** diagnostic log. Timeline: [`Branches/Branch_Face26.md`](Branches/Branch_Face26.md). Update when changing `create_simpleLoftMesh`, the cap/pivot conditions, `loftMode` resolution, or the loft attr set on any block.
20. **MRS known issues & gotchas**: [`Features/Feature_MRSKnownIssues.md`](Features/Feature_MRSKnownIssues.md) — log of MRS build behavior that is by design but easy to misdiagnose (e.g. **MRS-001**: handle **`mirrorSetup`** `auto`/`on` flips the main control 180° in `rig_shapes`). Check it before patching orientation/shape bugs in block builds. Timeline: [`Branches/Branch_Fall26.md`](Branches/Branch_Fall26.md). Add an entry whenever a misdiagnosis is resolved.

## Python 2 backport (exceptional)

1. Use **[`cgmTools-py2-backport.code-workspace`](cgmTools-py2-backport.code-workspace)** so the legacy **py2** tree is a workspace folder, **or** add your py2 checkout via **Add Folder to Workspace…**.
2. Edit the **py2 folder path** in that workspace file if your checkout is not `../../repos/cgmTools` relative to this repo.
3. Follow **[`Plans/PY2_BACKPORT_PLAN.md`](Plans/PY2_BACKPORT_PLAN.md)**.
4. When finished, switch back to **`cgmTools.code-workspace`** so py2 is not indexed during normal py3 work.

## Repo layout

| Path | Purpose |
|------|---------|
| `cgmToolsDev/` | Bridge: rules, workspaces, `Plans/`, `Features/`, `guides/` |
| `cgmToolsPy3/` (separate clone) | Ship-only Maya tools (Python 3) |
