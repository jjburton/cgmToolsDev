# Branch: Bezier IK (MRS)

## Quick Info

**Status**: Active  
**Created**: October 12, 2026  
**Last Updated**: November 5, 2026 — ShotList tool UI overhaul (unrelated incidental work — see Timeline); Nov 2 Fix: FK/IK scale blend read `*_ikOrientFrame`'s undriven scale at hips-base / **`buildEnd=dag`** end indices; added parallel **`ml_ikScaleUse`** chain (see [`Feature_BezierIK.md`](../../Features/Feature_BezierIK.md) revision history); Oct 30 Limb bezier wrist shape **`IndexError`** fix (**`fkAttachJoints`** vs **`ml_fkShapes`** length mismatch); Oct 29 Segment **`buildEnd`** (dag/joint skin tip); module IK stretch profile (**translate** on **`ikJoints`** when **`segmentType` ≠ parent**); Head **`neckIK=bezier`** parity; Oct 28 **`ikEndFrameHandle`** / **`inflateScale`**  
**Last Updated**: November 5, 2026 — ShotList tool UI overhaul (unrelated incidental work — see Timeline); Nov 2 Fix: FK/IK scale blend read `*_ikOrientFrame`'s undriven scale at hips-base / **`buildEnd=dag`** end indices; added parallel **`ml_ikScaleUse`** chain (see [`Feature_BezierIK.md`](../Features/Feature_BezierIK.md) revision history); Oct 30 Limb bezier wrist shape **`IndexError`** fix (**`fkAttachJoints`** vs **`ml_fkShapes`** length mismatch); Oct 29 Segment **`buildEnd`** (dag/joint skin tip); module IK stretch profile (**translate** on **`ikJoints`** when **`segmentType` ≠ parent**); Head **`neckIK=bezier`** parity; Oct 28 **`ikEndFrameHandle`** / **`inflateScale`**  
**PR**: Pending — see [fix list](#before-merge--pr-fix-list) (cleanup only)

## Before merge / PR (fix list)

**Source:** Code review during hips **`followIK`** / **`*_ikOrientFrame`** / **`ml_ikBlendUse`** work (Oct 23, 2026). Chat: [Hips followIK orient frame](4c850023-6bda-4061-bc6a-28754cf9a842). Resolve before opening or merging the PR.

**Rules touched:** `.claude/rules/reuse-and-placement.md` (search-first, MRS **`self`** + **`self.ml_*`**), clear explicit wiring (no opaque return-dict assignment at call sites).

### Code — follow IK and FK/IK blend

- [ ] **Commit py3 follow/FK–IK changes** — `ml_ikBlendUse` in **`rig_dataBuffer`**, copy in **`rig_frame`**, **`segment_ik_base_orient_follow_setup(self, …)`** sets **`ml_ikBlendUse[0]`** to **`*_ikOrientFrame`**, FK/IK **`blendChainsBy`** uses **`self.ml_ikBlendUse`** (may be local-only until committed).
- [ ] **`head.py` (legacy neck path)** — Replace inline **`pointConstraint` + `followIK` + `blendChainsBy`** with **`segment_ik_module_follow_end_control`** + **`segment_ik_spline_orient_follow_setup`**; verify **`blendChainsBy`** chain order matches Segment **`rig_frame`** (head currently passes **`mIKSplineEnd`** as chain1 — opposite of helper).
- [ ] **`segment.py` `rig_frame`** — Deduplicate bezier vs spline follow blocks (end + hips base) so defaults and wiring cannot drift.
- [ ] **`followIK` defaults** — Bezier end uses **`f_default=1.0`**, spline end **`0.0`**; confirm intentional or align both paths + attrs.
- [ ] **`rig_segments` ribbon follow** — Document or align **`followEnd`** influence (**`ml_handleJoints[-1]`** vs module **`controlIK`**) with **`rig_frame`** contract.
- [ ] **Remove debug** — **`pprint.pprint(ml_segJoints)`** in **`segment.py` `rig_segments`** (bezier/spline segment path).

### Pickwalk (MRS controller lanes)

- [x] **Limb FK** — **`fkJoints`** in **`d_controlDat_links['fk']`** (limb does not use **`controlsFK`**).
- [x] **Read-only `controller_getDat`** — no **`_limb_bezier_ensure_*`** / **`bezier_ik_ensure_aggregate_ik_msglist`** in verify path; bezier msgLists from **`rig_controls`**; merge via **`bezier_ik_block_utils.controller_getDat_*`** helpers.
- [x] **Subs / shared joints** — slot-first pickwalk; merge **`bezierIKSubs`** on connect (mid = back → main → forward). Contract: [`Feature_MRSWiring.md`](../../Features/Feature_MRSWiring.md) § Bezier pickwalk guard rails.

### Docs / contracts

- [x] **`Feature_BezierIK.md`** — hips **`ikOrientFrame`**, **`ml_ikBlendUse`**, end/base **`followIK`** drivers and defaults (Oct 23).
- [x] **`Feature_MRSWiring.md`** — **`ml_ikBlendUse`** build buffer paragraph.
- [x] **`Branch_BezierIK.md` timeline** — Oct 23 orient-follow entry (below).

### Verified behavior (Oct 23 — keep when refactoring)

- Hips **`ikBase`**: orient **`followIK`** on **`*_ikOrientFrame`**; FK/IK index **0** = orient frame via **`ml_ikBlendUse`**; **`ml_ikUse[0]`** pelvis unchanged for solve.
- End **`followIK`** on **`controlIK`** via **`segment_ik_spline_orient_follow_setup`**; bezier default **1.0**, spline **0.0** at tip; hips base defaults match per **`ikSetup`** branch.

### Already rejected — do not reintroduce

- Orient **`blendChainsBy`** on **`ml_ikUse[0]`** pelvis (IK handle conflict).
- **`ikSplineRoot`** / reparent **`ml_ikUse[0]`** for hips base follow (**`segment_ik_hips_base_spline_chain_split`** — removed).
- Extra pelvis sibling **`*_ikOrientBlend`** for Maya three-node blend (use **`ml_ikBlendUse`** + **`*_ikOrientFrame`** instead).

## Goals

MRS **IK-only** work: Bezier driver curves plus joint-chain solve on Segment (and later other blocks). Lib prototypes in [`ik_utils.py`](../../../cgmToolsPy3/cgm/core/rig/ik_utils.py); **Segment `ikSetup=bezier`** wired via [`rigFrame_utils.bezier`](../../../cgmToolsPy3/cgm/core/mrs/lib/rigFrame_utils.py).

**Out of scope for this branch**: prerig mesh, proxy loft, `block_utils` `polyType`, puppet mesh — unless IK work later requires a render mesh (not planned now).

### Segment `buildEnd` (skin tip joint — Oct 29)

Block enum on **Segment** (and **Limb**): **`buildEnd`** = **`dag`** \| **`joint`** (prerig UI). Controls whether the **last skin / `moduleJoint`** exists at the form tip — not Bezier-only; applies to ribbon / spline / bezier builds alike.

| Value | Behavior |
|-------|----------|
| **`joint`** (Segment default) | Full chain: one **`moduleJoint`** per **`jointHelper`**, including tip. |
| **`dag`** | **`skeleton_build`** deletes the last **`moduleJoint`**; tip **`jointHelper`** remains for prerig / **`ikEndHandle`**. **`numJoints`** still drives helper count → effective skin count ≈ **`numJoints − 1`**. Rebuild **skeleton** after toggling. |

**Rig buffer (limb parity):** **`tipEnd` + dag → `b_ikNeedEnd`**; **`tipBase` + joint → `int_handleEndIdx`** — interacts with **`ikEnd` / `ikEndShape=cast`** (**`ikEndFrameHandle`**, Oct 28). **`followParentBank`** mid joint: **`jointHelpers[-1]`** vs **`[-2]`**. **`buildEnd` joint**: last FK cast target culled for **`shapes_fromCast`** (limb-style).

Legacy bool **`hasEndJoint`** on old nodes is **ignored**; use **`buildEnd`**. **`ribbonAttachEndsToInfluence`** is unchanged (separate end-attach knob).

**Files:** [`segment.py`](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/segment.py); reference [`limb.py`](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/limb.py).

**Scale fix (Nov 2):** With `ikSetup=bezier`, `segmentType=parent`, `buildEnd=dag`, `scaleSetup` on — the module-end `*_ikOrientFrame` built for `followIK` (point + orient only, no driven `.scale`) was also being read as the FK/IK scale-blend source (`ml_ikBlendUse` fed both `blendChainsBy` and `blendChainsScaleByAttr`). Fixed via parallel `ml_ikScaleUse` chain — see [`Feature_BezierIK.md`](../../Features/Feature_BezierIK.md) § Segment IK orient follow and revision history. Same fix applied to the hips-base `*_ikOrientFrame` substitution (symmetrical bug, not yet hit in practice).

## Tabled — come back later

**Sine on driver** (`spline_ik_curve_add_sine`, `spline_ik_sine_handle_fit_to_curve`, `waveAmplitude` / `waveLength` / `waveOffset` on sine output). Prototype in `ik_utils.py`; not the active artist path.

**Wave / blendShape stack** (`spline_ik_curve_add_wave_blend`, three-curve layout, `waveAmount`, root CV fade). Depends on sine; also tabled.

**Open when resuming sine / wave:**

- Sine handle fit in curve object space vs curve drifting off joints
- Spatial alignment for local blendShape (driver / sine target / wave output)
- Whether IK + exact stretch should use `ikDriver`, sine output, or `waveOutput`
- Animator attrs: `wave` on Bezier vs `waveAmount` vs sine amps only

**Active path for now:** `bezier_spline` → `bezier_controls_add` → optional `bezier_spline_stretch` with `driver_curve=_res['mDriverCurve']` (hidden POCI driver; IK stays on driver until sine stack returns).

**MRS phase (current):** Segment / **Head** / **Limb** bezier inflate in FK via **`inflateDriveDirectParents`** + **`{rigJoint}_inflateScale`** **inserted** above **`masterGroup`**. **Segment + Head:** **`rig_inflate`** after **`rig_segments`**. **Module bezier IK stretch:** **`segment_bezier_module_ik_spline_stretch_profile`** — **`segmentType=parent`** full stretch + volume on **`ikJoints`**; **non-parent** **translate** arc-length on **`ikJoints`**, block **`segmentStretchBy`** / volume / **`pointDist`** on **`segmentJoints`** in **`rig_segments`**. **Limb bezier:** per-section stretch at **`rig_segments`**; **`skipTipInflate`** on last roll section. **Ribbon / ribbonLive:** **`IK.ribbon`** in **`rig_segments`** only; inflate overlay in **`rig_inflate`** with **`leave_joint_volume_wiring=True`**. **Next:** puppet/mirror QC; sine/wave (tabled).

## Related Documentation

- **[Feature_BezierIK.md](../../Features/Feature_BezierIK.md)** — design contract (toggles, build flow, rigNull messages)
- **[Feature_MRSWiring.md](../../Features/Feature_MRSWiring.md)** — module/rigNull messages, `ribbonIKDrivers`, control caches when new IK drivers appear
- **[ik_utils.py](../../../cgmToolsPy3/cgm/core/rig/ik_utils.py)** — canonical `spline`, `curve`, `bezier_spline`
- **[bezier_utils.py](../../../cgmToolsPy3/cgm/core/rig/bezier_utils.py)** — Bezier CV control rigs (`bezier_controls_add`)
- **[rigFrame_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/rigFrame_utils.py)** — MRS orchestration (`RIGFRAME.spline`, segment mid IK, etc.)
- **[bezier_ik_block_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/bezier_ik_block_utils.py)** — **`segment_bezier_ik_uses_hips_chain_mains`**, **`segment_bezier_module_ik_spline_stretch_profile`**, **`block_uses_bezier_module_ik`**, **`segment_bezier_ik_module_chain_volume_squash`**, **`bezier_ik_resolve_main_ik_list`**, hips chain **`rig_shapes`** / **`rig_controls`** / **`rig_frame`** helpers; **`block_bezier_anchor_mode`**, inflate parent wire, bezier segment shapes
- **[rigShapes_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/rigShapes_utils.py)** — **`ik_end`**, **`_ik_end_cast_source_dag`**, Segment **`ikEndShape=cast`**
- **[builder_utils.py](../../../cgmToolsPy3/cgm/core/mrs/lib/builder_utils.py)** — **`shapes_fromCast`** **`mode='ikEndFrameHandle'`** (FK last **`frameHandle`** span from cast **U** to loft max **U**)
- **[segment.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/segment.py)** — **`rig_inflate`**; `rig_frame` / `rig_segments` / `rig_controls` / **`rig_shapes`**; `rig_prechecks`; **`d_stretchInflateRes`**, **`d_segmentBezierStretch`**; prerig **`buildEnd`** (`dag` \| `joint`) — skin tip joint (see note below)
- **[head.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/head.py)** — neck **`neckIK=bezier`** (any **`segmentType`** with deform in **`rig_segments`**); **`rig_inflate`** build step; mirrors Segment bezier **`rig_shapes`** / **`rig_frame`** / stretch profile
- **[limb.py](../../../cgmToolsPy3/cgm/core/mrs/blocks/organic/limb.py)** — same **`buildEnd`** enum; `segmentType=bezier` roll sections, `_limb_bezier_inflate_slide_global_spec`, `bezier_spline_stretch` per section
- **[Builder.py](../../../cgmToolsPy3/cgm/core/mrs/Builder.py)** — `ui_stepBuild` runs `asRigFactory(mode='prechecks')` before stepped rig layout
- **[shared_dat.py](../../../cgmToolsPy3/cgm/core/mrs/lib/shared_dat.py)** — `ikSetup` enum vocabulary; **`ikSplineBezierMode`** (`uniform:bend`); **`squashInflateControl`**; **`squashInflateFactorMin/Max/Mode`** in **`d_uiAttrDict['squashStretch']`**; **`squash_stretch_ik_share_kwargs`** (strips bezier-only inflate keys from ribbon/curve share)
- **[NewBranch_Guide.md](../../Guides/NewBranch_Guide.md)** — timeline and PR maintenance
- **[NewFeature_Guide.md](../../Guides/NewFeature_Guide.md)** — feature contract in **`Feature_BezierIK.md`**

## Integration decision

| Choice | Status |
|--------|--------|
| **`ik_utils` first** (`bezier_spline`, `bezier_spline_stretch`) | Done |
| **New `ikSetup` value `bezier`** on Segment | Done (**parent** path Maya-verified; other **`segmentType`** combos allowed — experimental) |
| **`rigFrame_utils.bezier`** orchestration | Done |
| **Extend `spline` path** instead of separate enum | Rejected for CV Bezier rig clarity |

**Not yet**: limb bezier **full** build sign-off (shapes/controls); Head neck bezier **puppet / mirror** regression; Segment `segmentType=bezier` **Maya sign-off**; sine/wave on driver.

### MRS build matrix (target vs status)

| `ikSetup` | `segmentType` | `scaleSetup` + squash **simple** | Status |
|-----------|---------------|----------------------------------|--------|
| **bezier** | **parent** | off | **Shipped** — IK, CV main/sub, end follow, twist |
| **bezier** + **`ikBase=hips`** | any **`segmentType`** | off | **Maya-verified** (parent spine) — hip/chest **`controlIK*`** + chain CVs; visSub; **`rig_frame`** masterGroups |
| **bezier** + **`ikBase=hips`** | **ribbon** / **bezier** (non-parent seg) | on + squash **simple** | **In py3** — IK **`stretchBy=translate`** + arcLength in **`rig_frame`**; block **`segmentStretchBy`** / volume / **`pointDist`** on **`segmentJoints`** in **`rig_segments`** |
| **bezier** | **parent** | on (`segmentStretchBy` translate / scale) | **Maya-verified** — full **`bezier_spline_stretch`** on **`ikJoints`**, FKIK scale blend |
| **bezier** | **bezier** | any | **Blocked** — precheck; use **bezier/parent** or **bezier/ribbon** |
| **bezier** | **bezier** (seg only, other `ikSetup`) | off | **In py3** — seg-joint bezier, handle CVs, `controlsSegmentBezier` |

Native Maya (no MRS): [`Feature_BezierIK.md`](../../Features/Feature_BezierIK.md) § Lib API — `bezier_spline` + optional `bezier_spline_stretch` on hidden driver; sine/wave **tabled**.

## Current MRS IK Map

Reference for prototype alignment (segment module; other blocks may call `IK.*` directly).

```mermaid
flowchart TD
  segmentRig[segment.rig_frame ikSetup branch]
  segmentRig -->|ikSetup bezier| rigFrameBezier[RIGFRAME.bezier]
  rigFrameBezier --> bezierSpline[IK.bezier_spline]
  rigFrameBezier --> wireCV[bezier_controls_wire_from_handles]
  segmentRig -->|stretch gate| stretch[IK.bezier_spline_stretch via module IK profile]
  segmentRig -->|scaleSetup| scaleBlend[blendChainsScaleByAttr FK/IK to blend]
  rigSegments[segment.rig_segments IK.ribbon / bezier seg stretch]
  rigInflate[segment.rig_inflate overlay + parent wire]
  rigSegments --> rigInflate
  rigInflate --> rigDirect["inflateScale inserted: existingParent -> inflate -> masterGroup"]
  segmentRig -->|ikSetup spline| rigFrameSpline[RIGFRAME.spline]
  segmentRig -->|ikSetup curve| ikCurve[IK.curve]
  segmentRig --> endDup[splineEnd duplicate + blendChainsBy follow]
```

### Primary call sites

- **`rigFrame_utils.bezier`**: `IK.bezier_spline` on `ml_ikUse`, `masterScale` on driver, twist to controls/settings; links **`bezierIKDriverCurve`** on rigNull.
- **`segment.py` `rig_frame` (`ikSetup == 'bezier'`)**: Hips chain: **`rig_frame_bezier_segment_hips_chain_master_groups`** before ribbon/bezier wire. `RIGFRAME.bezier` → **`segment_ik_*_orient_follow_setup`** (end + hips base; **`ml_ikBlendUse`**) → **`bezier_spline_stretch`** when **`_segment_bezier_should_run_spline_stretch`** — kwargs from **`segment_bezier_module_ik_spline_stretch_profile`** (**parent** full volume / **non-parent** translate-only); **`self.d_stretchInflateRes`** only when profile **`ikVolumeSquash`**. FKIK **`blendChainsBy` / `blendChainsScaleByAttr`** on **`self.ml_ikBlendUse`** when `scaleSetup`. **Inflate parent wire → `rig_inflate`** (not here).
- **`head.py` `rig_frame` (`neckIK == 'bezier'`)**: Same stretch profile + gate as Segment; **`block_uses_bezier_module_ik`** for parent-path inflate eligibility.
- **`segment.py` `rig_inflate`**: After **`rig_segments`**. Ribbon/ribbonLive **`segmentType`**: **`segment_inflate_stretch_result_from_volume_joints`** on **`segmentJoints`** (**`leave_joint_volume_wiring=True`**). Parent bezier inflate from **`ikJoints`** only when **`segmentType=parent`**. Seg bezier / spline-curve paths: stored stretch dict or volume overlay, then **`segment_inflate_parent_rig_direct_controls`**.
- **`segment.py` `rig_skeleton`**: `_squash_ik_fk_blend_segment_scale_compensate` when squash + IK.
- **`rigFrame_utils.spline`** / **`IK.curve`**: unchanged legacy paths (see prior branch entries).

## Prototype → Production Alignment Checklist

Use when reviewing pasted prototype chunks (timeline entries below). Target production home: **`cgm/core/rig/ik_utils.py`** or thin **`rigFrame_utils`** orchestrator — not large new logic in block bodies.

| Pattern | Canonical location | Prototypes should match |
|---------|-------------------|-------------------------|
| Joint list boundary | `cgmMeta.validateObjListArg(..., mayaType=['joint'])` in `spline` / `curve` | `ml_*` meta in rig logic; `.mNode` only at `mc.*` |
| Return shape | `IK.spline` → **dict**: `mIKHandle`, `mIKEffector`, `mIKSolver`, `mSplineCurve`, twist plugs | Prefer dict returns for new helpers |
| Driver curve tagging | `cgmType='splineIKCurve'`, `doName()`, segment group / owner links | Same vocabulary if reusing spline twist/stretch |
| IK handle messaging | `mSegmentCurve.msgList_append('ikHandles', …)`; `mIKHandle.msgList_connect('drivenJoints', …)` | No parallel string registries |
| Module hook | `moduleInstance` → rigNull parent, guts vis/lock | Pass `mModule` when building inside MRS |
| Stretch | `spline`: POCI + stretch on curve; `curve`: squash/stretch surface | Document which model Bezier IK uses |
| Twist | `IKHandle_addSplineIKTwist` + MRS control wiring | If not `ikSplineSolver`, document alternate twist |
| MRS drivers | `mRigNull.msgList_get('ribbonIKDrivers')` as skin influences | Bezier CV controls → here or new msgList (grep before inventing) |
| End behavior | spline end duplicate + `RIGCONSTRAINT.blendChainsBy` | Decide reuse vs simplify for Bezier |
| Placement | `ik_utils` / `rigFrame_utils` | See `.claude/rules/reuse-and-placement.md` |

### Code review workflow

For each prototype batch (chat or file path):

1. **What** — behavior summary in Maya.
2. **Alignment notes** — bullets mapped to checklist above (improvements; no py3 merge unless requested).
3. **Decisions** — solver, curve type (Bezier NURBS vs CV rig), stretch/twist ownership.
4. **Files** — NEW/EXTENDED once code lands in py3.

---

## Timeline

### November 13, 2026 - Head skip tip inflate; arcLength bind rest from curve

**What**:

- **Problem:** Limb under a head with a long bezier neck + **`root_dynParentScaleMode`** link/space → limb root **`dynParentGroup`** built non-uniform scale (~0.92 / 1.0 / 1.09). Oct 19 build was clean. Cause: **`neck_0_direct`** and **`head_direct_anim`** at **1.0441** on secondary axes at rest; skew under the head reached the limb **`attachDriver`** and its scale constraint.
- **Fix 1 (head):** The Oct 21 tip inflate pass also hit the **head** direct (the last neck rig joint), driven by the previous neck joint's volume. The limb got **`skipTipInflate`** on Oct 27; the head never did. **`segment_inflate_stretch_result_from_volume_joints`** / **`segment_inflate_result_from_module_volume`** gain **`skip_tip_inflate`**; Head **`rig_inflate`** passes it on all paths (ribbon overlay, seg bezier, neck bezier, spline **`skipTipInflate`**, curve). Head control gets no neck volume.
- **Fix 2 (`bezier_spline_stretch` arcLength):** bind rest = the measured curve length at build (÷ **`globalScalePlug`**), not the joint chord sum → **`r == 1`** at bind. Open: the neck bezier still **doesn't fit the base chain well** (arc vs chord gap); fit not yet addressed.

**Files**: `cgm/core/rig/ik_utils.py`, `cgm/core/mrs/lib/bezier_ik_block_utils.py`, `cgm/core/mrs/blocks/organic/head.py`; `Features/Feature_BezierIK.md`, `Branches/Branch_BezierIK.md`.

**Maya verify**: rebuild head + arm; **`head_direct_anim`** has **no** **`inflateScale`** parent and world scale 1; arm root group 1.0; neck directs still inflate.

---

### November 5, 2026 - ShotList (Sub Animation List) tool UI overhaul

**Not Bezier IK work** — incidental tool UI session that happened to land on this branch/checkout. Scope is `cgm/core/mrs/Shots.py` only; no Bezier IK logic touched.

**What**:

- **Resizable layout:** window now **`sizeable=True`** with an adjustable outer `columnLayout`; each shot row rebuilt on **`mUI.MelHSingleStretchLayout`** with the name **`textField`** as the single stretch widget and every other control (start/end int fields, length, Frame button, Remove icon, spacers) pinned to fixed widths off one shared **`self._colWidths`** list (**`self.width = sum(...)`** single source of truth). Header row mirrors the same stretch structure, including matching trailing placeholder spacers, so header and body columns stay aligned.
- **Styling pass:** all buttons converted from raw **`mc.button`** to **`mUI.MelButton`** / **`mUI.MelIconButton`** with **`ut='cgmUITemplate'`**; header restyled with **`ut='cgmUIHeaderTemplate'`** + explicit **`bgc=cgmUI.guiHeaderColor`** (template alone doesn't cover **`mc.button`**). Remove control switched to a **`MelIconButton`** (**`clear.png`**) with explicit **`bgc`** + **`style='iconOnly'`**, plus a **`mc.confirmDialog`** guard before removing a shot. Bottom Add/Refresh row rebuilt as an evenly-split **`mUI.MelHLayout`** (matches `toolbox.py`'s Snap section pattern) instead of two stacked fixed-width buttons.
- **Field wrappers + highlighting:** Name/Start/End/Frames fields switched to white backgrounds and to **`mUI.MelTextField`** / **`mUI.MelIntField`** wrappers instead of raw **`mc.textField`** / **`mc.intField`** — raw controls return a long UI path that broke **`MelHSingleStretchLayout.setStretchWidget()`**'s identity lookup. Row in-range highlighting unified so every control in a row (name, `<`/`>`, start/end/length, Frame, spacers — spacers switched from **`MelSpacer`** to **`MelLabel`** since **`MelSpacer`** takes no background color) toggles together, replacing the old partial-field highlight.
- **Keyboard focus fix (unconfirmed):** Frame/`<`/`>` now release focus via a deferred **`mc.evalDeferred`** onto a dedicated 1x1 inert "focus trap" **`MelTextField`** in the same top-level window, so typing doesn't land back in the shot name field — needed because the tool is a separate floating window from Maya's main window, and targeting a modelPanel via **`mc.setFocus`** didn't reliably steal Qt focus across windows. No existing codebase precedent for this pattern; reasoned fix only.
- **Investigated, not implemented:** centering numbers in the int fields — Maya's **`intField`** command has no alignment flag (confirmed via `baseMelUI.py` and a full grep of `intField` usage in `cgm/core/`), so left as-is rather than silently no-op; name field stays left-justified.
- Companion doc **[`Feature_CgmToolUI.md`](../../Features/Feature_CgmToolUI.md)** updated multiple times in the same session with the underlying pitfalls (template-per-widget-type coverage, float `w=`/`h=` silently dropped by `mUI.Mel*`, raw `mc.*` vs `mUI.Mel*` long-path mismatch in stretch layouts, header/body stretch-width total matching) — reference that for similar issues in other tools.
- Companion doc **[`Feature_CgmToolUI.md`](../Features/Feature_CgmToolUI.md)** updated multiple times in the same session with the underlying pitfalls (template-per-widget-type coverage, float `w=`/`h=` silently dropped by `mUI.Mel*`, raw `mc.*` vs `mUI.Mel*` long-path mismatch in stretch layouts, header/body stretch-width total matching) — reference that for similar issues in other tools.

**Files**: `cgm/core/mrs/Shots.py`; `Features/Feature_CgmToolUI.md` (pitfalls only, updated during this session).

**Status**: Code in tree — Maya verify (window resize/stretch behavior, row highlighting, remove confirm dialog, and especially the keyboard-focus-release fix, which is unconfirmed).

---

### October 30, 2026 - Limb bezier wrist shape `IndexError` (`fkAttachJoints` length mismatch)

**What**:

- **Problem:** Step-built **`segmentType=bezier`** limb with a parent **attach** joint wired (e.g. clavicle) raised `IndexError: list index out of range` on **`ml_fkShapes[fk_idx]`** in **`_limb_rig_shapes_bezier_main_segment_handle`** during **`rig_shapes`** — wrist bezier segment handle (and any mains after it) never built. Right arm (no clav attach) built fine; left arm (clav attach present) failed — not a mirrored-geometry issue, a list-length mismatch.
- **Cause:** **`rig_shapes_closest_fk_shape_idx`** returns the nearest-position index into **`ml_fkCastTargets`** (**`mRigNull.fkAttachJoints`**, else **`fkJoints`**); that index was then used to subscript **`ml_fkShapes`** — a different list, cast 1:1 from **`self.ml_fkShapeTargetDags`**. **`fkAttachJoints`** carries one extra leading entry (the parent attach frame, e.g. **`L_clav_fkAttach_frame`**) that **`ml_fkShapes`** doesn't have, so for the wrist main (last in the chain) the nearest match resolved one index past the end of **`ml_fkShapes`**.
- **Fix:** **`rig_shapes`** now passes **`self.ml_fkShapeTargetDags`** (not **`ml_fkCastTargets`**) into **`_limb_rig_shapes_bezier_segments`**, keeping the nearest-shape lookup index-aligned with **`ml_fkShapes`**. **`ml_fkCastTargets`** usage elsewhere in **`rig_shapes`** (settings-control placement fallback) is unchanged.

**Files**: `cgm/core/mrs/blocks/organic/limb.py` — `rig_shapes` call site into `_limb_rig_shapes_bezier_segments`.

**Maya verify**: Step build `L_arm_limbBlock` (bezier, clavicle attach present) through `rig_shapes` — no `IndexError`; wrist bezier main + sub segment handles build correctly. User-confirmed fix.

**Status**: Maya-verified.

---

### October 29, 2026 - Module IK stretch profile (`segmentType` parent vs other)

**What**:

- **Artist intent:** Bezier module **`ikJoints`** must still **stretch** when a separate segment deform exists (**ribbon**, seg **bezier**, …), but only **translate** arc-length follow — not block **`segmentStretchBy=scale`** or volume squash on IK. Full squash/stretch options stay on **`segmentJoints`** in **`rig_segments`**.
- **`segment_bezier_module_ik_spline_stretch_profile`**: **`segmentType=parent`** → block **`segmentStretchBy`**, measure, volume, **`d_stretchInflateRes`**. **Else** → **`stretchBy='translate'`**, **`arcLength`**, **`applyVolumeSquash=False`**, settings **`squash`** **0** on IK path.
- **`block_uses_bezier_module_ik`**: **`ikSetup=bezier`** or Head **`neckIK=bezier`** (fixes parent measure / volume helper when block has no **`ikSetup`** enum).
- **Gate:** **`_segment_bezier_should_run_spline_stretch`** ( **`scaleSetup`** + squash **simple** / **both** / **none** ) — replaces **`squash=simple`**-only check in **`rig_frame`**.
- **Head:** same profile in **`head.py`**; removed precheck **`neckIK bezier requires segmentType parent`**.

**Files**: `bezier_ik_block_utils.py`, `segment.py`, `head.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Maya verify**: Hips bezier + **ribbon** segment, **`scaleSetup`**, squash **simple** — log **`stretchBy:translate`**, **`ikVolumeSquash:False`** on module IK; ribbon squash on **segment** joints; parent spine still **`stretchBy:scale`** (or block enum) + **`ikVolumeSquash:True`** when **`segmentType=parent`**.

**Status**: In py3 — reload **`BEZIERIKBLOCK`**, **`segment`**, **`head`**; rebuild **`rig_frame`**.

---

### October 28, 2026 - Segment `ikEndShape=cast` (`ikEndFrameHandle`)

**What**:

- **Artist intent:** End IK cast control like the **last FK `frameHandle`** shape (cast ring at start **U**, connector rails along proxy loft, through to **max U**), but starting cast **U** from **`ikEnd`** (e.g. **`tipBase`** = penultimate attach), not always the last FK joint.
- **`builder_utils.shapes_fromCast`**: new **`mode='ikEndFrameHandle'`** — single **`RAYS.cast`** from one target DAG → **`SURF.get_splitValues([u], insertMax=True, …)`** with same pre/post inset, connectors, and offset as FK **`frameHandle`**.
- **`rigShapes_utils.ik_end`**: **`shapeArg='cast'`** calls that mode; **`_ik_end_cast_source_dag`** picks cast DAG by **`ikEnd`**; **`segment.rig_shapes`** passes **`ml_fkCastTargets`**. **Control transform** placement unchanged per **`ikEnd`** (e.g. **`tipBase`** pivot on **`ml_handleTargets[int_handleEndIdx]`**, not on attach joint duplicate). Cast fail → parent **`ml_fkShapes[int_handleEndIdx]`**.
- **Not:** **`singleCast`** (one iso curve only) or **`simpleCast`** (short local span); not blindly parenting **`ml_fkShapes[-1]`** when **`int_handleEndIdx` ≠ −1**.

**Files**: `cgm/core/mrs/lib/builder_utils.py`, `cgm/core/mrs/lib/rigShapes_utils.py`, `cgm/core/mrs/blocks/organic/segment.py`; `Features/Feature_BezierIK.md` § Segment IK end shapes.

**Maya verify**: Segment **`ikSetup`** on, **`ikEndShape=cast`**, toggle **`ikEnd`** **`helper`** vs **`tipBase`** — cast profile moves along loft; **`controlIK`** pivot follows **`ikEnd`** table; Script Editor **`ikEnd cast | … castDag=…`**.

**Status**: In py3 — reload **`rigShapes_utils`** + **`builder_utils`**; rebuild module **`rig_shapes`**.

---

### October 23, 2026 - Precheck block: `ikSetup=bezier` × `segmentType=bezier`

**What**: **`rig_prechecks`** fails with *Bezier/bezier is not a viable path. Bezier/Ribbon or Bezier/Parent is recommended*. Combo treated as dead end after cycle/DG experiments.

**Files**: `segment.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

---

### October 23, 2026 - Shared module bezier (`ikSetup=bezier` × `segmentType=bezier`) — superseded

**What**:

- **`segment_bezier_uses_module_ik_curve`**: combo detection.
- **`segment_rig_segments_bezier_shared_module_curve`**: after **`rig_frame`**, segment **`segmentJoints`** get a second **`IK.bezier_spline`** with **`useBezierCurve`** = rigNull **`bezierIKCurve`** (CV wire unchanged — module **`controlIK*`** / hips chain mains).
- No overwrite of **`bezierIKCurve`** / **`bezierIKDriverCurve`** / **`ikSplineHandle`**; segment handle → **`segmentBezierIKSplineHandle`**.
- **`bezier_spline_stretch`** on segment span uses module **`bezierIKDriverCurve`**; volume squash stays on **`segmentJoints`** (unchanged **`rig_frame`** length-only IK stretch).
- Missing module curve on rigNull → warning + legacy handle-joint **`segment_rig_segments_bezier`** path.

**Files**: `bezier_ik_block_utils.py`; `Features/Feature_BezierIK.md`, `Features/Feature_MRSWiring.md`, `Branches/Archive/Branch_BezierIK.md`.

**Maya verify**: Rebuild module; log **`segment_rig_segments_bezier_shared_module_curve | sharedModuleCurve:True`**; move module bezier CVs — **ik** + **segment** chains follow; optional **`scaleSetup`** + squash **simple**.

---

### October 22, 2026 - Bezier IK + separate segment: translate stretch on module IK (superseded Oct 29)

**What** (historical):

- **Problem:** Full volume **`bezier_spline_stretch`** on **`ikJoints`** **and** squash on **`segmentJoints`** duplicated wiring.
- **Oct 22–28 interim:** **`segment_bezier_ik_module_chain_volume_squash`** turned off volume on non-parent IK but still ran arc-length stretch (sometimes with block **`segmentStretchBy=scale`** on IK).
- **Oct 29:** **`segment_bezier_module_ik_spline_stretch_profile`** — non-parent IK **translate-only** stretch; segment owns block stretch/squash options. See Oct 29 timeline entry.

**Files**: `bezier_ik_block_utils.py`, `segment.py`, `head.py`.

---

### October 22, 2026 - Head `rig_inflate` (Segment parity)

**What**:

- **Head** **`__l_rigBuildOrder__`**: **`rig_inflate`** after **`rig_segments`**, before **`rig_cleanUp`** (same as Segment).
- **`rig_frame`**: neck bezier stretch stores **`self.d_stretchInflateRes`**; **removed** inline **`segment_inflate_result_from_module_volume`** + **`bezier_inflate_parent_segment_direct_controls`** from scale-blend block.
- **`rig_inflate`**: mirrors Segment paths using **`neckIK`** instead of **`ikSetup`**; skips when **`neckBuild`** off.

**Files**: `head.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Status**: In py3 — reload **`head`** + **`BEZIERIKBLOCK`**; full neck module build through **`rig_inflate`**.

---

### October 22, 2026 - Segment precheck: allow `ikSetup=bezier` × non-parent `segmentType` (partial)

**What**: Removed blanket **`ikSetup bezier requires segmentType parent`** lock so **bezier/ribbon** (etc.) could be experimented with; **parent** (+ hips) remains the verified path. **Superseded Oct 23:** **`ikSetup=bezier`** + **`segmentType=bezier`** blocked again.

**Files**: `segment.py`; `Features/Feature_BezierIK.md`.

---

### October 22, 2026 - Segment hips parent bezier (spine-style CV chain)

**What**:

- **Problem:** Spine **`ikSetup=bezier`** + **`ikBase=hips`** needed hip/chest **`controlIKBase`** / **`controlIK`** (ribbon **`ik_base`** / **`ik_end`** shapes) **and** bezier CV mains on the IK joint span — without prerig mid helpers as CVs or legacy **`handleJoints[1]`** **`segment_handles`** spine handle.
- **`segment_bezier_ik_uses_hips_chain_mains`**: `ikSetup=bezier`, `ikBase=hips` (any `segmentType`).
- **`rig_shapes`**: **`rig_shapes_bezier_segment_hips_chain_mains`** → **`bezierIKChainStart`** / **`bezierIKChainEnd`** (snap **`ikJoints[0]`** / **`int_handleEndIdx`**); **`rig_shapes_bezier_ik_apply_from_fk`** **`skip_base_end=True`**; skip handle joint at FK index 1 + **`segment_handles`** on handle joints.
- **`rig_controls`**: **`rig_controls_bezier_segment_parent_hips_chain`** — chain mains/subs as **visSub** (same **`build_visModuleMD('visSub')`** step as **`segmentType=bezier`** **`rig_controls_bezier_segment_handles`**); hip/chest IK registered separately; **`controlsIK`** merge via **`controller_getDat_ik_merge_bezier_msglist`**.
- **`rig_frame`**: **`bezier_ik_resolve_main_ik_list`** for **`RIGFRAME.bezier`**; **`rig_frame_bezier_segment_hips_chain_master_groups`** — chain start/end **`masterGroup`** parented under **`controlIKBase`** / **`controlIK`**.

**Files**: `bezier_ik_block_utils.py`, `segment.py`, `rigFrame_utils.py` (twist WU when chain list passed); reload lists in **`Builder.py`** / **`general_utils.reloadMRSStuff`**.

**Maya verify**: User template — visSub toggles chain CVs; hip/chest on main IK vis; pickwalk includes base IK + end IK + bezier chain; no extra **`spine_*_handle`**.

**Status**: Maya-verified on user spine template.

---

### October 22, 2026 - `ikSplineBezierMode` + settings squash default

**What**:

- **Rename:** Block enum **`splineBezierMode`** → **`ikSplineBezierMode`** on **Segment**, **Head**, and **Limb** (rig UI lists, profile defaults, **`BLOCKSHARE._d_attrsTo_make`**). Values unchanged: **`uniform`** \| **`bend`**.
- **Runtime:** **`block_bezier_anchor_mode`** reads **`ikSplineBezierMode`**; falls back to **`splineBezierMode`** on older block nodes. **`RIGFRAME.bezier`** / **`segment_rig_segments_bezier`** → **`IK.bezier_spline(bezierAnchorMode=…)`**.
- **Settings squash:** **`IK.bezier_spline_stretch`** sets **`squash`** Maya default and value **1.0** when the attr is created or unconnected. Segment / Limb post-stretch: **1.0** when volume squash is active (**`squash`** **simple** / **both**); **0** when stretch runs without volume squash (**`squash:none`**). Parent Segment **`rig_frame`** bezier stretch forces **1.0** only when **`segment_bezier_ik_module_chain_volume_squash`** (**`segmentType=parent`**); separate segment deform → **0** on IK stretch path.

**Files**: `shared_dat.py`, `segment.py`, `head.py`, `limb.py`, `bezier_ik_block_utils.py`, `ik_utils.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Status**: In py3 — re-init block attrs or use new modules for **`ikSplineBezierMode`** on disk; rebuild stretch for **`squash`** default. Reload **`ik_utils`** + block stack after sync.

---

### October 22, 2026 - `IK.ribbon` skin tighten `blendLength` (py3)

**What**:

- **Problem:** Segment **`ikSetup=ribbon`** (and ribbon **`segmentType`** in **`rig_segments`**) **`TypeError`** in **`surface_tightenEnds`**: `l_cvsUse[:blendLength]` — **`blendLength`** was a **float** (e.g. **`3.0`** for six IK joints).
- **Cause:** Legacy **`int_lenJoints / 2`** true division in py3. **`extendEnds`** (default **`ribbonExtendEnds=True`**) sets **`mode_tighten=None`**, so **`twoBlend`** does not replace **`blendLength`** with an integer before slicing. Common with **two** ribbon skin influences (no mid IK); mid IK often masked the bug via **`int(int_lenInfluences/1.5)`**.
- **Not Bezier IK math:** Same **`IK.ribbon`** helper used by classic ribbon IK; more visible after squash/inflate branch rebuilds (**`get_blendList`** then skin + tighten).
- **Fix:** **`ik_utils.ribbon`** (both skin-tighten blocks): **`int_lenJoints // 2`**. **`skin_utils`**: **`int(blendLength)`** in **`surface_tightenEnds`** and **`curve_tightenEnds`** before slice / **`blendFactor`**.

**Files**: `cgm/core/rig/ik_utils.py`, `cgm/core/rig/skin_utils.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Status**: In py3 — reload libs; rebuild spine **`ikSetup=ribbon`**, **`ribbonExtendEnds` on**, no mid IK, squash on. Spot-check odd **`numJoints`** (**`5 // 2 → 2`**).

---

### October 28, 2026 - Inflate `inflateScale` hierarchy insertion (all direct-parent paths)

**What**:

- **Problem:** **`bezier_inflate_parent_direct_controls`** parented **`{rig}_inflateScale`** under caller-supplied **`m_parent`** (limb: **`segJoints_{section}[i]`**) and moved **`masterGroup`** there — broke wrist/arm directs that were already under **`blendJoints`** from **`rig_controls`**.
- **Contract:** Inflate is **insertion only** — read each direct’s **`masterGroup`** DAG parent **before** wiring, parent **`inflateScale`** under that node, then **`masterGroup`** under **`inflateScale`**: **`existingParent → {rig}_inflateScale → masterGroup → …`**. Optional entry **`m_parent`** is fallback **only** when **`masterGroup`** has no parent yet.
- **Limb:** **`_limb_bezier_inflate_parent_direct_controls`** still maps **`l_inflateDirectPlugs`** index → **`segJoints_{section}[i].drivenJoint`** (rig direct + stretch plug); **does not** pass seg joints as inflate DAG parents.
- **Limb end followRoot (Oct 21 follow-up):** **`addBall` / `addLeverEnd`** → culled end main via **`section_idx + 1 == len(handleJoints)−1`** + **`handleJoints[-1]`**; otherwise last roll section + **`ml_mains[-1]`** (arm/wrist path).

**Files**: `cgm/core/mrs/lib/bezier_ik_block_utils.py` — **`bezier_inflate_parent_direct_controls`**, **`bezier_inflate_parent_segment_direct_controls`** doc; `cgm/core/mrs/blocks/organic/limb.py` — **`_limb_bezier_inflate_parent_direct_controls`**, bezier end **`followRoot`** call site.

**Maya verify**: Bezier limb + **`squashInflateControl` on** — rebuild **`rig_segments`**; forearm span directs: **`blendJoint → …_inflateScale → masterGroup`** (not under seg/bezier deform joint). Segment **`rig_inflate`** unchanged timing; same insertion helper.

**Supersedes (doc only):** Oct 19 “**`m_parent = segJoints_{section}[i]`**” as **DAG** parent — seg joint remains **plug / drivenJoint** lookup only on limb.

---

### October 27, 2026 - Limb bezier skip end-joint tip inflate

**What**:

- **Problem:** Multi-roll limb **`segmentType=bezier`**: global inflate ramp sized as **sum(N−1)** spans per section, but **`_bezier_stretch_wire_chain_tip_inflate`** still ran on the **last roll section** tip (wrist/ankle) — missing or mismatched **`inflateFactor_*`** vs span list; wrist had inflate **`inflateScale`** without **`outFactor_*`** parity.
- **Fix:** **`bezier_spline_stretch`** kwarg **`skipTipInflate`** (gates tip inflate wire on arcLength + pointDist). Limb **`_limb_rig_segments_bezier_squash_stretch`** passes **`skipTipInflate=True`** when **`section_idx == l_rollKeys[-1]`**. Limb-end joint keeps volume squash; no tip **`inflateScale`**. Interior roll section tips unchanged.

**Files**: `cgm/core/rig/ik_utils.py`, `cgm/core/mrs/blocks/organic/limb.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Maya verify**: 2+ roll bezier sections, **`squashInflateControl` on** — rebuild **`rig_segments`**; end direct has **no** **`inflateScale`**; forearm span directs still inflate; settings **`inflateFactor_*`** count = sum of **(len(segJoints)−1)** per section.

---

### October 21, 2026 - Inflate ramp N joints, tip direct parents, factor UI flags

**What**:

- **Problem:** **`inflateFactor_*`** count followed **`outFactor`** span logic (**`N−1`** attrs for **`N`** joints). Last settings slot existed after fix but last **direct** rig joint had no **`{rig}_inflateScale`** — only span indices were in **`l_inflateDirectPlugs`**.
- **Inflate ramp:** **`_bezier_stretch_inflate_max_factor_index`** uses **`len(ml_joints)`** (not **`len−1`** squash span count). **`get_blendList`** length unchanged; **`inflateFactor_0…N−1`** on settings.
- **Volume squash unchanged:** **`outFactor_*`** still **`ml_joints[:-1]`** only (ribbon-style **N** factors on ribbon path; bezier stretch stays span-based).
- **Tip inflate wire:** **`_bezier_stretch_tip_inflate_volume_plug`** + **`_bezier_stretch_wire_chain_tip_inflate`** after span inflate loop — **arcLength** (global volume driver) and **pointDist** (last segment ratio). **`segment_inflate_stretch_result_from_volume_joints`** tip pass for ribbon/curve overlay (volume from tip joint or previous joint).
- **Artist attrs:** per-joint **`outFactor_*`** / **`inflateFactor_*`** created with **`keyable=False`**, **`hidden=False`** (channel box visible, not timeline-keyable). **`squash`**, **`squashInflate`**, **`squashInflateOffset`** remain keyable.

**Files**: `cgm/core/rig/ik_utils.py`, `cgm/core/mrs/lib/bezier_ik_block_utils.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Status**: In py3 — fresh **`rig_frame`** / **`rig_segments`** rebuild; verify **4** spine joints → **3** **`outFactor_*`**, **4** **`inflateFactor_*`**, **4** **`inflateScale`** nulls on direct controls (incl. tip).

---

### October 21, 2026 - Limb bezier end-main stable (all profiles)

**What**:

- **`_limb_rig_segments_bezier_end_main_follow_root`** (renamed from wrist helper): **followRoot** + **stableEnd** on last rig **`handleJoints`** main (**`len−1`** culled span), not prerig **`int_handleEndIdx`** alone; not gated on **`addBall`**. **Oct 28:** **`addBall`/`addLeverEnd`** → section **`section_idx + 1 == len(handleJoints)−1`** + **`handleJoints[-1]`**; else last roll key + **`ml_mains[-1]`** (arm/wrist).

**Files**: `cgm/core/mrs/blocks/organic/limb.py`; `Features/Feature_BezierIK.md`.

**Status**: In py3 — rebuild limb **`rig_segments`** for bezier roll sections.

---

### October 27, 2026 - Limb `segmentEndHandleUp`

**What**:

- **Block attr** (Limb rig UI): **`segmentEndHandleUp`** enum **`stableUp`** \| **`last`**, default **`stableUp`**.
- **`stableUp`**: last-segment **`back_aimer`** **`aimConstraint`** **`worldUpObject`** = **`stableEnd`** upObj (ribbon parity; fixes bezier end-main path that used section start main).
- **`last`**: world-up = immediate previous rig **`handleJoints`** ikBezier main.
- **`_limb_segment_end_back_aimer_world_up_node`** shared by **`_limb_rig_segments_bezier_end_main_follow_root`** and legacy **`rig_segments`** last-handle branch.

**Files**: `cgm/core/mrs/blocks/organic/limb.py`; `Features/Feature_BezierIK.md`, `Features/Feature_MRSWiring.md`.

**Status**: In py3 — reload **`limb`** block module; rebuild **`rig_segments`**; verify bezier + ribbon, both enum values, ball/leverEnd culled end main.

---

### October 19, 2026 - Bezier stretch `lengthScale` (settings)

**What**:

- **Problem**: **`stretch`** drives **`curveBlend = 1 + stretch × (r − 1)`** only. When arc ratio **`r = 1`**, **`stretch`** has no effect (correct for curve-follow, wrong for uniform bind scaling).
- **Fix**: Second settings attr **`lengthScale`** (default **1**, keyable, min **0.0001**). **`finalRatio = curveBlend × lengthScale`**. **`stretch`** unchanged; use **`lengthScale`** when the curve length ratio stays at bind.
- **`IK.bezier_spline_stretch`**: **arcLength** (global) and **pointDist** (per-segment) both multiply curve blend by **`lengthScale`**.
- **Lib**: **`_bezier_stretch_curve_blend_network`**, **`_bezier_stretch_apply_length_scale`**; DG **`{base}_stretch_lengthScale_md`**, **`{base}_stretch_seg_##_lengthScale_md`**. Return **`mPlug_lengthScale`**, **`mLengthScaleMd`**.
- **Callers**: Segment / Head / Limb unchanged — attr created on module **settings** at stretch build. No block **`lengthScale`** mirror in v1.

**Files**: `cgm/core/rig/ik_utils.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Status**: In py3 — reload **`ik_utils`**; rebuild stretch (**`rig_frame`** / limb **`rig_segments`**). Verify table in [`Feature_BezierIK.md`](../../Features/Feature_BezierIK.md) § stretch verification.

---

### October 19, 2026 - Segment `ikBezierControlShape` (ball vs segmentHandle)

**What**:

- **Segment block** enum **`ikBezierControlShape`**: **`ball`** | **`segmentHandle`** (default **`ball`**). Rig UI + **`shared_dat`** vocabulary.
- **`bezier_ik_block_utils`**: **`rig_shapes_bezier_main_cube_cast_sized`** (limb cast-thin mains); **`segmentHandle`** = cast cubes + **`limbSegmentHandle`** subs; **`ball`** = FK uniform cubes + sphere subs.

**Files**: `segment.py`, `shared_dat.py`, `bezier_ik_block_utils.py`; `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Status**: In py3 — reload lib; rebuild Segment **`rig_shapes`** with **`ikSetup=bezier`** for both enum values.

---

### October 19, 2026 - Inflate ramp UI, limb seg parent, sub-handle scale

**What**:

- **Block attrs renamed / exposed:** **`squashInflateFactorMin`**, **`squashInflateFactorMax`**, **`squashInflateFactorMode`** on Segment / Head / Limb (Squash/Stretch UI next to volume **`squashFactor*`**). Ramp drives **settings** **`{part}_inflate_inflateFactor_i`** — not **`squashFactorMin/Max`**. **`block_squash_inflate_factor_min_max`** / **`block_squash_inflate_factor_mode`** in **`bezier_ik_block_utils`** (legacy **`inflateFactorMin/Max/Mode`** on old blocks still read).
- **`midBulge`** inflate mode — fixed distance-from-center weights in **`math_utils`** (e.g. count 7 → `0, .2, .6, 1, .6, .2, 0` between min/max).
- **`ik_utils`**: **`_bezier_stretch_inflate_factor_plugs_ensure`** runs for all **`extraInflateControl`** + inflate factor list builds (fixes flat/zero ramp when min/max were 0 on legacy attrs).
- **Limb inflate parent fix:** wire moved to **end of `rig_segments`** (after per-section stretch stored on **`md_limbBezierStretchBySection`**). **`_limb_bezier_inflate_parent_direct_controls`**: resolve rig direct + inflate plug via **`segJoints_{section}[i].drivenJoint`** (Oct 19). **Superseded Oct 28:** inflate **`inflateScale`** **inserts** under existing **`masterGroup`** DAG parent — **not** under seg joints (see Oct 28 timeline entry).
- **Bezier sub control shapes:** Limb removed **`_LIMB_BEZIER_SUB_SEMISPHERE_SCALE` (0.4)** — subs use full **`jointRadius`/offset** semiSphere. Segment/Head **`rig_shapes_bezier_ik_subs`**: sub sphere scale matches main IK (**1.2**, was **×0.8**).

**Files**: EXTENDED `shared_dat.py`, `bezier_ik_block_utils.py`, `segment.py`, `head.py`, `limb.py`, `ik_utils.py`, `math_utils.py`; EXTENDED `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`.

**Status**: In py3 — re-init block attrs for **`squashInflateFactor*`** on existing modules; rebuild **rig_shapes** + **rig_segments**; verify stretch log shows non-zero inflate min/max and **`midBulge`** ramp.

---

### October 19, 2026 - Head + Limb inflate FK (Segment parity)

**What**:

- **`bezier_inflate_parent_direct_controls`** — generalized wire helper; Segment keeps **`bezier_inflate_parent_segment_direct_controls`** wrapper.
- **Head** (`neckIK=bezier`, `segmentType=parent`): **`d_bezierStretch`**, **`inflateDriveDirectParents`**, post-**`blendChainsScaleByAttr`** inflate parents (same as Segment). **Superseded Oct 22:** inflate parent wire in **`rig_inflate`** only.
- **Limb** (`segmentType=bezier`): per-section stretch + **`inflateDriveDirectParents`** (see follow-up entry above for **seg-joint** parent timing and shape scale).

**Files**: EXTENDED `bezier_ik_block_utils.py`, `head.py`, `limb.py`; EXTENDED feature + branch docs.

**Status**: Superseded for limb parent anchor + UI naming by Oct 19 entry; Head inflate timing superseded by **`rig_inflate`** Oct 22.

---

### October 19, 2026 - Segment inflate FK: direct-control parents

**What**:

- **Problem:** Inflate on IK joint scale + **`blendChainsScaleByAttr`** — at **FKIK = 0** blend follows FK attach scale → direct **`rigJoints`** (parent **`segmentType`**) showed no inflate.
- **`bezier_spline_stretch`**: kwarg **`inflateDriveDirectParents`** — IK joints get **volume squash only**; returns **`l_inflateDirectPlugs`** (full inflate PMA per index).
- **`bezier_inflate_parent_segment_direct_controls`** (Segment only for now): **`{rigJoint}_inflateScale`** null under matching **`blendJoints[i]`**, secondary scales driven from inflate plugs; **`masterGroup`** (or rig joint) parents under inflate null. Nulls stay **visible** (no forced hide) for existing direct-vis wiring.
- **`segment.py` `rig_frame`** (Oct 19): stretch + scale blend, then inflate parent pass when bezier + parent **`segmentType`** + **`squashInflateControl`**. **Superseded Oct 21:** parent wire only in **`rig_inflate`** (after **`rig_segments`**).

**Files**:

- EXTENDED: `cgm/core/rig/ik_utils.py` — `inflateDriveDirectParents`, `l_inflateDirectPlugs`, `_bezier_stretch_connect_inflate_joint_or_direct`
- EXTENDED: `cgm/core/mrs/lib/bezier_ik_block_utils.py` — `bezier_inflate_parent_segment_direct_controls`
- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py` — `d_bezierStretch`, caller + post-blend wire
- EXTENDED: `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: Maya-verified on Segment parent bezier — FK + IK inflate; rebuild module after py3 sync.

---

### October 22, 2026 - Parent `ikSetup=spline` inflate (`volumeSquashInflateOnly`)

**What**:

- **Problem:** Parent segment with **`ikSetup=spline`** showed settings **`squashInflate`** / **`inflateFactor_*`** but **no** **`{rig}_inflateScale`** above direct controls — spline IK never put volume squash on **`ikJoints`**, so volume-only overlay had nothing to sample.
- **Fix:** **`rigFrame_utils.spline`** returns **`mSplineCurve`**. **`rig_frame`** sets **`self.mSplineDriverCurve`**. **`rig_inflate`** (parent **`segmentType`**, **`scaleSetup`**, **`squashExtraControl`**) calls **`IK.bezier_spline_stretch`** with **`volumeSquashInflateOnly=True`**, **`inflateDriveDirectParents=True`**, joints = **`ikJoints`**, then **`segment_inflate_parent_rig_direct_controls`** on **`blendJoints`** (same FK-visible contract as bezier).
- **Does not** change spline stretch/twist wiring in **`rig_frame`**; does **not** call **`volumeSquashInflateOnly`** on ribbon **`segmentJoints`**.

**Files**: `ik_utils.py` — **`volumeSquashInflateOnly`**; `rigFrame_utils.py` — spline return dict; `segment.py` — **`rig_inflate`**, **`mSplineDriverCurve`**; `bezier_ik_block_utils.py` — **`segment_inflate_stretch_result_from_volume_joints`**, parent joint list helpers.

**Maya verify**: Full module build; Script Editor **`rig_inflate`**: `spline volume squash + inflate | driver:…` then `inflate direct parents | plugs:N`; FKIK=0 + **`squashInflate > 0`** bulges directs via **`inflateScale`** nulls.

---

### October 21, 2026 - Segment `rig_inflate` + ribbon segment overlay (do not replace ribbon squash)

**What**:

- **`rig_inflate`** added to Segment **`__l_rigBuildOrder__`** after **`rig_segments`**. Single place for **`segment_inflate_parent_rig_direct_controls`** on overlay segment types.
- **`segmentType=ribbon` / `ribbonLive`**: segment deform stays **`IK.ribbon`** in **`rig_segments`**. Inflate overlay in **`rig_inflate`** only — **`segment_inflate_stretch_result_from_volume_joints`** on **`segmentJoints`**, **`leave_joint_volume_wiring=True`** (settings inflate + PMA plugs for directs; **no** joint scale reconnect).
- **Regression fixed:** calling **`bezier_spline_stretch`** **`volumeSquashInflateOnly`** + **`replaceExisting`** on seg joints after ribbon **destroyed** ribbon squash wiring.

**Do not (ribbon segment + inflate on):**

- Second **`bezier_spline_stretch`** / **`replaceExisting`** on **`segmentJoints`** post-**`IK.ribbon`**
- Inflate parent or volume overlay in **`rig_frame`** (runs before **`rig_segments`**)
- **`extraInflateControl`** on **`squash_stretch_ik_share_kwargs`** → **`IK.ribbon`**
- Rewire **`segmentJoints`** via **`_bezier_stretch_connect_inflate_joint_or_direct`** on ribbon path
- Standalone “ensure settings attrs” without a successful inflate build

**Files**: `segment.py` — **`rig_inflate`**, **`d_stretchInflateRes`**; `bezier_ik_block_utils.py` — **`segment_inflate_stretch_result_from_volume_joints`**, **`segment_inflate_parent_rig_direct_controls`**.

**Status**: In py3 — full module rebuild; Script Editor: **`rig_inflate`** → `ribbon segment overlay | leave joint squash wiring` → `inflate direct parents | plugs:N`.

---

### October 20, 2026 - Segment non-bezier inflate (parent null only)

**What**:

- **Ribbon / curve / spline** (overlay segment types): no inflate kwargs on **`IK.ribbon`** / **`IK.curve`** share dict. Overlay builds settings inflate from **existing** volume drivers, then direct-parent nulls (superseded timing by **`rig_inflate`** Oct 21 for ribbon **`segmentType`**).
- **`ikSetup=spline`** in scale-blend gate when **`scaleSetup`**.
- **`ikSetup=rp`**: log when **`squashInflateControl`** on — no IK volume network.

**Files**: `bezier_ik_block_utils.py` — **`segment_inflate_stretch_result_from_volume_joints`**; `segment.py` — **`d_stretchInflateRes`**, **`rig_inflate`**.

**Status**: See Oct 21 entry for ribbon **`segmentType`** timing.

---

### October 19, 2026 - `squashInflateControl`, IK share filter, stretch DAG parenting

**What**:

- **Block `squashInflateControl`** (Segment, Head, Limb; default **on**): drives **`bezier_spline_stretch`** **`extraInflateControl`** only (`squashInflate`, `squashInflateOffset`, `{part}_inflateFactor_i` ramp). **`squashExtraControl`** still owns volume **`outFactor`** only. Legacy blocks without the attr fall back to **`squashExtraControl`** via **`bezier_ik_block_utils.block_squash_inflate_control`**.
- **Do not put inflate flags on `d_squashStretch` for ribbon/curve:** **`shared_dat.squash_stretch_ik_share_kwargs`** filters **`extraInflateControl`** + **`inflateFactor*`** before **`_d_ribbonShare.update`** — fixes **`IK.curve()`** / **`IK.ribbon()`** `TypeError` on limb roll **`segmentType=curve`** builds.
- **Twist WU default (Segment):** **`ikSplineTwistUpEnd`** default **y+** (Head unchanged **z-**).
- **Stretch DAG under rigNull:** **`bezier_spline_stretch(parentGutsTo=mRigNull)`** creates **`{baseName}_bezierStretch_grp`** on rigNull and parents transform DAG (e.g. **`{base}_inflateSample_##_floorUtil`**) so rig cleanUp does not delete inflate sampling utils.

**Files**:

- EXTENDED: `cgm/core/rig/ik_utils.py` — `parentGutsTo`, `_bezier_stretch_guts_group`, `_bezier_stretch_parent_dag_under`
- EXTENDED: `cgm/core/mrs/lib/shared_dat.py`, `bezier_ik_block_utils.py`
- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py`, `head.py`, `limb.py` — attr, callers, ribbon share filter
- EXTENDED: `cgm/core/mrs/lib/block_utils.py` — limb squash UI lists
- EXTENDED: `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: In py3 — reload **`ik_utils`**, block modules, **`shared_dat`** before limb **rig_segments** / bezier stretch rebuild.

---

### October 15, 2026 - Twist WU attrs, advanced twist, inflate contract, Head mid aim

**What**:

- **Spline bezier twist (Segment + Head):** Block attrs **`ikSplineTwistUpStart`** / **`ikSplineTwistUpEnd`** (`shapeDirection` enum; start **y+**; end **y+** on Segment, **z-** on Head — Oct 19 Segment default). **`bezier_ik_connect_spline_advanced_twist`** in **`bezier_ik_block_utils.py`** → **`RIGDYN._apply_hair_spline_ik_advanced_twist`** (`dWorldUpType` Object Rotation Up Start/End, fwd/up axes from orientation, WU matrices from base/end IK). Driver **`twistStart`/`twistEnd`** still from **`RIGFRAME.bezier`** + **`ikSplineTwistEndConnect`** (Head: **`twistEndAdd`** on **`headIK`** when split). **No** **`IK.handle_fixTwist`** on ikSpline bezier handles.
- **Inflate:** settings **`inflateFactor_*`** attrs no longer clamped to ≥ 0; negative block **`squashInflateFactorMin`** (legacy **`inflateFactorMin`**) + ramp modes allow **contract** on some joints while **`squashInflate` > 0** (`volScale + factorSample × squashInflate`).
- **Head mid IK (Head-only):** Block **`ikMidAimSetup`** (default off). **`ikMidSetup=linearTrack`** + aim on: **`{part}_midRootEnd_aimRef`** under **`controlIKBase`**, **`aimConstraint`** to end IK; **`orientConstraint`** ref → each mid **`mainDriver`** (track attach target). Replaces driver-to-driver aim for that path. Segment has no **`ikMidAimSetup`** attr (legacy driver-chain aim when mid track aim runs).

**Files**:

- EXTENDED: `cgm/core/mrs/lib/bezier_ik_block_utils.py` — `bezier_ik_connect_spline_advanced_twist`, `bezier_ik_block_twist_world_up_vectors`
- EXTENDED: `cgm/core/mrs/lib/rigFrame_utils.py` — `bezier` calls advanced twist; `segment_mid` Head linearTrack root→end aim
- EXTENDED: `cgm/core/rig/dynamic_utils.py` — optional `v_worldUpStart` / `v_worldUpEnd` on `_apply_hair_spline_ik_advanced_twist`
- EXTENDED: `cgm/core/rig/ik_utils.py` — negative inflate factor plugs
- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py`, `head.py` — `ikSplineTwistUp*` attrs; Head `ikMidAimSetup` (existing)
- EXTENDED: `cgm/core/mrs/blocks/organic/limb.py` — limb section twist delegates to shared helper
- EXTENDED: `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: In py3 — Head neck bezier + mid linearTrack aim user-verified; Segment twist attrs on block; reload **`rigFrame_utils`**, **`bezier_ik_block_utils`**, **`ik_utils`**, block module before rig frame rebuild.

---

### October 15, 2026 - Head bezier pickwalk + controller_getDat

**What**:

- **`rig_skeleton`**: **`msgList_connect('controlSegMidIK', ml_ikMidControls)`** (Segment parity — required for **`bezier_ik_pickwalk_controls`**).
- **`rig_controls`**: neck bezier path registers end **`controlIK`** + reconnects **`controlIK`/`controlIKBase`**; subs + **`bezier_ik_pickwalk_controls`** → **`controlsIK`**; **`controlIKNeckRoot`** prepended when present; **`headIK`** excluded from pickwalk (still **`controlsAll`** + **`controller_getDat`**).
- **`d_controlDat_links`** + **`controller_getDat`** bezier branch (match Segment dedupe + ordered pickwalk + **`headIK`**).

**Files**: EXTENDED `head.py`; EXTENDED `Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: Rebuild **rig controls** + puppet **controller_verify** after reload **`head`**.

---

### October 19, 2026 - Head neck bezier head IK joint (Maya-verified)

**What**:

- **Head** **`neckIK=bezier`**, **`neckControls > 1`**: **`ml_ikJoints[-1]`** (`head_*_ik_sknJnt`) is a **clean** child of **`headIK`** — no **`pointConstraint`**, **`followIK`**, or **`_splineControl`** on that joint (differs from **Segment** end follow). Neck solve uses **`ml_ikUse`** with **`_splineEnd`** parented under **`ml_ikJoints[-2]`**; ribbon end stays on neck-end **`controlIK`**. **`mTwistEndControl=headIK`**. **`scaleSetup`**: no redundant **`scaleConstraint(headIK → last ik)`** when split.

**Files**: EXTENDED `head.py`; EXTENDED `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: Maya-verified on user template.

---

### October 23, 2026 - pointDist translate stability + ribbon skipAim scale

**What**:

- **`IK.bezier_spline_stretch`** **`squashMeasure=pointDist`**: bind-time POCI **U** only (**`b_track_joint_parameter=False`**) so **`segmentStretchBy=translate`** does not NPOT-feedback through **`distanceDim`**. **`_bezier_stretch_point_dist_bind_rest`** for bind rest; clamp per-segment ratio and master-scale divisor before stretch blend.
- **Segment / Head / Limb** ribbon (and segment/head/limb curve scale path): **`setupAimScale`** only when **`segmentStretchBy=scale`** and **not** **`squashSkipAim`**.
- **Module IK stretch split**: **`segment_bezier_ik_module_chain_stretch_squash_measure`** + **`applyVolumeSquash`** — non-**parent** **`segmentType`** → arc-length stretch on **`ml_ikUse`** only; **parent** keeps full squash/stretch on module IK.

**Files**:

- EXTENDED: `cgm/core/rig/ik_utils.py`
- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py`, `head.py`, `limb.py`
- EXTENDED: `Features/Feature_BezierIK.md`, `Features/Feature_MRSWiring.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: Code complete — **Maya verify** ribbon skip aim + spine bezier **`pointDist`** translate stretch (no runaway translate / **`ratio_md`** divide-by-zero).

---

### October 23, 2026 - Segment hips/base orient follow + `ml_ikBlendUse`

**What**:

- **`segment_ik_spline_orient_follow_setup`** / **`segment_ik_base_orient_follow_setup`** in **`bezier_ik_block_utils`** — **`followIK`** on **`controlIK`** / **`controlIKBase`** only (not **`bezierIKChain*`** mains).
- **Hips `ikBase`**: **`*_ikOrientFrame`** under pelvis receives orient **`followIK`** blend; **`segment_ik_base_orient_follow_setup(self, …)`** sets **`self.ml_ikBlendUse[0]`** to orient frame for FK/IK **`blendChainsBy`**; **`ml_ikUse[0]`** solver pelvis unchanged.
- **`rig_dataBuffer`**: **`ml_ikBlendUse`**; **`rig_frame`** FK/IK uses **`self.ml_ikBlendUse`** as IK chain2.

**Files**: EXTENDED `segment.py`, `bezier_ik_block_utils.py`; EXTENDED `Features/Feature_BezierIK.md`, `Features/Feature_MRSWiring.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: **Maya-verified** (parent spine hips bezier/spline). PR cleanup: head inline follow, dedupe **`rig_frame`** blocks, remove **`pprint`** — see [fix list](#before-merge--pr-fix-list).

---

### October 15, 2026 - pointDist masterScale + Head control split

**What**:

- **`IK.bezier_spline_stretch`** **`squashMeasure=pointDist`**: `_bezier_stretch_seg_final_ratio_network` no longer divides bind rest distance by `masterScale` (was canceling scale compensation and doubling volume squash under global scale). Now **`segRatio = (distance / masterScale) / bindSegDist`** — same contract as arcLength (normalize live measure only) and legacy ribbon pointDist (`distance / (aimBase * masterScale)`).
- **Head** **`neckIK=bezier`**: **`headIK`** remains the main head anim control; **`controlIK`** is a separate neck-end **ikBezier** handle (`rig_shapes` from end **`ribbonIKDriver`**). **`rig_controls`**: register end **`controlIK`** before bezier subs/pickwalk; **`headIK`** not duplicated in primary **`controlsIK`** pickwalk. **`rig_frame`**: ribbon end on neck-end **`controlIK`**; head IK joint under **`headIK`**; stretch on **`ml_ikUse`** through neck + spline end (see Oct 19 for constraint-free head joint). **`int_handleEndIdx = -2`** for end-cube FK sizing.

**Files**:

- EXTENDED: `cgm/core/rig/ik_utils.py` — pointDist per-segment ratio + inflate floor util cleanup (prior)
- EXTENDED: `cgm/core/mrs/blocks/organic/head.py` — shapes, controls, frame for split controls
- EXTENDED: `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: **Maya-verified** — pointDist squash/stretch under puppet scale; Head neck bezier + head anim control on user template.

---

### October 14, 2026 - Head neck bezier + shared block utils

**What**: **Head** block **`neckIK=bezier`** with **`segmentType=parent`** (phase 1): CV mains/subs, `RIGFRAME.bezier`, `bezier_spline_stretch` + inflate attrs, FK/IK scale via **`blendChainsScaleByAttr`**. Extracted Segment bezier helpers to **`bezier_ik_block_utils.py`** (Segment, Head, Limb import).

**Files**:

- NEW: `cgm/core/mrs/lib/bezier_ik_block_utils.py`
- EXTENDED: `cgm/core/mrs/blocks/organic/head.py` — prechecks, attrs, `rig_dataBuffer`, `rig_shapes`, `rig_controls`, `rig_frame`, `rig_skeleton`
- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py` — call shared utils (removed duplicated helpers)
- EXTENDED: `cgm/core/mrs/blocks/organic/limb.py` — import shared utils for squash / bezier shape helpers
- EXTENDED: `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`

**Status**: Code complete — **Maya sign-off pending** (Head neck bezier + Segment regression after utils extract).

---

### October 12, 2026 - Branch doc and IK map

**What**: Opened Bezier IK branch tracking; documented MRS `ikSetup` paths, `ik_utils` alignment checklist, and open integration options. IK-only scope (no mesh/proxy).

**Files**:

- NEW: `Branches/Archive/Branch_BezierIK.md`

**Decisions**:

- Integration path left TBD until prototype chunks are reviewed.
- Feature contract doc (`Feature_BezierIK.md`) deferred until behavior is agreed.

**Status**: Superseded by Phase 1 entry below.

---

### October 12, 2026 - Prototype ported to `ik_utils` (no MRS)

**What**: Script-editor prototype merged into py3 as `IK.bezier_spline` plus `CURVES.sample_polyline_by_parameter`. **No** `rigFrame_utils`, **no** segment block, **no** `ikSetup` enum this pass.

**Files**:

- EXTENDED: `cgm/core/lib/curve_Utils.py` — `sample_polyline_by_parameter`
- EXTENDED: `cgm/core/rig/ik_utils.py` — `bezier_spline`, private Bezier/driver helpers
- NEW: `cgm/core/rig/bezier_utils.py` — `bezier_controls_add` on **`bezierIKCurve`** from `bezier_spline` (not hidden driver)

**Alignment notes**:

- Meta return dict (`mBezierCurve`, `mDriverCurve`, `mIKHandle`, …); `msgList` on driver/handle; `cgmType` `bezierIKCurve` / `splineIKCurve`.
- Twist plugs via existing `IKHandle_addSplineIKTwist` (default `advancedTwistSetup=False`).
- `moduleInstance` / rigNull guts path kept for later MRS — **omit** in native Maya tests.
- Stretch, ribbon drivers, end `blendChainsBy` — **deferred** to MRS orchestration phase.

**Decisions**:

- **Integration option**: `ik_utils` first (confirmed); MRS blocks after Maya sign-off.
- POCI sample uses uniform Bezier U (same as prototype); joint anchors use polyline arc-length.

**Native Maya test** (after Reload Dependencies or `CGM._reload` if needed):

```python
import cgm.core.rig.ik_utils as IK
import cgm.core.rig.bezier_utils as RIGBEZIER

# Select root joint of a non-branching chain, then:
_res = IK.bezier_spline(baseName='testBezier')
mc.select(_res['mBezierCurve'].mNode)
RIGBEZIER.bezier_controls_add()

# Optional exact-length stretch (sine/wave tabled — use hidden driver)
_stretch = IK.bezier_spline_stretch(
    root_joint=_res['ml_joints'][0],
    driver_curve=_res['mDriverCurve'],
    settings_node=_res['mBezierCurve'],
    aim_axis='x',
    name='testBezierStretch')
```

**Status**: Code in py3 — artist Maya verification pending (core path only; sine/wave tabled).

---

### October 12, 2026 - Sine deformer on spline IK driver (prototype chunk)

**What**: Script-editor `add_sine_to_spline_curve` ported as `IK.spline_ik_curve_add_sine`. Duplicates the driver, `create`/`local` feed from source, sine nonLinear on duplicate, animator `waveAmplitude` / `waveLength` / `waveOffset` on output transform, optional rewire of spline `ikHandle.inCurve` to deformed `worldSpace[0]`.

**Files**:

- EXTENDED: `cgm/core/rig/ik_utils.py` — `spline_ik_curve_add_sine`, `_spline_ik_nurbs_curve_xform_and_shape`

**Alignment notes**:

- Meta return dict; `cgmType` `splineIKSineCurve` on output; source stays typed `splineIKCurve` (hidden when `hide_source=True`).
- Works on any NURBS spline driver (Bezier hidden driver or plain `IK.spline` curve).
- No msgList wiring yet — optional later link output curve ↔ `ikHandles` / setup group.
- `bezier_spline_stretch` `driver_curve` must be **deformed** `mOutputCurve` for `curveInfo` when sine is in the chain — not the hidden POCI driver.

**Native Maya test** (after `bezier_spline`):

```python
import cgm.core.rig.ik_utils as IK

_res = IK.bezier_spline(baseName='dynamicChain')
_sine = IK.spline_ik_curve_add_sine(
    source_curve=_res['mDriverCurve'],
    ik_handle=_res['mIKHandle'],
    baseName='dynamicChain',
    amplitude=1.0,
    wavelength=4.0,
    offset=0.0)
IK.bezier_spline_stretch(
    root_joint=_res['ml_joints'][0],
    driver_curve=_sine['mOutputCurve'],
    settings_node=_res['mBezierCurve'],
    aim_axis='x',
    name='dynamicChainExact')
```

**Status**: **TABLED** (see top of doc) — code in py3 for when sine stack resumes.

---

### October 12, 2026 - Sine handle fit to curve span

**What**: `spline_ik_sine_handle_fit_to_curve` — aim handle local Y first CV → last CV, `scaleY` = half straight span, `lowBound`/`highBound` ±1. Called automatically from `spline_ik_curve_add_sine` when `fit_handle=True` (default).

**Files**: EXTENDED `cgm/core/rig/ik_utils.py`

**Re-fit on existing setup**:

```python
IK.spline_ik_sine_handle_fit_to_curve(
    curve=_sine['mSourceCurve'],
    sine_handle=_sine['mSineHandle'],
    sine_deformer=_sine['mSineDeformer'],
    baseName='dynamicChain')
```

**Status**: **TABLED** (with sine).

---

### October 12, 2026 - Wave blend output (local blendShape)

**What**: `spline_ik_curve_add_wave_blend` — final curve with `create` from clean base + local `blendShape` from sine target; root CV pinned, `root_fade_cvs` smoothstep; animator `waveAmount` on output. IK follows `mOutputCurve`.

**Files**: EXTENDED `cgm/core/rig/ik_utils.py`

**Pipeline** (reload `ik_utils`):

```python
_res = IK.bezier_spline(baseName='dynamicChain')
_sine = IK.spline_ik_curve_add_sine(
    source_curve=_res['mDriverCurve'],
    ik_handle=None,
    baseName='dynamicChain')
_wave = IK.spline_ik_curve_add_wave_blend(
    base_curve=_res['mDriverCurve'],
    wave_target_curve=_sine['mOutputCurve'],
    ik_handle=_res['mIKHandle'],
    baseName='dynamicChain')
IK.bezier_spline_stretch(
    root_joint=_res['ml_joints'][0],
    driver_curve=_wave['mOutputCurve'],
    settings_node=_res['mBezierCurve'],
    aim_axis='x',
    name='dynamicChainExact')
```

Sine tuning stays on sine output (`waveAmplitude`, …); blend on final output (`waveAmount`).

**Status**: **TABLED** — do not block Phase 1 sign-off on this path; resume alignment + artist workflow later.

---

### October 14, 2026 - Bezier stretch inflate + limb segment squash-stretch

**What**: Extended **`IK.bezier_spline_stretch`** with optional **inflate** layer on top of volume squash (does not change volume `outFactor` math). Settings: **`squashInflate`**, **`squashInflateOffset`**, per-index **`{part}_inflate_inflateFactor_i`** (block ramp: **`squashInflateFactorMin/Max/Mode`** — Oct 19 UI rename from **`inflateFactor*`**). Offset sampling: shift along chain, lerp adjacent factors (ribbon_seal / `split_blends` style). **Limb** bezier roll sections call stretch with global inflate indices across sections. DG: **`_bezier_stretch_dg_named_node`** (`mc.createNode` + `cgmNode` rename); floor index via **`floorUtil`** + expression (avoid `cgmNode(nodeType='floatMath')`). **Oct 19:** block **`squashInflateControl`** toggles inflate layer; **`floorUtil`** transforms parent under **`{base}_bezierStretch_grp`** on rigNull (**`parentGutsTo`**).

**Files**:

- EXTENDED: `cgm/core/rig/ik_utils.py` — inflate factor attrs, offset sample network, `inflateAdd_*`, `extraInflateControl` kwargs
- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py` — `inflateFactor*` block attrs, stretch caller kwargs
- EXTENDED: `cgm/core/mrs/blocks/organic/limb.py` — bezier segment stretch, `_limb_bezier_inflate_slide_global_spec`
- EXTENDED: `Features/Feature_BezierIK.md`, `Branches/Archive/Branch_BezierIK.md`

**Artist / TA notes**:

- Inflate strength is **`squashInflate`** (default **0**); factor attrs alone do not bulge until it is raised.
- Rebuild segment/limb **rig_segments** (or full module build) after py3 sync — stale inflate expression/DG from prior builds should be replaced, not patched in place.

**Status**: In py3 — limb bezier segment stretch building; Maya verify inflate + offset on arm template ongoing.

---

### October 13, 2026 - Segment parent bezier + squash/stretch (Maya-verified)

**What**: MRS Segment build for **`ikSetup=bezier`**, **`segmentType=parent`**: CV main/sub controls, `RIGFRAME.bezier`, end follow, **`scaleSetup` + squash `simple`** → `IK.bezier_spline_stretch` with **`segmentStretchBy`** translate and scale. Squash skeleton **`segmentScaleCompensate`** on ik/fk/blend at **`rig_skeleton`**. Scale setup FK/IK → blend uses **`RIGCONSTRAINT.blendChainsScaleByAttr`** (per-axis `blendTwoAttr`) instead of scaleConstraint (fixes doubled / uneven blend scale). Translate-mode volume squash uses linear **1/clamped ratio** (`_bezier_stretch_volume_driver`).

**Files**:

- EXTENDED: `cgm/core/mrs/blocks/organic/segment.py` — bezier `rig_shapes` / `rig_frame` / `rig_skeleton`, stretch gate, scale blend path
- EXTENDED: `cgm/core/mrs/lib/rigFrame_utils.py` — `bezier()`
- EXTENDED: `cgm/core/rig/ik_utils.py` — `bezier_spline_stretch` (`stretchBy`, volume driver)
- EXTENDED: `cgm/core/rig/bezier_utils.py` — CV wire from parallel sub lists
- EXTENDED: `cgm/core/rig/constraint_utils.py` — `blendChainsScaleByAttr`
- NEW: `Features/Feature_BezierIK.md`; updated `Branches/Archive/Branch_BezierIK.md`, `AGENTS.md`, `Feature_MRSWiring.md`

**Block toggles**:

- `scaleSetup` + `squash` = **simple** → stretch network
- `segmentStretchBy` = **translate** | **scale**
- Precheck: bezier requires **parent** segment type; `scaleSetup` allowed on bezier (old block removed)

**Maya**: Rebuild segment module after reload `ik_utils` / `constraint_utils` / segment stack. User sign-off: translate + scale parent segment methods working.

**Status**: Active — parent segment bezier stretch + scale blend verified; sine/wave still tabled.

---

### October 13, 2026 - Step Build runs rig prechecks in UI

**What**: MRS **Rig → Step Build** no longer raises `ValueError` from `rigFactory` when block prechecks fail (e.g. `ikSetup=bezier` with `segmentType` ribbon). Matches **Rig → Prechecks** behavior: `asRigFactory(autoBuild=False, mode='prechecks')` first; on failure the stepped window lists numbered errors and omits build-step buttons (Script Editor still gets factory precheck lines).

**Files**:

- EXTENDED: `cgm/core/mrs/Builder.py` — `ui_stepBuild._uiFunc_rigPrechecks`, `_uiFunc_layoutPrecheckFailure`, `build_layoutWrapper` gate

**Artist / TA workflow**:

- Misconfigured bezier segment (wrong `segmentType`, parent control/joint count, skeleton state, …) → open Step Build → read **Precheck errors** panel; fix block attrs → retry.
- **Rig → Prechecks** on selection still valid for batch / script-editor-only pass/fail banners.

**Status**: In py3 — reload `Builder` module or relaunch MRS Builder after sync.

---

### October 13, 2026 - Docs sync (build matrix + cross-refs)

**What**: Documented MRS **build matrix** (parent vs `segmentType` bezier × squash/stretch). Updated goals, PR next steps, [`Feature_BezierIK.md`](../../Features/Feature_BezierIK.md) roadmap, [`Feature_MRSWiring.md`](../../Features/Feature_MRSWiring.md) rigNull table, [`AGENTS.md`](../../AGENTS.md) index.

**Status**: Docs only — no py3 change.

---

## Deliverables

### Phase 0 — Prototype validation

- [x] Prototype reviewed and mapped to `ik_utils`
- [ ] Maya validation on joint chain (native test snippet above)

### Phase 1 — `ik_utils` / `bezier_utils`

- [x] `bezier_spline` + curve sampling helper (`ik_utils`)
- [x] `bezier_controls_add` (`bezier_utils`) + Create menu / toolbox **BzrCtl**
- [x] `bezier_spline_stretch` (`ik_utils`) — `curveInfo`, `stretchBy`, volume driver split translate/scale; settings **`lengthScale`** × curve blend (Oct 19)
- [ ] **TABLED** `spline_ik_curve_add_sine` + `spline_ik_sine_handle_fit_to_curve`
- [ ] **TABLED** `spline_ik_curve_add_wave_blend` — local blendShape stack
- [x] Maya sign-off — parent segment: twist, CV controls, stretch translate/scale, squash, scale blend (**no sine/wave**)

### Phase 2 — `rigFrame_utils`

- [x] `RIGFRAME.bezier` — `bezier_spline`, masterScale, twist, `bezierIKDriverCurve` on rigNull

### Phase 3 — MRS Segment wiring

- [x] `segment` bezier path (`rig_shapes`, `rig_frame`, `rig_controls`, pickwalk)
- [x] `ikSetup` **bezier** in block enum / precheck (parent `segmentType`)
- [x] Step Build surfaces `rig_prechecks` failures in UI (no GuiFactory traceback)
- [x] **Head** `neckIK=bezier` + parent `segmentType` (stretch/squash/inflate + **`headIK`** / **`controlIK`** split — template Maya-verified)
- [x] **Head** **`rig_inflate`** after **`rig_segments`** (Oct 22)
- [x] Segment **`ikSetup=bezier`** + non-parent segment — IK **translate** stretch + segment owns volume squash (Oct 29 profile)
- [x] Head **`neckIK=bezier`** + non-parent **`segmentType`** — same stretch profile; precheck parent lock removed (Oct 29)
- [x] `bezier_ik_block_utils.py` — shared shapes / pickwalk / squash compensate
- [x] `segmentType` **bezier** (+ squash/stretch on seg driver; Maya verify pending)
- [ ] Limb `segmentType=bezier` — [x] `rig_segments` squash/stretch + inflate kwargs; [ ] shapes/controls / puppet regression

### Phase 4 — Design contract

- [x] `Features/Feature_BezierIK.md`
- [x] `AGENTS.md` index line

### Testing

- [x] Segment build smoke — bezier parent + scaleSetup + squash simple
- [x] Segment parent bezier + **`ikBase=hips`** — dual IK handles, chain CVs, visSub, **`rig_frame`** masterGroup parenting (Oct 22)
- [ ] Hips bezier + **ribbon** (or seg bezier) segment — log **`stretchBy:translate`**, **`ikVolumeSquash:False`** on module IK; block stretch/squash on **`segmentJoints`**
- [x] Stretch translate / scale; FKIK scale blend to blend chain
- [ ] Bezier **`lengthScale`** — bind **`r=1`** keys length; **`stretch=1`**, **`lengthScale=1`** + deformed curve matches pre-**`lengthScale`** behavior (see feature doc verify table)
- [x] **`squashMeasure` pointDist** + **`segMeasure`** master scale — no double global squash (Oct 15)
- [x] Head neck bezier — **`headIK`** anim + neck-end **`controlIK`**; head IK joint clean under **`headIK`** (Oct 19)
- [x] Head **`ikMidAimSetup`** + **`linearTrack`** — root→end **`midRootEnd_aimRef`**, orient on **`mainDriver`** (Oct 15)
- [x] Segment + Head **`ikSplineTwistUpStart`** / **`ikSplineTwistUpEnd`** on bezier build (Oct 15)
- [x] Negative inflate factor ramp for contract/inflate contrast (Oct 15; block **`squashInflateFactorMin`** Oct 19)
- [x] **`squashInflateControl`** off — no inflate settings attrs / floorUtil DAG; on — inflate layer + rigNull parenting (Oct 19)
- [x] Segment parent bezier — inflate visible in **FK** via **`{rigJoint}_inflateScale`** parents (not FK/IK scale blend); IK mode no double inflate (Oct 19)
- [x] Head neck bezier + parent segment — inflate parent path via **`rig_inflate`** (Oct 22; was inline **`rig_frame`** Oct 19)
- [x] Limb `segmentType=bezier` — per-section inflate parents under **`segJoints_*`**; wire at end of **`rig_segments`** (Oct 19)
- [x] Inflate ramp **N** factor attrs vs **N−1** **`outFactor_*`** on bezier stretch; tip **`inflateScale`** on last direct rig joint (Oct 21)
- [ ] Segment parent **`ikSetup=spline`**, **`scaleSetup`**, squash + **`squashExtraControl`**: **`{rig}_inflateScale`** on **`blendJoints`** after **`rig_inflate`** (Oct 22)
- [x] Limb bezier end-main **followRoot** / **stableEnd** on ankle (and all profiles), not wrist-only guard (Oct 21)
- [x] Block **`squashInflateFactorMin/Max/Mode`** in Squash/Stretch UI; **`midBulge`** ramp; settings **`{part}_inflate_inflateFactor_*`** on stretch build (Oct 19)
- [x] Bezier **ikBezierSub** shapes — full-size segment cast / FK sphere (no 0.4× / 0.8× sub scale) (Oct 19)
- [x] Limb roll **`segmentType=curve`** — no **`extraInflateControl`** leaked into **`IK.curve`** (Oct 19)
- [x] Step Build — precheck fail (e.g. parent control/joint count) shows error list, window stays open (**`ikSetup=bezier` × non-parent `segmentType`** no longer blocked — Oct 22)
- [ ] Segment **`ikEndShape=cast`** — **`tipBase`** vs **`helper`**: cast span to loft tip; **`controlIK`** pivot on penultimate vs end handle ( **`rig_shapes`** rebuild)
- [ ] Mirror / full puppet regression with bezier subs on rigNull

---

## PR Notes

### TBD

#### Overview

Bezier IK for MRS segments (and related modules): Bezier driver curve + joint solve, integrated via `ik_utils` and `rigFrame_utils` patterns. Block enum and feature doc follow locked integration choice.

#### Major changes

- `cgm/core/rig/ik_utils.py` — `bezier_spline`, `bezier_spline_stretch` (**`lengthScale`**, **`volumeSquashInflateOnly`**, curve-blend helpers), `inflateDriveDirectParents` / `l_inflateDirectPlugs`
- `cgm/core/mrs/lib/bezier_ik_block_utils.py` — **`segment_inflate_stretch_result_from_volume_joints`**, **`segment_inflate_parent_rig_direct_controls`**, **`segment_inflate_direct_parent_joint_list`**
- **Module IK stretch split**: **`segment_bezier_module_ik_spline_stretch_profile`**, **`block_uses_bezier_module_ik`**, **`_segment_bezier_should_run_spline_stretch`**
- `cgm/core/mrs/blocks/organic/segment.py` — stretch profile in **`rig_frame`**
- `cgm/core/mrs/blocks/organic/head.py` — neck bezier stretch profile; precheck unlock
- `cgm/core/rig/bezier_utils.py` — CV control wire
- `cgm/core/rig/constraint_utils.py` — `blendChainsScaleByAttr`
- `cgm/core/mrs/lib/rigFrame_utils.py` — `bezier`
- `cgm/core/mrs/blocks/organic/segment.py` — bezier build + squash/stretch + scale blend
- `cgm/core/mrs/Builder.py` — Step Build precheck gate on `ui_stepBuild`
- `cgm/core/mrs/lib/shared_dat.py` — `ikSetup` includes `bezier`

#### Breaking changes

None expected until block enum changes; document if existing `spline` behavior shifts.

#### Maya test plan

- Segment: `ikSetup=bezier`, `segmentType=parent`, `scaleSetup`, squash `simple`; test `segmentStretchBy` translate and scale; settings **`lengthScale`** when arc ratio **1**; **`stretch=1`** + **`lengthScale=1`** curve deformation unchanged vs older builds.
- FKIK blend: blend joint scale matches IK/FK at extremes; no scaleConstraint doubling.
- Step Build: with `ikSetup=bezier` + `segmentType` ribbon (or other fail), window lists precheck errors; after fix to **parent**, step buttons appear.
- Reload `ik_utils` + `constraint_utils` after lib edits; rebuild module.
- **`squashMeasure` pointDist** on Segment or Head bezier: scale puppet master; segment ratios stay ~1 at rest; volume squash matches arcLength feel.
- Head **`neckIK=bezier`**, **`neckControls > 1`**: **`head_*_ik_anim`** + separate neck-end ikBezier **`controlIK`**; **`head_*_ik_sknJnt`** parented under **`headIK`** only (no spline-end constraints on that joint); neck-end cube space/switch targets **`headIK`**.
- Head **`ikMidSetup=linearTrack`**, **`ikMidAimSetup` on**: mid drivers orient from **`midRootEnd_aimRef`** (child of base IK), not adjacent-driver aims.
- Segment / Head bezier: tweak **`ikSplineTwistUpStart`** / **`ikSplineTwistUpEnd`**, rebuild rig frame; ikHandle **`dWorldUpVector`** / **`dWorldUpVectorEnd`** follow enums.
- Inflate: **`squashInflateControl` on**, **`squashInflateFactorMin=-1`**, **`squashInflateFactorMode=midPeak`** (or **`midBulge`**), **`squashInflate > 0`** — ends contract, mid inflates; settings show **`{part}_inflate_inflateFactor_*`**; **`head_bezier_inflateSample_*_floorUtil`** under **`head_bezier_bezierStretch_grp`** on rigNull after rebuild.
- Segment / Head parent bezier inflate: **FKIK = 0**, raise **`squashInflate`** — direct joints bulge; **`{rig}_inflateScale`** visible under blend (Head: neck **`rigJoints`**).
- Segment parent **`ikSetup=spline`**, **`scaleSetup`**, **`squashExtraControl`**: rebuild through **`rig_inflate`**; logs **`spline volume squash + inflate`**; **`inflateScale`** nulls under **`blendJoints`**; spline length behavior unchanged vs pre-inflate build.
- Hips **`ikSetup=bezier`** + **ribbon** segment, **`scaleSetup`**, squash **simple**: **`rig_frame`** log **`stretchBy:translate`**, **`ikVolumeSquash:False`**; ribbon squash on **`segmentJoints`**; parent **`segmentType=parent`** still logs block **`stretchBy`** + **`ikVolumeSquash:True`**.
- Head neck bezier: rebuild through **`rig_inflate`**; **`inflate direct parents | neckIK:bezier`** when **`squashInflateControl`** on.
- Limb bezier inflate: **`{rig}_inflateScale`** parented under matching **`segJoints_{section}[i]`**; FK + IK track seg deformation; rebuild **rig_segments** after py3 sync.
- Segment parent bezier (4 IK joints): **3** **`outFactor_*`**, **4** **`inflateFactor_*`**; tip direct joint gets **`inflateScale`**; factor attrs visible in channel box, not keyable.
- Segment **`segmentType=ribbon`** + **`ikSetup=ribbon`**, squash + **`squashInflateControl`**: seg joints keep ribbon squash after build; settings show **`squashInflate`** / **`{part}_inflate_inflateFactor_*`**; **`rig_inflate`** logs **`leave joint squash wiring`**; **4** **`inflateScale`** on directs; FK bulge with **`squashInflate > 0`**.
- Leg limb bezier: ankle (not ball) end main gets **followRoot** / **stableEnd** when **`addBall`**; rebuild **rig_segments**.
- Limb/Segment/Head bezier subs: tangent **ikBezierSub** balls/semiSpheres match main handle scale (rebuild **rig_shapes**).
- Segment bezier: **`ikSplineTwistUpEnd=y+`** default; Head neck bezier end WU still **z-** default.
- Segment **`ikEnd=tipBase`**, **`ikEndShape=cast`**: connected end cast from penultimate attach **U**; **`controlIK`** at penultimate handle pivot; compare to **`ikEnd=helper`** (last attach **U**, **`ikEndHandle`** pivot).

#### Next steps

1. **`segmentType` bezier** + `ikSetup` bezier (no squash, then with `scaleSetup`).
2. Limb / other blocks (grep `ikSetup` call sites).
3. Resume sine/wave tabled stack; mirror / puppet QC.

---

**Merge-ready for orient follow behavior** (Oct 23 Maya-verified). Clear remaining **[Before merge / PR (fix list)](#before-merge--pr-fix-list)** hygiene (head helper parity, dedupe, debug print, commit py3) before PR; sine/wave out of scope.

---

## Notes

### Patterns to reuse

- `IK.spline` return dict and segment-curve message lists.
- `ribbonIKDrivers` → skin cluster → rebuilt driver curve (`RIGFRAME.spline`).
- Spline end duplicate + `blendChainsBy` for IK follow (`followIK` / `followEnd` plugs).

### Future considerations

- Whether Bezier IK shares `ikSplineTwist*` block attrs with `spline` or needs a dedicated attr set.
- Limb/head blocks that import `IK` — grep before assuming segment-only.

---

*Footer sync: see **Quick Info** at top of this file.*
