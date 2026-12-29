# Branch: jburton/Fall26

## 📋 Quick Info
**Status**: Active  
**Created**: November 10, 2026  
**Last Updated**: December 29, 2026  
**Last Updated**: November 12, 2026  
**Last Updated**: December 1, 2026  
**Last Updated**: December 7, 2026  
**PR**: Pending  
**py3 checkout**: `jburton/Fall26` (cut from `main` at `86b4b39`, after the Face26 merge — `__BRANCH` = `Fall26`, `__RELEASE` = `26.11.06.01` in `cgm_General.py`)

## 🎯 Goals
[2-3 sentence summary of what this branch accomplishes — TBD. Fall 2026 working branch following the Face26 and BezierIK merges.]

## 📚 Related Documentation
- **[Branch_Face26.md](Archive/Branch_Face26.md)** - Previous branch (merged via PR #19); facial block, Segment, and cgmMeta hierarchy work
- **[Branch_BezierIK.md](Archive/Branch_BezierIK.md)** - Previous branch (merged via PR #18); Bezier/spline IK and ShotList UI
- **[NewBranch_Guide.md](../Guides/NewBranch_Guide.md)** - Branch doc format
- **[Feature_MRSPivots.md](../Features/Feature_MRSPivots.md)** - MRS pivot pipeline, ballRotate frames
- **[Feature_SceneExportFlow.md](../Features/Feature_SceneExportFlow.md)** - Scene export pipeline; rig naming / unbaked rig options
- **[Feature_Scene.md](../Features/Feature_Scene.md)** - Scene browser navigation, subtype resolution (`<asset root>`), file-row save/replace + P4
- **[Feature_MRSNameModifier.md](../Features/Feature_MRSNameModifier.md)** – MRS block name modifier (cgmNameModifier) design
- **[Feature_MRSNameRoot.md](../Features/Feature_MRSNameRoot.md)** – MRS name root (cgmNameRoot, inherited down blocks) design, proposed
- **[Feature_CgmNaming.md](../Features/Feature_CgmNaming.md)** – cgm naming system contract (tags, order, MRS flow)
- **[Feature_MRSMeshCreation.md](../Features/Feature_MRSMeshCreation.md)** - Proxy mesh routing; Handle proxyGeo group lock
- **[Feature_MRSWiring.md](../Features/Feature_MRSWiring.md)** - MRS wiring contract; mirror discovery registration (limb bezier `segmentHandle`)

## 🗓️ Timeline

### November 10, 2026 - Branch Created
**What**: Created `jburton/Fall26` in cgmToolsPy3 from `main` after the Face26 merge; started this branch doc  
**Files**: 
- NEW: `Branches/Branch_Fall26.md` (cgmToolsDev)
- EXTENDED: `cgm/core/cgm_General.py` (`__BRANCH` = `Fall26`)

**Features**:
- Release metadata branch string set to Fall26

**Decisions**:
- Branch starts from a clean `main` (no commits ahead yet)

**Status**: ✅ Complete

### November 10, 2026 - ballRotate pivot on rotated ground plane
**What**: Handle/Segment `addPivot = ballRotate` rolled wrong when the base pivot wasn't world-aligned, and sank into the ground at 45°.  
**Files**: 
- EXTENDED: `cgm/core/mrs/lib/block_utils.py` (`pivots_setup`, ballRotate branch)
- NEW: `Features/Feature_MRSPivots.md` (cgmToolsDev)

**Features**:
- `ballRoll` group (zeroed in tilt frame, parented before wiring) receives roll translate; `ballSpin` child at ball center receives rotation; `pivotResult` parents under `ballSpin`
- Radius = half `pivotBall` bbox (was full diameter)

**Decisions**:
- Ground plane = `base_pivotHelper` frame (artist-rotatable); ball center/size = `ball_pivotHelper`
- Handle with `rotPivotPlace = jointHelper` needs the joint helper aligned to the base pivot space — documented, not enforced (no helper yet)

**Status**: ✅ Verified in Maya (user, with joint helper aligned)

### November 11, 2026 - Shot list refreshes on scene open
**What**: Open Shot list (`Shots.ShotUI`, "Sub Animation List") now reloads its rows on Maya **SceneOpened** (File → Open / New) — same pattern as Builder, setTools, cgmDynSimTool.  
**Files**: 
- EXTENDED: `cgm/core/mrs/Shots.py` (`CreateWindow` scriptJob, `uiFunc_on_scene_change`, `uiFunc_refresh_after_scene_open`, `LoadAnimList` reset)

**Features**:
- `SceneOpened` scriptJob parented to the window → `mc.evalDeferred(..., lp=True)` → `RefreshShotListUI()`
- `LoadAnimList` clears `animDict` / `animList` / `animListNode` first, so a scene with no `AnimListNode` shows an empty list instead of the previous scene's shots

**Decisions**:
- `ShotUI` is a raw `mc.window`, not a zoo `BaseMelWindow`, so it calls `mc.scriptJob(event=('SceneOpened', ...), parent=self.window)` directly instead of `setSceneChangeCB`

**Status**: 🔄 Verify in Maya (open scene with shots → open scene without → File → New)

### November 11, 2026 - Scene rig export naming + unbaked rig export
**What**: Two new project export options for Scene rig export (mode 3): pick the rig FBX name source, and skip bake/animation on rig export.  
**Files**: 
- EXTENDED: `cgm/core/mrs/lib/scene_export_utils.py` (`rig_export_file_name`, `resolve_rig_export_file_name`; `sub_asset` / `variation` / `rig_export_name` on `resolve_export_fbx_paths`)
- EXTENDED: `cgm/core/mrs/Scene.py` (`ExportScene` kwargs `rigExportName`, `bakeRigExport`, `variation`; `RunExportCommand`, `batch_buildFile`, `BatchExport` wiring)
- EXTENDED: `cgm/core/tools/lib/project_utils.py` (`_exportOptionSettings`: `rigExportName`, `bakeRigExport`)
- EXTENDED: `cgm/core/cgm_General.py` (`fbx_export_preamble(include_animation=)`)
- EXTENDED: `cgm/assets/example_project.cfg`
- EXTENDED: `Features/Feature_SceneExportFlow.md` (cgmToolsDev)

**Features**:
- **Rig export naming** (`rigExportName`): `namespace` (default, legacy `{refNamespace}_rig.fbx`) or `generated` (`{asset}_{subAsset}_{variation}_rig.fbx`, e.g. `Crate_Hero_red_rig.fbx`; `rig` always last, missing tokens dropped)
- **Bake rig export** (`bakeRigExport`, default **off**): rig export skips `Bake()` and writes FBX with the Animation group off; prep + FBX still run. On = legacy bake
- Preflight and `ExportScene` share one name resolver, so planned path = written path

**Decisions**:
- Asset token for `generated` = `exportAssetPath` leaf (browser asset), so interactive and batch agree without a new kwarg
- Sub asset / variation are Sets / Variation list **folders** only (version files in those lists are ignored)
- Fixed batch payload key mismatch: RunExportCommand wrote `subSet`, BatchExport read `set` — now reads `subSet` with `set` fallback; batch queue now sends `subSet` + `variation`
- Multi-root rig (combined FBX) still uses browser `exportName` — not changed

**Status**: ✅ Verified in Maya (user)

### November 12, 2026 - Scene Replace File prompts P4 checkout
**What**: Scene file-row right-click **Replace File** now runs the normal P4 checkout / writability prompt before overwriting, instead of failing on a read-only (not checked out) file.  
**Files**: 
- EXTENDED: `cgm/core/mrs/Scene.py` (`file_replace`)
- EXTENDED: `Features/Feature_PerforceIntegration.md` (cgmToolsDev — Replace File added to wired callers)

**Features**:
- After the "Replacing : …" confirm, calls `PATHUTIL.prepare_maya_scene_for_save(filePath, mDat=self.mDat)` — same path as Save As / Save Version; cancel or checkout failure logs and aborts before `mc.file(s=True)`
- Refreshes browser lists (`_republish_navigation_lists`) after save so the row's P4 status updates

**Decisions**:
- Kept the existing overwrite confirm; the checkout prompt follows it (two dialogs: overwrite intent, then P4)

**Status**: ✅ Verified in Maya (user)

### November 12, 2026 - Scene asset-root files (mixed asset folder)
**What**: When `content/<type>/<asset>/` holds subfolders **and** loose `.ma`/`.mb`, the Scene Type (subtype) menu gets a last **`<asset root>`** entry that lists the asset-level files. Before, every subfolder became a subtype and the loose files were unreachable.  
**Files**: 
- EXTENDED: `cgm/core/mrs/Scene.py` (`_SUBTYPE_ASSET_ROOT`, `_subtype_is_asset_root`, `_subtype_file_token`; `uiFunc_assetList_select`, `buildMenu_subTypes`, `hasSub`, `_resolve_subType_container_path`, `_version_list_include_filename`, `exportFileName`, Save Version / Ref naming, `_exportSubTypeDirName`, `rename_below`)
- NEW: `Features/Feature_Scene.md` (cgmToolsDev — Scene browser contract; navigation section moved here from `Feature_CgmToolUI.md`)

**Features**:
- `<asset root>` resolves `path_subType` to `path_asset` with `hasSub` forced off → files in panel 2, same as a type-only layout
- File/export names drop the subtype token (`{asset}_01.mb`, `{asset}.fbx`)

**Decisions**:
- Sentinel appended last so config subtype index lookups (`assetType_get(...)['content'][subTypeIndex]`) stay aligned
- Only offered when the asset folder is mixed; asset folders with only files keep the existing no-subtype layout
- Not renameable; skipped by Create Asset subtype `mkdir` loop and plural/legacy dir fix-up
- Interactive Export from a scene opened at asset root still needs ≥3 path tokens (pre-existing `RunExportCommand` limit) — not changed

**Status**: 🔄 Verify in Maya (mixed asset → pick `<asset root>` → open / Save Version / Replace; switch back to a real subtype)

---

### November 16, 2026 - Prerig-authored bezier (`ikSplineBezierMode=prerig`)
**What**: Auto-generated bezier curves didn't follow joint flow. New `ikSplineBezierMode` value `prerig` builds an editable bezier at prerig that places the joints and is the curve the rig's bezier IK uses. Sub-branch `jburton/Fall26_bezierPrerig` (cgmToolsPy3).  
**Files**: 
- EXTENDED: `cgm/core/mrs/lib/shared_dat.py` (`ikSplineBezierMode` enum adds `prerig`)
- EXTENDED: `cgm/core/mrs/lib/bezier_ik_block_utils.py` (`block_bezier_prerig_curve_active` gate, `bezier_prerig_curve_copy_for_rig`, shared prerig build: `prerig_bezier_curve_build`, `prerig_bezier_handles_ride`, `prerig_attach_to_curve_fraction`, `prerig_parent_world_space`)
- EXTENDED: `cgm/core/mrs/blocks/organic/head.py`, `segment.py` (`prerig`, `create_jointHelpers`)
- EXTENDED: `cgm/core/mrs/lib/rigFrame_utils.py` (`bezier` → `useBezierCurve`), `cgm/core/rig/ik_utils.py` (`bezier_spline(driverMatchBezier=)`)
- EXTENDED: `cgm/core/lib/curve_Utils.py` (`getPercentPointOnCurve` accepts bezierCurve; `create_bezier_nurbs_curve(bezier=)`), `cgm/core/mrs/lib/block_utils.py` (`controls_get` appends tangent handles last)
- UPDATED: `Features/Feature_BezierIK.md` (§ Prerig-authored bezier)

**Features**:
- Bezier anchors = first prerig handle, ikMid helpers, last prerig handle; tangent handles per anchor (decomposeMatrix → CVs), anchor → tangent lines, bezier-order pickwalk
- Interior prerig handles and joint helpers ride the bezier by arc length (motionPath fractionMode)
- Rig copies the prerig curve; spline IK driver is an exact nurbs copy of the bezier (`driverMatchBezier`)

**Decisions**:
- Hard gate: Head `neckIK=bezier` / Segment `ikSetup=bezier` **and** mode `prerig` — everything else unchanged
- Joints ride the bezier, not `drivenCurve` — measured up to ~2 units off, caused the IK-on jump
- ikMid anchors follow the form-only track curve to avoid a DG cycle

**Status**: ✅ Head and Segment verified in Maya (joints + IK driver 0.0 off the bezier at rest, no jump on IK) · PR [jjburton/cgmToolsPy3#20](https://github.com/jjburton/cgmToolsPy3/pull/20) → `jburton/Fall26`

---

### November 23, 2026 - Scene P4 Reconcile (directory level)
**What**: Scene asset, sets, variation and version popups get a **Reconcile** item next to Get Latest Revision. It runs a preview, confirms with add/edit/delete counts, then applies to the default changelist.  
**Files**: 
- EXTENDED: `cgm/core/lib/perforce.py` (`reconcile_directory`)
- EXTENDED: `cgm/core/mrs/Scene.py` (Reconcile menu item and handler)
- EXTENDED: `Features/Feature_PerforceIntegration.md` (cgmToolsDev)
- cgmToolsPy3 commit `61e316e` on `jburton/Fall26`

**Features**:
- Preview runs `p4 reconcile -n -a -e -d <dir>/...`
- Confirm shows add/edit/delete counts (raw lines if the wording is not recognized)
- Apply reconciles into the default changelist, then refreshes the lists

**Decisions**:
- Preview first, so the artist sees the counts before anything is opened in P4

**Status**: 🚧 Untested in Maya

---

### December 1, 2026 - Scene auto up-axis switch on open
**What**: New Scene Options menu item **Auto Up-Axis Switch on Open** (optionVar `cgmVar_sceneUI_auto_up_axis_on_open`, default on). Maya does not store or apply upAxis on open, so after Load File / Open In Maya / Open Rig the file's axis is detected from its startup top/front ortho cameras and the full Switch Up runs when it differs from the session.  
**Files**: 
- EXTENDED: `cgm/core/lib/mayaSettings_utils.py` (`sceneUp_detect_from_cameras`, `sceneUp_refresh_view` split out of `sceneUp_switch`; `homeCommand` read/restore fixed on the camera shape)
- EXTENDED: `cgm/core/mrs/Scene.py` (Options menu item, deferred detect after open)
- EXTENDED: `Features/Feature_Scene.md` (cgmToolsDev — Auto Up-Axis Switch on Open)
- cgmToolsPy3 commit `b17e2df` on `jburton/Fall26`

**Features**:
- Detection runs deferred until idle, after `findStartUpCamera` substitution
- Fixed `homeCommand`: it was queried on the transform, so the read/restore was a no-op; now handled on the camera shape

**Decisions**:
- Detect from the startup cameras rather than a stored upAxis, since Maya does not apply the file's axis on open
- Not hooked into batch export opens

**Status**: ✅ Verified in Maya (user, both directions: Y-up session to Z-up file, and back)

---

### December 3, 2026 - Scene P4 Reconcile: skip Scene trash files
**What**: Reconcile on a Scene folder opened `*_MRSbatch.py` files for add. The `reconcile -a` path bypassed `is_scene_trash_file`, and the workspace `.p4ignore` files don't list them.  
**Files**: 
- EXTENDED: `cgm/core/lib/perforce.py` (`reconcile_directory`)
- EXTENDED: `cgm/core/mrs/Scene.py` (trash-aware listings)
- EXTENDED: `Features/Feature_PerforceIntegration.md` (cgmToolsDev)
- cgmToolsPy3 commit `06a4b5b` on `jburton/Fall26`

**Features**:
- `reconcile_directory` previews the folder, drops `is_scene_trash_file` entries (`*_MRSbatch.py`, `*_batch.py`, Maya temp; patterns from `SHARED.l_sceneTrashEndMatch`), and applies only the confirmed explicit file paths, escaped and in batches of 200
- Confirm dialog shows a skipped-trash count
- Scene listings use `is_scene_trash_file` instead of `'MRSbatch' in f`, so they also hide `_batch.py` and Maya backup files

**Cleanup**: any already-opened adds need `p4 revert -k //...MRSbatch.py`

**Status**: Tested in Maya 2026-12-17 (Josh: good)

---

### December 4, 2026 - Scene popup crash fix (rebuild inside postMenuCommand)
**What**: Scene right-click popups crashed Maya after long sessions. File-list popups were deleted and recreated inside their `postMenuCommand`, a use-after-free on the open QMenu.  
**Files**: 
- EXTENDED: `cgm/core/mrs/Scene.py` (`_popupPmc_build`, `_popup_pmc_guard`, `UpdateAssetTSLPopup`)
- EXTENDED: `Features/Feature_Scene.md` (cgmToolsDev)
- cgmToolsPy3 commit `2916fa8` on `jburton/Fall26`

**Features**:
- A healthy popup is never rebuilt at post time
- A dead or empty popup is rebuilt deferred via `_defer_ui`
- The implied-row list select is deferred via `_defer_ui`
- Popup builds are wrapped in `_popup_pmc_guard`
- Existence is probed with `len(popup)`, because `mc.popupMenu(exists=True)` false-negatives on these menus

**Status**: ✅ Menus verified in Maya; long-session crash fix still pending verification

**Reference**: [Feature_Scene.md](../Features/Feature_Scene.md)

---

### December 7, 2026 - Scene popup item commands deferred
**What**: Right-click Replace still crashed Maya after the December 4 fix. Popup item commands ran synchronously from the QAction, saving scenes and repopulating the scroll list while the popup was still dispatching.  
**Files**: 
- EXTENDED: `cgm/core/mrs/Scene.py` (`file_replace` -> `_file_replace_run`, Rename, Open/Save Maya here, Open In Maya, Send To Project)
- EXTENDED: `Features/Feature_Scene.md` (cgmToolsDev)
- cgmToolsPy3 commit `f616225` on `jburton/Fall26`

**Features**:
- Replace, Rename, Open/Save Maya here, Open In Maya and Send To Project run via `_defer_ui` after the menu closes
- Click-time state is captured in the lambda before deferring

**Status**: ✅ Verified in Maya

**Reference**: [Feature_Scene.md](../Features/Feature_Scene.md)

---

### December 9, 2026 - Scene P4 Sync: noclobber writable files
**What**: Scene Sync directory reported the whole directory as failed (`Can't clobber writable file X`) when a file was writable locally but not opened in P4 (client noclobber), although p4 synced the rest. Now only those files are flagged and the user chooses what to do.  
**Files**: 
- EXTENDED: `cgm/core/lib/perforce.py` (`_p4run_sync`, `sync_directory`, `sync_file`; new `edit_files`, `sync_files_force`, `_run_on_paths_batched`)
- EXTENDED: `cgm/core/tools/Project.py` (`uiProject_p4_sync_clobber_resolve`, shared)
- EXTENDED: `cgm/core/mrs/Scene.py` (calls it after directory sync and after the multi-file sync loop)
- EXTENDED: `Features/Feature_PerforceIntegration.md` (cgmToolsDev)
- cgmToolsPy3 commit `0d56fc7` on `jburton/Fall26`

**Features**:
- Clobber-only errors become `clobbered` + `partial` with `ok=True`, so the fstat flush and list refresh still run
- Dialog: Open for Edit (keep local) / Force Sync (overwrite local, discards changes) / Skip (default)
- Logs: `P4 Sync: N writable file(s) not synced (noclobber)`, `P4 Sync clobber choice: ...`, `P4 Sync clobber result: ...`

**Status**: Verified in Maya 2026-12-09 (Josh confirmed it worked)

---

### December 9, 2026 - BlockCreate helper UI: refresh icon, Resize
**What**: Helper status row in BlockCreate. Refresh becomes an icon button, and a new Resize button sets registered helpers to the UI base size.  
**Files**: 
- EXTENDED: `cgm/core/mrs/Helpers.py` (`uiFunc_helpers_resize`, refresh button)
- EXTENDED: `Features/Feature_BlockCreateHelpers.md` (cgmToolsDev)
- cgmToolsPy3 commit `d86794c` on `jburton/Fall26`

**Features**:
- Refresh uses `refresh.png` icon button (same pattern as `dynFKTool._dynfk_icon_btn_kw` and `Project.py`)
- Resize sets each helper's scale to the UI base size X/Y/Z fields, the same value `createBlockHelper` applies
- With no helpers registered, Resize logs a warning and no-ops

**Status**: Tested in Maya 2026-12-17 (Josh: good)

---

### December 9, 2026 - MRS Head: sided settings name tag
**What**: A Head block with side left/right built its settings control without the side name tag.  
**Files**: 
- EXTENDED: `cgm/core/mrs/blocks/organic/head.py` (`rig_shapes`: mSettings, mLookAt, mRoot, mNeckIKRoot)
- cgmToolsPy3 commit `14fd112` on `jburton/Fall26`

**Root cause**: `rig_shapes` Settings block (~2785) does `mSettings = settingsHelper.doDuplicate()` and only `ATTR.copy_to(_short_module,'cgmName',...)`; `cgmDirection` / `cgmModifier` were never copied from the module. `limb.py` `rig_shapes` (6490, 6583) copies all three. The prerig helper (`head.py` ~1197-1200) carries the block's `cgmName` and `cgmType='shapeHelper'`, no `cgmDirection`.

**Features**:
- limb-style tag loop (`cgmName`, `cgmDirection`, `cgmModifier`) on mSettings, mLookAt, mRoot, mNeckIKRoot
- Boundary logs: `|rig_shapes| >> settings source module: <module> | side: <side>` and `|rig_shapes| >> settings name tags | cgmName: ... | cgmDirection: ... | cgmModifier: ... | name: ...`

**Verify in Maya**: build a Head block with side=left; the settings log shows `cgmDirection: left` and the settings control name carries the L/left side token like other left controls. Centre head unchanged (`cgmDirection` None). Not run: py_compile (no python on this shell).

**Follow-up (Dec 9, cgmToolsPy3 `198fa2c` on `jburton/Fall26`)**: High/Medium gaps fixed in `head.py`. New helper `_head_module_side_tags_name(mObj, short_module, str_func, label)` (~2548) copies module `cgmDirection`/`cgmModifier` (only when set), `doName()`, logs. Applied to `mIK` (headIK; also `settings`/`controlIK`), `mFKHead` (headFK; mIKHead inherits its tags), `mIKHeadDriver`, `mNeckEndBezierIK`, `mIKBaseCrv`. Neck `mMidIK` (`rig_skeleton` ~2402) now drops direction/modifier from the `getNameDict` string and carries them as tags (limb.py ~5966 pattern). `cgmName` is not copied by the helper, so centre names are unchanged. 14fd112 sites left as they were.
- Boundary logs: `|rig_shapes| >> <label> name tags | cgmName: ... | cgmDirection: ... | cgmModifier: ... | name: ...` (labels `headIK`, `headFK`, `ikHeadDriver`, `neckEndBezierIK`, `ikBase`); `|rig_skeleton| >> midIK name tags | ...`
- Not changed: `mBaseExtendIK` / `mEndExtendIK` (~2404-2461) sit inside a `"""` dead-code string.
- Verify in Maya: side=left Head, each log shows `cgmDirection: left` and names carry the left token; centre Head names identical to before. `mIKHeadDriver` has no cgmName, so on left it names like `left_ikHeadDriver`. Check no name collisions.

**Still open (low)**:
- mSettings keeps stale `cgmType='shapeHelper'` from the duplicated helper; verify the final name after `MODULECONTROL.register`
- settings colored via `mHandleFactory.color(...,'sub')` without `_side` (~2819); side `colorControl` commented
- mirror register `== 'Centre'` branches ~3077/3213; check L/R handling
- a centre module with a `cgmModifier` its joints lack would now add it to those control names (helper copies any set modifier)

**Status**: 🚧 Untested in Maya

### December 14, 2026 - P4 Submit: missing opened files prompt

**What**: P4 Workflow submit failed with raw p4 stderr `open for read: D:\p4\...\AN_idle_temp.fbx: The system cannot find the file specified.` because a file opened for add in the changelist no longer existed on disk. Submit now detects those files and asks to remove them from the changelist.

**Files**: code = cgmToolsPy3 `9427b11` on `jburton/Fall26` (`cgm/core/lib/perforce.py` `find_missing_opened_entries`; `cgm/core/tools/p4Tool.py` `uiFunc_submit_resolve_missing_files`, called from `uiFunc_changelist_submit` before the description prompt). Docs = cgmToolsDev `b0cf7d7`, pushed to origin/main.

**Features**:
- Checks the files that would be submitted (selection, else the whole changelist); skips `delete`, `move/delete`, `purge`
- Confirm dialog lists the missing files; Yes runs `p4 revert -k` (disk untouched) then submits the remaining files (partial or whole changelist); No/dismiss cancels
- Nothing left after removal: warns and stops
- Logs: `P4 Submit: N opened file(s) missing on disk`, `P4 Submit: missing on disk: {path} ({action})`, `P4 Submit: removed missing file from changelist: {path}`, `P4 Submit: cancelled, N missing file(s) left in changelist`, `P4 Submit: nothing left to submit in changelist {change} after removing missing files`

**Root cause**: `p4 submit` reads opened add/edit files from disk; any missing one fails the whole submit with raw stderr, and no pre-check existed. Unresolved: why `AN_idle_temp.fbx` existed and vanished is unknown. Likely source: export preflight (`Scene.py` ~9476 -> `path_utils.preflight_export_output_paths` -> `edit_or_add`) opens the real planned export path before the FBX is written, so an export that fails or aborts after preflight leaves an add open for a never-written file; no code deletes it afterward.

**Verify in Maya**: (1) `p4 revert -k` on a file missing from disk; (2) partial (checked rows) vs whole-changelist submit after removal; (3) `p4 where` fallback can return a UNC/client-syntax path, so `os.path.exists` may give a false "missing". Open a file for add, delete it on disk, Submit from P4 Workflow: dialog lists it; Yes -> log `removed missing file from changelist`, remaining files submit, the missing file is gone from the changelist. No -> `cancelled` warning, nothing changed. Also try with every file missing (nothing-left warning). Not run: py_compile passed on mayapy; no UI test.

**Open follow-up**: Scene export opens the add before the FBX is written (`mrs/Scene.py` ~9476, via `path_utils.preflight_export_output_paths` -> `edit_or_add`), so an aborted or failed export leaves a dangling add for a file that never existed.

**Status**: Tested in Maya 2026-12-17 (Josh: good for now)

### December 14, 2026 - BlockCreate: Options menu + Auto set side toggle

**What**: BlockCreate's top "Setup" menu is now "Options" and has a checkbox "Auto set side". On (default, legacy behavior): `cgmRigBlock.__init__` infers side from the first selected transform's world X (>= .05 left, <= -.05 right) and that overrides the `side` kw. Off: no inference; the Side option menu value is used, and when it is `none` the block default applies.

**Files**: code = cgmToolsPy3 `5535426` on `jburton/Fall26` (`mrs/Builder.py` `ui_createBlock.insert_init` / `buildMenu_setup` / `uiFunc_toggle_autoSetSide` / `uiFunc_create`; `mrs/RigBlocks.py` `cgmRigBlock.__init__`). optionVar `cgmVar_cgmMRSBlockCreateAutoSetSide` (int, default 1). The UI passes `autoSide` in the create kws; it is not a node attr, so the on-call attr loop ignores it. Other `cgmRigBlock` callers omit it and keep inferring.

**Explicit side wins**: inference runs only when Auto set side is on AND the kw side is empty/`none`; a chosen Side is never overridden (log reason `skipped: explicit side`).

**Note**: the inference reads the Maya *selection*, not the helper (`uiFunc_create` does not select it); helper world X is not read here.

**Log proving new code ran**: `|<func>| >> side resolve | autoSide: True/False | kw side: ... | resolved side: ...` (RigBlocks, info) and `|uiFunc_toggle_autoSetSide| >> Auto set side: True/False`.

**Verify in Maya**: reload Builder + RigBlocks (core reload, since `cgmRigBlock` body changed: `import cgm.core as CGM; CGM._reload()`). Menu reads Options; toggle persists across Maya restart; with a selected object at X>0: On -> left, Off with Side=none -> default side, Off with Side=right -> right.

**Status**: Tested in Maya 2026-12-17 (Josh: good)

---

### December 15, 2026 - MRS bezier prerig: joint helpers follow handles when counts match

**What**: With `ikSplineBezierMode=prerig`, joint helpers did not follow their prerig handles when joint count equaled handle count (Segment numJoints, Head neckJoints+1). Root cause: an `and not mBezierPrerig` gate in `create_jointHelpers` (segment.py, head.py) skipped the count-match branch for prerig. Fix: the gate is removed; on a count match each helper pointConstrains to its matching prerig handle, otherwise helpers ride the prerig bezier by arc-length fraction.

**Files**: code = cgmToolsPy3 `b41b01e` on `jburton/Fall26` (`mrs/blocks/organic/segment.py`, `mrs/blocks/organic/head.py` `create_jointHelpers`; `mrs/lib/bezier_ik_block_utils.py` docstring only). New boundary log: `|create_jointHelpers| >> jointHelpers | bezierPrerig: <bool> | joints: N | handles: M | branch: handleMatch|curve`.

**Verify in Maya**: Head and Segment with `ikSplineBezierMode=prerig` and matching counts: joint helpers move with their prerig handles. Mismatched counts: helpers stay on the curve by fraction. Confirm the log line with `branch: handleMatch` appears (stale session if it does not).

**Status**: Verified in Maya 2026-12-15 (Josh)

---

### December 15, 2026 - Head: guard missing prerigLoftMesh (neckJoints == 1)

**What**: `organic/head.py` `build_proxyMesh` read `getMessage('prerigLoftMesh', asMeta=True)[0]` unguarded; a deleted/absent loft mesh broke the rig build. Now `getMessageAsMeta`, `log.warning` ("no prerigLoftMesh | skipping neck proxy (neckJoints == 1)") and the neck proxy step is skipped. `segment.py` intentionally untouched. The puppetMeshMode copy of the read (~l.5884) sits inside a docstring (dead code) but is guarded too.

**Also fixed**: the live puppetMeshMode loop (`ml_segProxy[i]`, head.py ~l.5961-5990) now aligns `ml_segProxy` to the END of moduleJoints (head mesh is last) and skips joints with no proxy geo with a `log.warning` ("no proxy geo for <joint> | skipping puppet geo"); equal lengths behave as before.

**Verify in Maya**: Head, `neckBuild` on, `neckJoints == 1`, loft mesh deleted: build completes, warning appears, then a puppetMeshMode (puppet mesh) build: completes, warning per skipped joint.

**Status**: Tested in Maya 2026-12-17 (Josh: good)

---

### December 15, 2026 - MRS block name modifier: design (awaiting approval)
**What**: Design for a block-level `cgmNameModifier` that carries into limb joint and control names, plus a Builder add/edit/remove popup and the scroll-list label. Full design is in [Feature_MRSNameModifier.md](../Features/Feature_MRSNameModifier.md).
**Key decisions to approve**: reuse the existing `cgmNameModifier` token as a string attr on the block, added on demand. Per-node modifiers (`roll`, `settings`, `hinge`) merge to `<block>_<node>` through `BU.nameModifier_get`. Bezier tangent-sub sites are excluded because their value is compared. Label: `"arm" upper`.
**Status**: 📐 Design only, with no cgmToolsPy3 changes.
**Also**: naming-system contract written: [Feature_CgmNaming.md](../Features/Feature_CgmNaming.md).
**Revision (Dec 15)**: Josh revised the design. The block modifier now folds into the name base (`cgmName`, e.g. module partName `L_arm_upper`, joint `shoulder_upper`) through one helper `block_utils.nameBase_fold`; it is never written to a node's `cgmNameModifier`. The `nameModifier_get` merge, `<block>_<node>` merging and the bezier exclusion are dropped, so node modifiers and the bezier tangent readers are untouched. A risk audit found two breakages to fix (limb ball/toe `cgmName` compare at limb.py:11137-11151; blockDat handle matching at block_utils.py:4807-4822) and the blockDat/mirror keep-lists that must carry the attr. Open: warn vs refuse on edit after build, blockDat index fallback vs re-save, fold form handles (recommend yes), label format, `doName` cgmName loop.

---

### December 16, 2026 - MRS limb block name modifier implemented
**What**: MRS limb block name modifier implemented (cgmToolsPy3 7deb6c4): block `cgmNameModifier` folds into the name base via `block_utils.nameBase_fold`; Builder right-click item on limb blocks; see the Implemented section of [Feature_MRSNameModifier.md](../Features/Feature_MRSNameModifier.md). Tested in Maya 2026-12-17 (Josh: good).

### December 16, 2026 - MRS name prefix: design (awaiting approval)
**What**: Design for a per-character front-of-name token so one asset can hold two characters (`Paul_L_arm_upper_settings`). Full design: now [Feature_MRSNameRoot.md](../Features/Feature_MRSNameRoot.md) (renamed; see the revision entry below). No code.
**Findings**: no existing mechanism gives a front prefix (namespaces and `getReferencePrefix` are reference-only; puppet name reaches only puppet-level nodes). `SEARCH.get_tagInfo` already inherits a missing tag from DAG parents, which a new tag reuses.
**Proposal**: new first token `cgmPrefix` in `l_cgmNameOrder` (+ `l_cgmNameTags`); owned by the master block, synced onto every block and module (`namePrefix_set/_sync`, self-heal in block `doName`); existing tag copies carry it to handles, joints and controls; partName stays prefix-free; blockDat handle matching strips it. One master/puppet per character (one puppet cannot hold two: mirror_get, mirrorIndex, shared root).
**Open**: token name, tie to master `cgmName`, partName exclusion, label on master row only, animClip identity key, prefixing hard-named puppet groups.
**Note**: `RigBlocks.py:4941` kw `nameModifier` -> `cgmNamemodifier` typo left as is (pre-existing, not on this path).
**Menus**: Builder right-click gets a direct `Remove Name Modifier`, and Block > Names gets `Name Modifier | Edit` / `Name Modifier | Remove` (cgmToolsPy3 f235689; not run in Maya).

- 2026-12-16 — cgmToolsPy3 f77c637: name modifier skeleton fix. Block cgmNameModifier was inherited via search_utils.get_tagUp (block is a DAG ancestor of prerig/form nulls) onto handles/jointHelpers, so joints got folded cgmName + 'test' (R_shoulder_test_test_sknJnt). get_tagInfo now refuses cgmNameModifier from a rigBlock ancestor; limb roll joints take cgmName from their main helper. Needs skeleton rebuild. Tested in Maya 2026-12-17 (Josh: good).

### December 16, 2026 - MRS name root: redesign (rule B decided; rest awaiting approval)
**What**: Josh redirected the name prefix: token renamed `cgmPrefix` -> `cgmNameRoot` (Josh also offered `cgmRootName`; `cgmNameRoot` picked, `cgmName*` family, less confusable with MRS root joint/block), inherited down the block hierarchy. Doc renamed to [Feature_MRSNameRoot.md](../Features/Feature_MRSNameRoot.md). No code; waits for the name-modifier skeleton fix in `block_utils.py` / `limb.py`.
**Proposal**: nearest-ancestor rule (rule B, decided by Josh 2026-12-16; master-only rule A rejected; any block may set it; `nameRootMode` enum `inherit|set` + `cgmNameRoot` cache), resolved by walking `blockParent` at block `doName` / `module_verify`; `nameRoot_set` writes the mirror block too; partName omits the master value but includes an override.
**Findings**: no `cgmNameRoot` / `nameRoot` collision in cgmToolsPy3 (nearest: unrelated `rename_root` path kwarg) and no `cgmName*` wildcard readers; reader confusion with `getBlockRoot`, `rootJoint`, `rootMotion`. New risk: `post_utils.py:1460` looks up `rootMotion_jnt` by literal name. Fixed-name puppet group literals and `blockDat_matchHandlesByNames` were not re-found; re-verify before coding.
**Open**: master `cgmName` as value, partName rule, label on set rows, animClip identity key, puppet groups.

### December 16, 2026 - MRS name root: phase 1 implemented (tested in Maya 2026-12-17, Josh: good)
**What**: cgmToolsPy3 `jburton/Fall26` 08aa392..b4ef7f1 (11 commits, not pushed): `cgmNameRoot` token, `nameRoot_*` helpers in `block_utils` / `puppet_utils`, resolve at `doName` / `module_verify`, puppet groups and master null prefixed, blockDat handle matching strips the root, Builder Names menu / popup / block editor items, re-parent hook in `blockParent_set`. Details and decisions: [Feature_MRSNameRoot.md](../Features/Feature_MRSNameRoot.md) "Phase 1 as built". Both Risk 8 (puppet group literals) and Risk 10 (blockDat name matching) came out as EXISTS.
**Phase 2 (pending)**: add the name root to the animClip identity key and the PoseManager keys, only after phase 1 is verified (Josh, 2026-12-16). Phase 1 verified 2026-12-17; phase 2 deferred by Josh (2026-12-17).
**Maya test recipe (tested in Maya 2026-12-17, Josh: good)**: checkout `D:\Repos\cgmToolsPy3` on jburton/Fall26 at b4ef7f1 or later.
1. Restart Maya or run `import cgm.core as CGM; CGM._reload()`. A full core reload is required (`l_cgmNameOrder`/`l_cgmNameTags` and RigBlocks changed). Then relaunch Builder.
2. Baseline: scene with master + limb arm (side L, with or without name modifier `upper`). No root set: names unchanged.
3. Set the master root: right-click the master block > Blocks > Names > Name Root | Edit (or the popup item "Name Root: (none)") > type `Paul` > Set.
   - Expect master block `Paul_..._masterBlock`, arm block `Paul_L_arm_upper_limbBlock`, module `Paul_L_arm_upper_part`, form/prerig handles `Paul_L_arm_upper_...`.
   - The master scroll row starts `Paul | ...`; child rows don't show it.
   - After building to rig: `Paul_L_shoulder_upper_skin_joint`, `Paul_L_arm_upper_settings`, `Paul_master`, `Paul_rig`, `Paul_rootMotion_anim`.
   - partName and the `{partName}_vis` attrs stay `L_arm_upper`.
4. Override: on a sub-block (e.g. a leg) set `Horse`. Its sub-tree becomes `Horse_...` and partName becomes `Horse_L_leg...`. The mirror block gets the same value.
5. Re-parent: move an inherit block under another tree; it renames to that tree's root. A set block keeps its own root.
6. Inherit: on the override block > Name Root | Inherit. Returns to `Paul_`.
7. Clear: on the master > Name Root | Clear. Names return to the baseline.
8. Try an invalid root `L`; confirm it is rejected with an error.

**Log lines that prove the new code ran**: `|nameRoot_set| >> <block> | set | <old> | <new>`; `|nameRoot_sync| >> <block> nameRoot: <v> (from <src>)` once per block; `|doName| >> nameRoot resolved: <v> (from <src>)`; `|nameRoot_apply| >> <puppet> | <v>` when a puppet exists; `|blockParent_set| >> name root changed by parent: <v> | resyncing <block>` on re-parent. If missing, the session is stale: do the core reload again.

#### Fix: rig build NameError BLOCKUTILS (tested in Maya 2026-12-17, Josh: good)
Rig build hit `NameError: name 'BLOCKUTILS' is not defined` in `rigShapes_utils` (and the same latent bug in `rigFrame_utils`): the `block_utils` import sat inside a commented-out docstring block, and phase 1 was only py_compiled. Fixed in cgmToolsPy3 `jburton/Fall26` c703484 (not pushed) with function-local imports (block_utils -> general_utils -> rigShapes_utils/rigFrame_utils would cycle at load). Phase 1 call sites now pass an undefined-name sweep. Reload: core reload (`CGM._reload()`), since block modules import these libs.

#### Follow-up: Name Root row in the block edit section (tested in Maya 2026-12-17, Josh: good)
cgmToolsPy3 `jburton/Fall26` d13e9db (not pushed): the Name frame of a loaded block now has a labelled Name Root row. Row styled like the NameList row (section colors, field stretches, no separator). Visible label is short (`Name Root: set` / `Name Root: inherited` / `Name Root: none`; detail in tooltips so the Builder does not widen). Set here = editable field (Enter commits via `nameRoot_set`) + Inherit / Clear; inherited = read-only resolved value, `(inherited from <block>)`, Override button; none = labelled `(none)` + Set button. Replaces the old editor "Name Root" button (removed, 3c8d647). Redraws after any name root action (row, Names menu, popup) and on block load. Details: [Feature_MRSNameRoot.md](../Features/Feature_MRSNameRoot.md) 3.7. Test: load master (set), a child (inherited, field not editable), an override block; type a new value + Enter on the master; use the menu actions and watch the row follow. Proof line: `[nameRoot row] block: <b> | mode: <set|inherit|none> | value: <v> | source: <src>`. Requires a Builder relaunch (no core reload: no mClass change).
**Scroll list label (tested in Maya 2026-12-17, Josh: good; cgmToolsPy3 ca3c309)**: replaces the master-only label. Set block = `[Paul] ` prefix, inheriting block = `<Paul> ` prefix, none = no prefix. Proof line: `[nameRoot label] rows: N | set: a | inherited: b | none: c`.

**Status**: 🚧 Untested in Maya
### November 11, 2026 - Handle proxyGeo group lock
**What**: Handle `shapers` forms never wired the block `proxy` (off:lock:on) attr to the form `proxyGeo` group. That left the group and added proxy geo always selectable, and Handle had no Toggle Lock menu item like Head/Hand.  
**Files**: 
- EXTENDED: `cgm/core/mrs/lib/block_utils.py` (`proxyGeoGroup_wireLock`)
- EXTENDED: `cgm/core/mrs/blocks/simple/handle.py` (`proxyGeo_lock`, Handle Geo menu → Toggle Lock)
- EXTENDED: `cgm/core/mrs/Builder.py` (Advanced → Utilities → **Proxy Geo Lock | wire**)
- EXTENDED: `Features/Feature_MRSMeshCreation.md` (cgmToolsDev)

**Features**:
- `proxyGeoGroup_wireLock(mBlock)`: retrofit on an existing form, no rebuild. Builds missing `proxyVis`/`proxyLock`, wires the group's `visibility`/`overrideDisplayType` and every shape under the group. Blocks without a `proxyGeoGroup` message are skipped.
- `proxyGeo_lock`: toggles the group's `overrideEnabled` (Head `headGeo_lock` pattern); sets reference display when `overrideDisplayType` is unwired

**Decisions**:
- Retrofit lives in `block_utils` (`atUtils`) so it is safe on mixed Builder context selections
- `form()` itself is unchanged; new `shapers` forms still need the wire call (follow-up: wire in `form()` for all `proxyShape`s)

**Status**: 🔄 Needs Maya verification

### November 12, 2026 - Handle proxyGeo list refresh (nested geo)
**What**: Geo parented under other geo in the Handle `proxyGeo` group wasn't on `proxyMeshGeo`. `proxyGeo_add` appends only the selected top node, and the geoOnly filter only accepted direct children of the group.  
**Files**: 
- EXTENDED: `cgm/core/mrs/blocks/simple/handle.py` (`proxyGeo_refresh`, `proxyGeo_getGroupGeo`, `_proxy_geo_under_group`, `_proxy_geo_duplicate_piece`; Handle Geo menu → Refresh List, later folded into Validate Geo)
- EXTENDED: `Features/Feature_MRSMeshCreation.md` (cgmToolsDev)

**Features**:
- Refresh appends every mesh/nurbsSurface under the group (any depth) missing from the msgList; keeps entries outside the group (shapers loft proxyHelper)
- `create_simpleMesh` / `build_proxyMesh` auto-refresh when the group exists
- Each piece is duplicated without child transforms, so nested geo isn't doubled; the geoOnly/geoAdd filter accepts any depth under the group

**Decisions**:
- Group is the source of truth for user geo; msgList is resynced to it rather than walked at build time
- Head has no equivalent refresh in py3 (`headGeo_*` has add/remove/replace/lock only)

**Status**: ✅ Verified in Maya (user)

### November 12, 2026 - Handle proxy geo: localize referenced materials
**What**: With `proxySetColorAdded` off, Handle proxy geo taken from a referenced asset kept assignments to referenced shadingEngines, so the proxy/puppet mesh lost its shading when the reference went away.  
**Files**: 
- EXTENDED: `cgm/core/rig/shader_utils.py` (`shadingEngines_localize`, `shadingEngine_localize` + private helpers)
- EXTENDED: `cgm/core/mrs/blocks/simple/handle.py` (`proxyGeo_localizeMaterials`; localize in `proxyGeo_add` and `_proxy_geo_duplicate_piece`; `proxyGeo_validate`)

**Menu**: Handle Geo → **Validate Geo** replaces Refresh List + Localize Materials. It refreshes the list, then localizes referenced shading only when `proxySetColorAdded` is off.
- EXTENDED: `Features/Feature_MRSMeshCreation.md` (cgmToolsDev)

**Features**:
- Referenced SG (or SG fed by a referenced shader) → new local renderable SG + `duplicate -upstreamNodes` of each shader input network; members moved with `sets -forceElement` (per-face kept)
- Local SGs tagged `cgmLocalizedFrom` and reused, so rebuilds don't create more copies

**Decisions**:
- Generic shader op lives in `shader_utils`, not `block_utils`; Handle calls it only when `block_proxy_skip_shader_assignment` is true
- Duplicate the material network, not the SG (`duplicate -un` on an SG would pull in member meshes)

**Status**: 🔄 Needs Maya verification (compiles under mayapy 2023)

---

### December 15, 2026 - MRS bezier prerig: joint helpers follow handles when counts match

**What**: With `ikSplineBezierMode=prerig`, joint helpers did not follow their prerig handles when joint count equaled handle count (Segment numJoints, Head neckJoints+1). Root cause: an `and not mBezierPrerig` gate in `create_jointHelpers` (segment.py, head.py) skipped the count-match branch for prerig. Fix: the gate is removed; on a count match each helper pointConstrains to its matching prerig handle, otherwise helpers ride the prerig bezier by arc-length fraction.

**Files**: code = cgmToolsPy3 `b41b01e` on `jburton/Fall26` (`mrs/blocks/organic/segment.py`, `mrs/blocks/organic/head.py` `create_jointHelpers`; `mrs/lib/bezier_ik_block_utils.py` docstring only). New boundary log: `|create_jointHelpers| >> jointHelpers | bezierPrerig: <bool> | joints: N | handles: M | branch: handleMatch|curve`.

**Verify in Maya**: Head and Segment with `ikSplineBezierMode=prerig` and matching counts: joint helpers move with their prerig handles. Mismatched counts: helpers stay on the curve by fraction. Confirm the log line with `branch: handleMatch` appears (stale session if it does not).

**Status**: 🚧 Untested in Maya
### December 1, 2026 - MRS limb bezier segment controls missing mirrorIndex
**What**: Limb `segmentType = bezier` controls (mains and subs) had no mirrorIndex. Cause: the limb's `segmentHandle` link did not list `controlsSegmentBezier`, so the `controls_getDat` rewire in `puppet_utils.mirror_verify` purged those controls from moduleSet before indices were assigned. Fix: limb `d_controlDat_links['segmentHandle']` now lists `handleJoints`, `controlSegMidIK` and `controlsSegmentBezier` (`cgm/core/mrs/blocks/organic/limb.py:11386-11388`). See [Feature_MRSWiring.md](../Features/Feature_MRSWiring.md) (mirror discovery registration).  
**Files**: 
- EXTENDED: `cgm/core/mrs/blocks/organic/limb.py` (cgmToolsPy3, **not yet committed**)
- EXTENDED: `Features/Feature_MRSWiring.md` (cgmToolsDev)

**Features**:
- Mirror verify assigns indices to bezier arm segment controls
- Existing rigs are fixed without a rebuild

**Decisions**:
- Fixed at the block link key: a block key replaces the default, so the limb re-lists `handleJoints` and `controlSegMidIK` alongside the bezier msgList

**Status**: ✅ Verified in Maya (user, 2026-12-01): existing rig, Reload Dependencies + mirror verify, no rebuild. The cgmToolsPy3 code change is not yet committed.
**Status**: 🚧 Untested in Maya

---

### December 4, 2026 - Scene popup crash fix (rebuild inside postMenuCommand)
**What**: Scene right-click popups crashed Maya after long sessions. File-list popups were deleted and recreated inside their `postMenuCommand`, a use-after-free on the open QMenu.  
**Files**: 
- EXTENDED: `cgm/core/mrs/Scene.py` (`_popupPmc_build`, `_popup_pmc_guard`, `UpdateAssetTSLPopup`)
- EXTENDED: `Features/Feature_Scene.md` (cgmToolsDev)
- cgmToolsPy3 commit `2916fa8` on `jburton/Fall26`

**Features**:
- A healthy popup is never rebuilt at post time
- A dead or empty popup is rebuilt deferred via `_defer_ui`
- The implied-row list select is deferred via `_defer_ui`
- Popup builds are wrapped in `_popup_pmc_guard`
- Existence is probed with `len(popup)`, because `mc.popupMenu(exists=True)` false-negatives on these menus

**Status**: ✅ Menus verified in Maya; long-session crash fix still pending verification

**Reference**: [Feature_Scene.md](../Features/Feature_Scene.md)

---

### December 7, 2026 - Scene popup item commands deferred
**What**: Right-click Replace still crashed Maya after the December 4 fix. Popup item commands ran synchronously from the QAction, saving scenes and repopulating the scroll list while the popup was still dispatching.  
**Files**: 
- EXTENDED: `cgm/core/mrs/Scene.py` (`file_replace` -> `_file_replace_run`, Rename, Open/Save Maya here, Open In Maya, Send To Project)
- EXTENDED: `Features/Feature_Scene.md` (cgmToolsDev)
- cgmToolsPy3 commit `f616225` on `jburton/Fall26`

**Features**:
- Replace, Rename, Open/Save Maya here, Open In Maya and Send To Project run via `_defer_ui` after the menu closes
- Click-time state is captured in the lambda before deferring

**Status**: ✅ Verified in Maya

**Reference**: [Feature_Scene.md](../Features/Feature_Scene.md)

---

### December 22, 2026 - MRS limb bezier: ribbon segment mid needs joints (`b00a75a`; build verified in Maya, posing not confirmed)
**What**: Limb bezier rig build failed in `rig_segments` with `segmentMidIKSetup=ribbon` (`ribbonLive` takes the same path).  
**Cause**: `_limb_rig_segments_bezier_section_mid` passed the tangent sub controls (transforms with curve shapes) to `RIGFRAME.limb_segment_mid` as `ml_segHandles`; ribbon modes use these as `IK.ribbon` `jointList` and skin influences, and `jointList` must be joints. The combination dates from `81abeea` (bezier caller), with `limb_segment_mid` from `e0087ca`.  
**Fix**: new `_limb_bezier_section_mid_ribbon_joints` adds a hidden child joint `<sub>_midRibbonDriver` (message `midRibbonDriver` on the sub) under each span driver for `ribbon` / `ribbonLive`; a main fallback is already a joint. Track modes and the squash `scaleConstraint` still use the controls.  
**Files**:
- EXTENDED: `cgm/core/mrs/blocks/organic/limb.py` (cgmToolsPy3 `jburton/Fall26` `b00a75a`)
- EXTENDED: `Features/Feature_MRSWiring.md` (cgmToolsDev)

**Verify in Maya** (2026-12-22: Josh confirmed the ribbon leg build completes; the items below are not confirmed):
- Reload the limb block module (Builder: right-click the block > Reload Module), then rebuild from a clean, unrigged state.
- Sections 0 and 1 each log `section N | ribbon | ribbon joints ..._midRibbonDriver -> ..._midRibbonDriver`.
- Mids sit at rest after the build. The end-main `followRoot` orient constraint (`maintainOffset=False`) is applied after the last section's mid is built, so check that section in particular.
- Posing the tangent subs moves the mid.
- `ribbonLive` is also untested.

**Separate** (`cgm/core/rig/ik_utils.py`, `IKHandle_addSplineIKTwist` `startEnd` mode, used by `bezier_spline`):
- `twistType` log error: fixed in `23bc7f6` on `jburton/Fall26`. `ik_utils.py` `startEnd` branch (line 7723) now sets `p_value = 0` instead of `'linear'`, which matched no enum label. Not verified in Maya. Expected result: the `twistType.set() | Value: linear` error no longer appears in the build log.
- In `startEnd` mode the curve's `twistType` is never connected to `ikHandle.twistType`. **Needs Josh's decision.**

---

### December 22, 2026 - MRS limb: skeleton joint radius measured from the shaped limb

**What**: Limb skeleton joints now get a radius measured from the shaped limb. Josh's decision (Dec 22): joints only. `jointRadius` and the controls that read it (settings, direct, bezier) keep today's values.

**Root cause**:
- `blockShapes_utils.addJointRadiusVisualizer`: a `jointRadius` under .3 becomes `get_shapeOffset` (about 1.0 by default), unrelated to limb thickness.
- `block_utils.jointRadius_guess`: `.1 * average(width, height)` of the define start handle, applied only when larger than the current value. It runs at the start of `limb.form`, so later shaping is never measured.
- `limb.skeleton_build` copies `jointRadius` to every joint (`/ 2` for rolls).

**Measurement**: each form section curve (`loftCurve` of every `formHandles` entry and its `subShapers`): round-equivalent width = arc length / pi. Radius = `.1 * median(widths)`. This keeps the existing .1 ratio, does not depend on block rotation, includes later shaping, and the median limits the effect of one odd section. Pivot/foot curves are not included.
- Minimum: `.0025 *` distance from first to last form handle.
- No measurable section: use `jointRadius`, as today, with a `log.warning`.

**Change** (cgmToolsPy3 `jburton/Fall26` 0c5f9de, not pushed; also adds `import math` to `block_utils.py`):
1. `cgm/core/mrs/lib/block_utils.py`: new module function `jointRadius_fromFormSections(self)`, directly after `jointRadius_guess`. Returns the radius and changes no attr. Limb calls it; segment does too since 9402bdb.
2. `cgm/core/mrs/blocks/organic/limb.py`, `skeleton_build`: replace `_radius = self.jointRadius` with `_radius = self.atUtils('jointRadius_fromFormSections')`, plus a comment that joints intentionally differ from `jointRadius` and its preview because that attr sizes controls. The joint loop and `_radius / 2` for rolls stay.
3. Log line, in the new function: `|jointRadius_fromFormSections| >> sections: N | widths: [...] | length: L | min: M | block jointRadius: J | joint radius: R`

**Before / after** (calculated from profile sizes, elliptical sections, no later shaping; not run in Maya. Squarer sections measure up to about 1.27x wider):

| Limb | Section | Before | After |
|---|---|---|---|
| arm | 14 x 9 | 1.15 | 1.16 |
| leg, plantigrade | 11.6 x 13 | 1.23 | 1.23 |
| leg, digitgrade front | 11.6 x 8 | 1.0 | .99 |
| leg, digitgrade rear | 12 x 20 | 1.6 | 1.63 |
| finger / thumb / toe | 3 x 2.5 | 1.0 | .28 |
| arm at 1/10 scale | 1.4 x .9 | 1.0 | .12 |
| finger at 10x scale | 30 x 25 | 2.75 | 2.76 |
| arm thinned to half after form | 7 x 4.5 | 1.15 | .58 |

Roll count does not change the radius: default arm with 3 rolls per section has about 9.5 between joints, so no spacing cap is planned.

**Hand-set `jointRadius`**: today it reaches the joints on the next skeleton build, unless form runs again and raises it (or define, when under .3). After: it still sizes controls but no longer the joints. The block does not record whether a value was typed or guessed, so it cannot be preserved reliably.

**Later readers of the joints' `.radius`**: searched `mrs`, `rig`, `lib`, `classes`, `tools`, `cgm_Meta.py` for `.radius` / `'radius'` reads. No Limb control or proxy sizing reads it. `jointTools.radius_modify` reads it, as an artist edit. Rig code otherwise sets it to 0 / .00001 or hides it.

**Reuse**: `msgList_get`, `getMessageAsMeta`, `getShapes`, `MATH.median`, `DIST.get_distance_between_points`, `CURVES.get_shapeArcLength` (per shape; world space via `curveInfo`, temp node deleted). Not used: `block_utils.get_loftCurves` (duplicates pivot curves into the scene), `POS.get_bb_size` (world-axis box, changes with rotation), `POS.get_axisBox_size` (duplicates, and resets attrs that may be locked).

**Open questions**: (1) behavior change: a typed `jointRadius` no longer sizes the skeleton joints; is that acceptable, or add an explicit override later? (2) Should `jointRadius_guess` stop overwriting smaller typed values (changes control sizes)? Segment is done (next entry); handle and head need their own measurement.

**Status**: Committed (0c5f9de). Josh confirmed in Maya that the joint sizes look right (Dec 22).
**How to check**: full reload `import cgm.core as CGM; CGM._reload()` or restart Maya, then rebuild the skeleton on an arm and a finger. Look for the log line above. Joints on the finger should be about .28 (rolls half), and settings, direct and bezier control sizes unchanged. Also reshape a form handle, rebuild, and confirm the radius follows.

---

### December 22, 2026 - MRS segment skeleton joint radius from form sections
**What**: Segment skeleton joints now size from the shaped form sections via `jointRadius_fromFormSections`, the same helper Limb uses (helper unchanged). `skeleton_build` in `cgm/core/mrs/blocks/organic/segment.py` (`_radius`, ~line 2079) previously used `self.jointRadius`.  
**Scope**: joints only. The `jointRadius` attr, its preview and the controls are unchanged, so a hand-typed `jointRadius` no longer sizes segment skeleton joints. Rig/segment joints duplicated from the skeleton inherit the new radius (display only).  
**Before/after (calculated, not measured in Maya)**: inputs are illustrative. Before: start 0.1 (`segment.py:825`), swapped to controlOffset 1.0 when below 0.3 (fallback from `get_shapeOffset`, `block_utils.py:9174`), then raised to 0.1 x start-section diameter if larger. After: max(0.1 x median section diameter, 0.0025 x length).

| Case | Length | Before | After |
|---|---|---|---|
| spine | 50 | 3.0 | 2.8 |
| neck | 12 | 1.2 | 1.1 |
| tail | 80 | 1.4 | 0.8 |
| small-scale tail | 4 | 1.0 | 0.04 |
| thin long tail | 100 | 1.0 | 0.25 |

**Not changed**: handle and head.
- Handle's skeleton uses `get_shapeOffset`, and its simple branch has `formHandles = [handle, proxy]`, so it needs its own measure.
- Head's own handle appears to have no loftCurve, so only neck sections would be measured. Needs its own handling.

**Depends on**: the Limb helper `jointRadius_fromFormSections` in `cgm/core/mrs/lib/block_utils.py`. Committed first (0c5f9de).  
**Files**:
- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py` (cgmToolsPy3 `jburton/Fall26`, 9402bdb, not pushed)

**Reload**: `import cgm.core as CGM; CGM._reload()`, then rebuild the segment skeleton.  
**Proof line**: `|jointRadius_fromFormSections| >> sections: ... | joint radius: ...` in the build log.  
**Status**: Committed (9402bdb). Josh confirmed in Maya that the joint sizes look right (Dec 22).

### December 23, 2026 - MRS limb bezier: sub controls mirror like their main
**Cause**: `_limb_rig_controls_bezier_segment` (`limb.py`) registered subs with their own hard-coded `mirrorAxis` (`translateX,translateY,rotateZ`; Centre `translateY,translateZ,rotateY,rotateZ`), dating from `81abeea`. Mains used `translateX,rotateY,rotateZ`, and subs are `doCreateAt` children of the mains (same frame).  
**Fix**: one local `str_mirrorAxis` feeds both registrations, Centre included.  
**Confirmed**: Josh confirmed in Maya on 2026-12-23 that the limb subs mirror correctly (sides tested not stated).  
**Also applied**: four more paths now use the main's `translateX,rotateY,rotateZ` for bezier subs on every side, Centre included. One local `str_mirrorAxis` per site feeds mains and subs; no main values changed.

| Path | Sub values before (Centre / other sides) |
|------|------------------------------------------|
| `segment.py` `rig_controls` (~3387) | `translateY,translateZ,rotateY,rotateZ` / `translateX,translateY,translateZ` |
| `head.py` `rig_controls`, `neckIK=bezier` (~3262) | `translateY,translateZ,rotateY,rotateZ` / `translateX,translateY,translateZ` |
| `bezier_ik_block_utils.py` `rig_controls_bezier_segment_handles` (~2500) | `translateY,translateZ,rotateY,rotateZ` / `translateX,translateY,rotateZ` |
| `bezier_ik_block_utils.py` `rig_controls_bezier_segment_parent_hips_chain` (~2605) | `translateY,translateZ,rotateY,rotateZ` / `translateX,translateY,translateZ` |

**Left unchanged**: the chain start/end main registered with `translateX,translateY,rotateZ` (`segment.py` ~3355) is unreachable by code reading (`bezierIKChain*` is only connected by the hips-chain shapes step, and that case takes the other branch in `rig_controls`).  
**Still open**: MRS-002 (Left segment `ikBase=cube`, flipped base main) is not fixed. The base main and its subs are still flipped; subs now mirror the same as that main.  
**Reload**: `import cgm.core as CGM; CGM._reload()`, then rebuild the rig (existing controls keep the old attr value).  
**Maya check**: asked whether the segment, neck and Centre bezier subs mirror correctly after reload and rebuild, Josh answered "All mirror correctly" (2026-12-23). Which segment configurations (`segmentType=parent` or module-curve, `ikBase=hips`, `segmentType=bezier` handle path) and which sides were tested were not individually stated.

**Status**: Committed (cgmToolsPy3 `jburton/Fall26`, 8948de2, not pushed). Limb confirmed in Maya, then segment, neck and Centre subs (2026-12-23), with the coverage limits above.

### December 29, 2026 - MRS limb root: dyn-parent defaults with scaleSetup
**Cause**: limb `rigRoot` with `scaleSetup` and `root_dynParentScaleMode=space`: `follow` / `orientTo` (or `space`, per `root_dynParentMode`) defaulted to the attachPoint driver point on the parent, and `scaleSpace` was never set, so it stayed at index 0 (`{partName}_rootDriver`).  
**Fix**: with `scaleSetup` on and a non-digit limb, `follow` / `orientTo` (or `space`) default to the limb's own `attachDriver` (`{partName}_rootDriver`). `scaleSpace` (only exists when `root_dynParentScaleMode=space`) defaults to the nearest parent cog, found by node; with no parent cog it is `{partName}_rootDriver`.  
**Files**: 
- EXTENDED: `cgm/core/mrs/lib/builder_utils.py` (`scaleSetup_dynParentDefaultIndex` gains `mTarget` / `attrs` kwargs; `get_dynParentTargetsDat` stores `md_dynTargetsParent['cog']`)
- EXTENDED: `cgm/core/mrs/blocks/organic/limb.py` (`rig_cleanUp`)

**Decisions**:
- Josh decided this (2026-12-29), knowingly replacing the Face26 attachPoint choice for the limb root only ([Branch_Face26.md](Archive/Branch_Face26.md))
- Unchanged: option lists; digits; `scaleSetup` off (`scaleSpace` puppet); segment, head, handle (attachPoint driver, `scaleSpace` puppet)
- Contract: [Feature_MRSWiring.md](../Features/Feature_MRSWiring.md) (Dyn-parent defaults: limb root)

**Proof lines**: `|rig_cleanUp| >> Root default | follow: ...` and `... scaleSpace: ...` in the build log.  
**Reload**: MRS step-build window **Reload** button (covers `limb` and `builder_utils`), or restart Maya. `CGM._reload()` does not list either module. Then rebuild the rig; existing rigs keep the old defaults.  
**Maya check**: Josh reported it passed (2026-12-29); individual cases were not reported.

**Status**: Committed (cgmToolsPy3 `jburton/Fall26`, fd4df54). Confirmed in Maya.

### December 29, 2026 - MRS limb digits: always-true scale mode check on the deform null (investigated, no code change)
**Cause**: `rig_blendFrame` (`limb.py:10074`) tests `self.str_root_dynParentScaleMode != ['space']`. The value is an enum string (`off` / `link` / `space`, set at `limb.py:5611-5613`), so the check is always true. Every digit with IK joints gets its `mDeformNull` parented under its `attachDriver`, `space` mode included, with `scaleSetup` on or off. Digits without IK joints return before this line.  
**Intent**: not recoverable. The block and its toe comment are unchanged since the first commit in the repo (13263a5, 2022-12-19); no commit or doc explains the toe problem.  
**Not edited because**: `unityToon` and `unityToonMobile` set `space` in `shared`, which also applies to finger / thumb / toe / nub, so `!= 'space'` would change standard digit builds. Of the shipped configs, only DeathWolf has digits on `space` (16).

| `root_dynParentScaleMode` | Now | With `!= 'space'` |
|---|---|---|
| `off` | null under `attachDriver`; root gets parent scale by hierarchy only | same |
| `link` | null under `attachDriver`; root also scale constrained to the `space` / `orientTo` target | same |
| `space` | null under `attachDriver`; root also scale constrained to `scaleSpace` (default `attachDriver`) | null stays under the puppet `deformGroup`; same constraint |

- Doubled scale was not found: the root's scaleConstraint should cancel the scale inherited from the null (inferred, not tested). Shear from a non-uniformly scaled hand could still get through.
- Risk of `!= 'space'`: digits on `space` with `root_dynParentMode` `orient` would stop translating with the hand, and with `point` would stop rotating with it. They get that only from the null's parent today.

**Options (Josh to decide)**:
1. Recommended: remove the dead half of the check, keep always parenting digits, and replace the toe comment with the reason. No behaviour change.
2. `!= 'space'`, but keep the parenting for `orient` and `point`. Only worth it if Maya shows shear or doubled scale.

**Status**: No code change. Nothing verified in Maya.

---

### December 29, 2026 - MRS duplicate: limb form handles not restored on a renamed duplicate (fix uncommitted, confirmed in Maya)
**Cause**: `blockDat_load_state` (`block_utils.py:5590`) pairs saved handles with live ones by name, and used index only when *no* name matched. Limb main form handles carry the block's `cgmName`; the end pivot helpers have fixed names (`base`, `heel`, `toe`, `topLoft`...). Duplicating with a new name matched only the pivots, so the main handles and their loft curves were skipped and stayed where `form` built them. The "Couldn't find" warnings were dropped (`if d_warnings:` is False for an empty dict).  
**Regression**: `659df48` (2026-07-22). Before it, equal counts always paired by index. Not `8948de2` or `fd4df54`.  
**Needs all of**: a new name, `ikSetup` not `none`, and `ikEnd` one of `bank` / `foot` / `pad` / `ball` / `wobble`. Same name, or no pivot helper, was fine.  
**Why the rest looked right**: pivots matched; sub shapers are set by index; define matched nothing so fell back to index; limb prerig handles are named from `nameList`, not the block name.  
**Fix**: with equal counts, handles left over after name matching are paired by index, in index order. Different counts behave as before.  
**Also affected (same path)**: Load BlockDat on a block renamed since saving, for blocks mixing block-named and fixed-name handles. Mirror's form/prerig pass uses `controls_mirror`, and `MRSDat.py` file loading pairs by index; neither has this fault.  
**Seen, not fixed**: `nameList` renames appear to be overwritten on load; joint helper offsets skipped from the stored blockDat. See [Plan_BlockDatDesign.md](../Plans/Plan_BlockDatDesign.md).

**Verify in Maya**: reload `block_utils`, duplicate a limb with `ikEnd` `pad` and moved/scaled form handles under a new name. Form handles should land on the source's. Log: `blockDat_load_state >> form handle match | name: N | index: M | total: T`, with M above 0. Same-name duplicate: M is 0.  
**Status**: Josh confirmed in Maya that the duplicated form handles match. Still uncommitted in `cgmToolsPy3` (`jburton/Fall26` at `fd4df54`). Existing bad duplicates are not repaired; duplicate again.

---

## 📦 Deliverables

### [Phase/Feature Name]
- [ ] Task 1
- [ ] Task 2

### Testing
- [ ] Code implementation complete
- [ ] No linter errors
- [ ] Documentation updated
- [ ] Maya testing complete

---

## 🚀 PR Notes

**IMPORTANT**: Use HTML entities for angle brackets in regular text: Func&lt;string&gt; not `Func<string>`. Code blocks are fine.

### [PR Title]

#### Overview
[Brief overview of the PR]

#### Major Features

##### 1. [Feature Name] ✨
[Description]

**Files Modified:**
- `File1.py` - Description

#### Technical Details

##### [Feature Name] Implementation

Use 4-space indented code blocks for code examples (not triple backticks):

    def example(mObj):
        # Key code example
        pass

#### Architecture Decisions

1. **Decision 1**: Rationale

#### Testing

##### [Feature Name]
- ⏳ Verify in Maya

#### Documentation Updated
- ✅ `Branch_Fall26.md` - Created

#### Breaking Changes
None

#### Next Steps
- [TBD]

---

**Ready for Review** - Not yet

---

## 📝 Notes

### Architectural Patterns Established
- [TBD]

### Lessons Learned
- [TBD]

### Future Considerations
- [TBD]

---

*Last Updated: December 7, 2026*  
*Branch Status: Active*

## Handoff 2026-12-15 — Handle block duplicate/mirror carries added proxy geo (uncommitted, verify in Maya)

- **Goal:** duplicating or mirroring a Handle MRS block carries over its added proxy geo (`proxyMeshGeo` under `proxyGeoGroup`).
- **Code** (cgmToolsPy3, uncommitted, not run in Maya):
  - `cgm/core/mrs/lib/block_utils.py`: `duplicate()` (after `blockDat_load`) and `blockMirror_create()` (after `controls_mirror`) call the optional hook `blockDuplicate_post` via `_blockDat_hasBlockModuleFunc` + `atBlockModule`, with log lines saying whether the hook was found.
  - `cgm/core/mrs/blocks/simple/handle.py`: `blockDuplicate_post(self, mSrc, mirror=False)`; self is the new block, copies pieces with nesting kept. New helpers: `_proxy_geo_finish_piece` (now shared with `proxyGeo_add`) and `_proxy_geo_mirror_piece`, which reflects across world x=0. `_proxy_geo_duplicate_piece` uses `doDuplicate(po=False, ic=False, children=False)`.
  - `cgm/core/cgm_Meta.py`: `doDuplicate` gets a `children=True` kw; False deletes the child transforms. Approved by the user; needs core reload (`import cgm.core as CGM; CGM._reload()`).
- **In flight at handoff:** duplicate keeps the block's default proxy geo when the source used **Replace with selected**. A fix is being written that reuses `proxyGeo_replace`'s clear step inside `blockDuplicate_post`. Check `git -C D:\Repos\cgmToolsPy3 diff` to see whether it landed.
- **Open items:**
  - `_proxy_geo_mirror_piece` is a hand-written `mc.*` chain copying the `CORERIG.mirror_controlShape` pattern. Consider a shared helper once it works in Maya.
  - Check whether re-running Build Mirror on an existing mirror copies the geo twice.
  - Mirror Push/Pull doesn't move geo.
  - nurbsSurface normals are not flipped when mirrored.
  - The nested-children quirk in `proxyGeo_add` is unfixed; needs the user's OK.
  - The user still has to verify everything in Maya.
- **Docs, uncommitted in this worktree:** `Features/Feature_MRSMeshCreation.md` and `Features/Feature_CgmMetaAPI.md`.
- **Rules committed on main as `edef3ca`, not pushed:** reuse list, `.mNode` identity, cgm_Meta methods first, Rule 0 review checks.
- **Unrelated:** `cgm/core/mrs/blocks/organic/limb.py` in cgmToolsPy3 has a 3-line change from someone else. Leave it out of commits.

- **Default proxy geo on duplicate/mirror:** `blockDuplicate_post` clears the new block's default proxy geo (when the source has `proxyMeshGeo` pieces) via `proxyGeo_clearPieces` in `handle.py`, shared with `proxyGeo_replace`. Replace keeps the old pieces as `*_REMOVED`; duplicate and mirror pass `delete=True` only when the new block's `proxyShape` is `geoOnly` (also dropped from `formHandles`); other shapes release as Replace does. A copied source default loses its `proxyHelper`/`handle` links (unverified what reads them).

## Coordinator state: handle-dup-geo (2026-12-15)
- Workers: none live (all work done by in-thread subagents). cgmToolsPy3 edit owner: none (free).
- cgmToolsPy3 (uncommitted, verify in Maya): handle.py (blockDuplicate_post w/ mirror, proxyGeo_clearPieces(delete) shared w/ Replace, _proxy_geo_finish_piece shared w/ proxyGeo_add, _proxy_geo_mirror_piece, geoOnly rig step only casts when a cast surface exists else shapeParent_in_place); block_utils.py (duplicate + blockMirror_create hook via atBlockModule w/ log; get_castMesh: prerigLoftMesh -> nurbs proxyMeshGeo -> clear ValueError); cgm_Meta.py (doDuplicate children kw, needs core reload). Unrelated limb.py 3-line edit is not ours.
- Settled: geo copied (not shared) on duplicate+mirror; mirror reflects across world x=0; default proxy geo cleared when source has pieces: geoOnly -> deleted, other shapes -> released *_REMOVED (Replace behaviour); rig build must not depend on unused helper meshes; identity via .mNode; cgm_Meta methods first.
- Finding: geoOnly Handles never get prerigLoftMesh (cube branch), so pre-fix rig build likely crashed on the source too, not just after delete.
- Open: user to verify in Maya; head.py:5715/5883 and segment.py:2862 unguarded getMessage('prerigLoftMesh')[0] — next worker (head; segment scope pending user answer); mirror re-run may double-copy geo; mirror helper is hand-rolled mc.*; proxyGeo_add nested-children quirk unapproved.
- Check-prep: `import cgm.core as CGM; CGM._reload()`, relaunch MRS; delete broken duplicate, re-duplicate geoOnly Handle (Replace geo), rig-build dup + source. Proof logs: "blockDuplicate_post hook found: True", "proxyShape: geoOnly | deleted N default proxy geo piece(s)", "copied N proxy geo piece(s)".
- Checkouts: cgmToolsPy3 jburton/Fall26 @ b41b01e, 2 dirty; cgmToolsDev main @ 7c55084, 0 dirty.
- Rules committed on main edef3ca (unpushed).

## Coordinator state: MRS name modifier (2026-12-16)

- Slice: block name modifier (limb). The name prefix (`cgmPrefix`) slice is handed off to a separate coordinator thread; its design is on main (`71b4ddc`, `Features/Feature_MRSNameRoot.md`).
- Workers (all idle; none owns cgmToolsPy3 edits now):
  - limb-name-modifier `local_3973e311-dad6-4998-ac42-704f49c0b416`, `claude/limb-name-modifier-a1b65e`: phase 1 design (`9cf2571`, `467ab92`), merged to main. Done.
  - limb-namemod-code `local_5e84b8ff-1d62-481a-af0a-64c5dca995d8`, `claude/limb-namemod-code-bcdbf3`: limb code, cgmToolsPy3 `7deb6c4`; docs `5792ce0`, `109b05a` on main and pushed. Done.
  - namemod-menus `local_f901dbed-87fa-4c38-a9fb-24dbcae584d6`, `claude/namemod-menus-a4b8e2`: Builder Remove item + Block > Names items, cgmToolsPy3 `f235689`; docs `1b8d0a5` NOT on main.
  - namemod-skel-bug `local_7c90e40e-c318-4cdb-86b7-c11cfe8b2069`, `claude/namemod-skel-bug-2d5e72`: doubled `test` / roll joints fix, cgmToolsPy3 `f77c637` (`search_utils.get_tagInfo` skips `cgmNameModifier` from rig-block ancestors; roll joints take `cgmName` from their main helper); docs `5e8516f` NOT on main.
  - name-prefix-design `local_e430cd4d-1291-44ac-a08a-2e2f5e8c6d3e`: belongs to the prefix coordinator.
- Josh settled: modifier folded into the name base via `nameBase_fold`; node modifiers keep their own slot; old blockDat breakage accepted (no fallback); `doName` loop left as is; form handles folded; label `"arm" upper`; warn (not refuse) on edit after skeleton; multi-select Names gating left as is (first row only, fix declined); `RigBlocks.py:4941` typo noted, not fixed.
- Open: Josh's Maya test of `f77c637` and `f235689`; roll-helper live `cgmName` connection follow-up?; picker/editor Names menus lack modifier items; `set_nameTag` / nameList edits don't re-apply the modifier to handles; non-limb blocks with `cgmNameModifier` no longer inherit it into joint names (behaviour change from `f77c637`); merge doc branches `1b8d0a5` and `5e8516f` to main; main not pushed since `109b05a`.
- Checkouts: cgmToolsPy3 `jburton/Fall26` at `f77c637`, 0 dirty lines. cgmToolsDev main: this commit, ahead of origin, not pushed.
- Check-prep: Builder Reload Dependencies; if names don't change, run `import cgm.core as CGM; CGM._reload()` (`search_utils` is core). Rebuild the skeleton. Proof: `|nameJoint| >> helper cgmName: ... | block cgmNameModifier: ... | joint cgmNameModifier: ...`, plus `|nameModifier_set|` on set/remove.
- Cleanup: archive limb-name-modifier and limb-namemod-code once Josh is happy.

## Coordinator state: MRS name root (2026-12-16)

- **Workers** (one cgmToolsPy3 writer at a time):
  - `nameroot-nameerror` (local_0a800e30-b2a7-4849-ba18-8456713d1b67, Sonnet, cut from main): **owns cgmToolsPy3 edits now**. Task: fix `NameError: BLOCKUTILS` (import at `rigShapes_utils.py:68` is inside a commented-out `"""` block; phase 1 calls at 290/356/401/420/450/1071), then sweep all phase 1 files for undefined names. Running.
  - `nameroot-edit-field` (local_742b56a3-210c-4b3e-aa7e-3ad5c81872b0, branch `claude/nameroot-edit-field-7b1786`): idle. Builder Name Root row + scroll labels done. Docs `ee7fe47`, `9e3e1cc` **not merged to main yet**.
  - `nameroot-impl` (local_e9990036-742f-4317-af14-36dcb64657ed): phase 1, idle, past budget; don't reuse.
  - `rootname-design` (local_ec2a0770-9fc2-4d05-954a-e89aef59a4cf): design, idle; small doc fixes only.
- **cgmToolsPy3** `jburton/Fall26` at a7bbc38, 0 dirty lines, unpushed. Phase 1 `08aa392..b4ef7f1`; UI `d13e9db` row, `ca3c309` [Paul]/<Paul> labels, `3c8d647` old button removed, `8352fe0` short label + tooltips, `a7bbc38` row colors.
- **cgmToolsDev main checkout**: main at 30a1328, 0 dirty lines. Merged to main: design `6a401d1`/`a95ef1a`, phase 1 docs `270516f`, edit-row docs `30a1328`.
- **Josh decided:** token `cgmNameRoot`; rule B (nearest ancestor, overrides); prefix fixed puppet groups; animClip key = phase 2 after the rest works; scroll label `[X]` set / `<X>` inherited; edit row short label, details in annotations, tool colors; old button removed.
- **Josh tested:** skeleton build OK; row width fixed; colors pending his look at `a7bbc38`. Rig build failed (NameError above). Full core reload had been run.
- **Open:** Builder right column fixed `width=400` (`Builder.py:7876`, since 2022): proportional split vs paneLayout, Josh hasn't picked. Known gaps: `ikEnd_jnt`, face_utils legacy names, `handle.py:1341`, per-character export names. Phase 2 animClip key.
- **Check-prep after the NameError fix:** confirm the sha is in cgmToolsPy3; Reload Dependencies (or core reload if the worker says so); Josh retries the rig build of `DeliveryStation_masterBlock`. Proof logs: `|nameRoot_apply|`, `|doName| ... nameRoot resolved`, `[nameRoot row]`, `[nameRoot label]`.

### MRS name root phase 2: animClip / pose key (2026-12-16, worker nameroot-animclip)
- cgmToolsPy3 `jburton/Fall26` **fc76325** — **untested in Maya, deferred by Josh (2026-12-17)** (on top of 4c67f63, not pushed): name root in the animClip identity key (`lib/animClip_dat.py`), `nameRoot_strip` / `nameRoot_ofNodeStr` moved to `lib/nameTools.py` (block_utils delegates), PoseManager `commonPrefix` match method + shared `poseNodes_fromFile` with a root-stripped step (Animate uses it), 8 `_auto_pair` tests.
- Josh decided: cross-character clip apply is a feature (warning `nameRoot cross: Paul -> Bob`); poses in scope without Red9 edits or a format change.
- No-root scenes: root passes skipped, pairing and summary unchanged. Old clips (no `cgmNameRoot` key) load unchanged.
- Verify in Maya: recipe in `Features/Feature_MRSNameRoot.md` "Phase 2 as built" (full core reload first). Proof lines: `|AnimClip.apply| >> clip nameRoot: ...`, `|_auto_pair| >> pass nameRootStrip: N pairs`, `nameRoot cross:`, `|get_poseNodes| >> exact: ...`.
- Docs on branch `claude/nameroot-animclip-56c581`, not merged to main yet.

### ikOrientToWorld 180 flip: root cause and fix (2026-12-16)
- **Symptom:** segment IK control with ikOrientToWorld: the worldOrient zero group came out rolled 180 deg. Josh saw default orient world Z-.
- **Root cause:** `cgm/core/lib/snap_utils.py` `orient_closest_world`, called by `cgm/core/mrs/lib/builder_utils.py:771` `control_convertToWorldIK`, picked a signed aim axis but never an up axis. For world x/z it called `aim_atPoint(..., mode='world', vectorUp=[0,1,0])`, so `upAxis` fell to the default y+. When the aim axis is y/y- (aim equals up, degenerate twist), or the control's local y points down, the group rolled 180 deg. Not a regression: 4f813fe kept the old z behavior; the pre-4f813fe inline closestUp dots were dead code (computed, never passed), so this is the original intent.
- **Fix:** cgmToolsPy3 `jburton/Fall26` **bd29660**. Up axis = the local axis other than the aim axis closest to scene up (world Z when worldAxis is y), keeping its sign. Unchanged result when local y+ is already the non-aim axis closest to up.
- **Affects** all `control_convertToWorldIK` callers: `segment.py` 5091/5183, `limb.py` 10456/10509, `head.py` 5061/5104/5188/5263, and the snap tool closestWorldOrient (`snap_calls.py:118`).
- **Status: Verified in Maya 2026-12-16 (Josh).** Verify: rebuild a segment with ikOrientToWorld; check the log line `|orient_closest_world| >> <grp> | world z | aim ... | up ... | aimDots ... | upDots ...`; the worldOrient group is no longer rolled. Reload Dependencies (lib edit, no mClass change).
- **Caveat:** rigs built before the fix whose controls hit the flip case get a different worldOrient group on rebuild, so animation keyed on those IK controls would change.

### Mirror fix: mirror_get name root (2026-12-16)
- 2026-12-16 mirror fix (cgmToolsPy3 3511b2e, untested in Maya): mirror_get/siblings_get match on resolved name root via `module_utils.nameRoot_ofModule`; mirror lookup in animate module gather is non-fatal. Fixes IK switch on Bot_L_arm (part context, mirror off) failing with "Shouldn't have found more than one mirror module!" / "No controls in context". Cause pre-existing (659df488 tag list, 2022 eager call), exposed by two characters in one puppet. Reload: mrs lib modules (module_utils, animate_utils) via Reload/relaunch; no mClass change. Existing rigs: re-run puppet mirror verify or rebuild for control mirror pairing.
- Follow-up 0772cf2 (untested in Maya): root check on blockMirror.moduleTarget path in mirror_get. Fresh-build trace: mirror_verify, controller_verify (pickwalk) all route through mirror_get, so 3511b2e + 0772cf2 cover them. Josh had not rebuilt after 3511b2e; rebuild (or Mirror Verify then Controller Verify) to test.
- **Tested in Maya 2026-12-17:** after a full rebuild of the Bot/Catcher DeliveryStation rig, the IK switch with mirror off works and pickwalk left/right stays within each character.

## Handoff 2026-12-29 - blockDat complete design (inventory partial, validation and design not started)

- **Goal:** Josh, verbatim: "I don't want to piece meal the block dat rework, I want a good design. To look at the data that is necessary to rebuild each kind of block and then validate that." Three deliverables: per-block inventory, a round-trip check Josh runs in Maya, one complete design. No redesign code, and no edits to blockDat, duplicate or block build code.
- **Done:** shared core read and written up in [Plan_BlockDatInventory.md](../Plans/Plan_BlockDatInventory.md). Muzzle and brow digs finished.
- **Digs:** per-block files are in the session group's shared notes folder, `side-session-notes/local_d3a7bbd6-ef19-44ec-ad18-de8b079e220a/blockdat_inventory/`, with the brief they followed (`_AGENT_BRIEF.md`). All digs are finished: limb, segment, handle, hand, head, eye, eyeMain, muzzle, brow, and platform (live/legacy blocks, callers, file format, test runner, prompts that block automation, master, doodad, example). They are subagent reports from code reading: check the main claims before building on them. `inventory_limb.md` has 18 test rows and the build crashes to avoid (`ikEnd=wobble`; `addToe` without a foot helper).
- **cgmToolsPy3:** no edits from this session. The uncommitted `block_utils.py` fix is untouched; `git diff` output sha1 is `e1a52c65a433eb9312d51dac6ff35a57c42f803b`, with a copy of the diff and the file in that folder.
- **mayapy:** installed for Maya 2023 and 2026 (`C:/Program Files/Autodesk/Maya20xx/bin/mayapy.exe`). Whether a headless run works is open; the platform dig covers it. There is no plain `python` on this machine, so `py_compile` needs `mayapy -m py_compile` (does not start Maya).
- **Test runner fact:** `cgm/core/tests/cgmTests.py` `main()` runs `mc.file(new=True, f=True)` before every module with no unsaved-changes check, and `cgm.core._reload()` first. `test_MRS/test_RigBlocks.py` is skipped as incomplete.

**Proposed validator (not written):** new `cgm/core/tests/test_MRS/blockDat_roundTrip.py`, not registered in `cgmTests._d_modules`, because that runner wipes the scene unguarded.
- Walk the block's message links breadth-first and use the path as the role (`formHandles.0>loftCurve`). Do not call `controls_get`, so whatever it misses still gets compared. List block descendants with free channels that no link reaches as UNWIRED.
- Record per role: which channels are free, local t/r/s, matrix relative to the block, curve CVs, handle attrs; plus block attrs, datLists and outside links. A difference on a free channel is lost authored data; on a driven channel it is derived drift, reported apart.
- Edit each state's handles before moving to the next state, and keep the pre-edit values so a loss can be labelled "reverted to default".
- Paths: `dupSame` and `dupNew` (real `duplicate`, with `mc.promptDialog` swapped inside `try/finally`), `scene` (save to the block, rebuild from define, load), `file` (`MRSDat.BlockDat` through a temp folder), and `mirror` for roles and counts at least.
- Scene guard: refuse or prompt on unsaved changes; only discard scenes the check itself made. Cancellable progress bar.

**Design direction (to test, not settled):** one block-relative snapshot used by save, load, duplicate and mirror; roles from wiring instead of names; each block module declares its data, since `controls_get` misses block-specific handles; a schema version, with old scene and file data converted on read and never rewritten; rename as its own step on the snapshot; every unmatched item reported. Muzzle's prerig anchors have no unique wiring (dig report), so they need tags added at build, and scenes built earlier need a fallback.

**Next worker:** superseded, see the update at the end of Handoff 2.

### Handoff 2, 2026-12-29 (blockdat-validator worker): validator NOT written

- **State:** every dig is in the notes folder, limb included (`inventory_limb.md`, not read). All others were read. The full per-state tables are **not** merged; [Plan_BlockDatInventory.md](../Plans/Plan_BlockDatInventory.md) has a summary of losses. Ran out of context while reading; no validation code exists.
- **Validator spec:** `_VALIDATOR_SPEC.md` in the notes folder: placement, paths with exact calls, recorder, comparison classes, edits, matrix, safety. Write from it.
- **Claim checks:** two read-only subagents were asked to write `verify_muzzle_brow_eye.md` and `verify_segment_handle_head.md` there. If either is missing, that check is not done. Limb has no check.
- **cgmToolsPy3:** nothing added; the uncommitted fix is unchanged (diff sha1 `e1a52c65a433eb9312d51dac6ff35a57c42f803b`).
- **Design implications:** a role needs more than one link (muzzle rewires `defineHandles`); some handles have no link (brow temple anchor, reported); datLists must be applied before form; rebuild needs the same post step as duplicate; saving to a file moves the live block, so capture should compute block-relative values instead.
- **Update, same day:** the tables are merged and claims checked in [Plan_BlockDatInventory_Types.md](../Plans/Plan_BlockDatInventory_Types.md), and the full design draft is [Plan_BlockDatDesign.md](../Plans/Plan_BlockDatDesign.md). **Next:** a fresh worker reads [Plan_BlockDatValidator_Spec.md](../Plans/Plan_BlockDatValidator_Spec.md) and the types doc only, then writes and compiles the validator, limb first. Josh wants the implementation on its own `cgmToolsPy3` branch, not `jburton/Fall26`.

### Handoff 3, 2026-12-29 (blockdat-roundtrip worker): validator written, not run in Maya

- **File:** `cgmToolsPy3/cgm/core/tests/test_MRS/blockDat_roundTrip.py`, new and uncommitted. It compiles with Maya 2026 `mayapy`. Nothing in it has run in Maya. The other uncommitted change there (`block_utils.py`) is untouched.
- **Run:** `import cgm.core.tests.test_MRS.blockDat_roundTrip as RT`, then `RT.run()` (one limb pad case, four paths) or `RT.run(blockTypes='limb')` (19 cases, six paths) or `RT.run(blockTypes='all')` (68 cases). It refuses to start on unsaved changes unless `discardUnsaved=True`. First printed line: `blockDat_roundTrip v1.0.12292026 | <file path>`.
- **How it matches nodes:** it walks both blocks' message links together from the block, so one lost link does not lose the node. Then a unique `handleTag`, then unwired nodes by parent, type and order.
- **Built to spec, with these choices:** `rebuild` runs only when named in `paths`. Mirror compares positions, counts, links and attrs, not orientation. The lost-by-role table leaves out differences small enough to be loader convergence; the detail file keeps them.
- **Case rows:** limb 19, segment 13, handle 13, head 6, eye 7, eyeMain 1, muzzle 5, brow 2, master 2. Hand has none (define only). Three cases add artist geo at form through the block module's own function: handle, head and muzzle teeth.
- **Review:** an independent subagent read the first version against the spec. Its findings are fixed: CV index past the end on closed curves, hidden build nodes edited, `shaperHandles` matched too early, CV steps and sizes ignoring handle scale, and five smaller ones. The fixes and the non-limb rows were not reviewed again. The compare and report code was run outside Maya on made-up data and gave the expected rows.
- **Known limits:** Esc is only checked between steps. Mirror does not judge rotate, scale or CVs. A handle that is template display or hidden for good when first built is never edited and its differences count as drift. The list of build-owned nodes for types other than limb comes from code reading, so a first run may show a few that need adding to `derived` in `_d_types`.
- **Reuse:** `cgmMeta.createMetaNode`, `asMeta`, `msgList_get`, `p_parent`, `changeState`, `saveBlockDat`, `loadBlockDat`; `block_utils` `duplicate`, `blockMirror_create`, `rebuild`, `controls_get`; `MRSDat.BlockDat`; `ATTR.set`, `ATTR.datList_connect`; `shared_dat._d_attrsTo_make`; `GuiFactory` progress bar; `proxyGeo_add`, `headGeo_add`, `teethProxyGeo_add`. Searched with no fit: relative matrix getter, CV getter that returns object space, silent unsaved-scene check (`fileDirtyCheck` prompts), temp folder helper, message-link walker.
- **Read results in this order:** `reopen` must show no differences, or the other paths carry that noise.
