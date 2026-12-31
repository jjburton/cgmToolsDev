# Feature: MRS Module Wiring

## Status and Overview

- **Status**: Shipped (core MRS; ongoing maintenance)
- **Last Updated**: December 29, 2026
- **Audience**: Dev / TA — design contract for block/module/puppet message graphs and build sync (not artist manual prose)
- **Purpose**: Canonical reference for how `cgmRigBlock`, `cgmRigModule`, and `cgmRigPuppet` stay linked via message attributes, DAG parenting, and cached lists. Use when debugging build regressions, mirror/controller passes, **controller pickwalk** wiring, module hierarchy bugs, or attach-point failures.

**Maintenance rule**: Update this doc whenever `puppet_utils.module_connect`, `module_utils.parentModule_set`, `module_utils.mirror_get`, `block_utils.moduleTarget_wire_from_blockParent` / `puppet_verify`, `controls_getDat` rewire behavior, `puppet_utils.controller_verify` / `controller_purge`, `module_utils.get_controllerDat`, block `controller_getDat`, `block_utils.controller_walkChain` / `controller_wireHandles`, or message attr names on `cgmRigPuppet` / `cgmRigModule` change.

**Related docs**

- [`Feature_SceneExportFlow.md`](Feature_SceneExportFlow.md) — export uses puppet/module sets (orthogonal)
- [`Feature_DynSimTool.md`](Feature_DynSimTool.md) — dyn drivers collected to puppet space groups
- [`Feature_BezierIK.md`](Feature_BezierIK.md) — Segment `ikSetup=bezier` rigNull messages (`bezierIKDriverCurve`, sub CV msgLists); **`ml_ikBlendUse`** build buffer (FK/IK IK chain vs **`ml_ikJoints`**)
- [`Feature_BlockCreateHelpers.md`](Feature_BlockCreateHelpers.md) — BlockCreate placement helpers on `mrsHelpers` (pre-block msgList; not module graph)

---

## Scope

### In scope

- Three-layer graph: **Block** (`moduleTarget`) → **Module** (`moduleParent` / `moduleChildren` / `modulePuppet`) → **Puppet** (`moduleChildren`, caches)
- Build-time wiring: `module_verify`, `puppet_verify`, `connect_module`, `gather_modules`, `moduleTarget_wire_from_blockParent`
- Query + **rewire** caches: `mModulesAll`, `mControlsAll`, `mControlsCore`, `mControlsCoreAll`
- Spatial attachment: `get_attachPoint`, `get_driverPoint`, `skeleton_connectToParent`
- Rig live/deform wiring: `rig_connect` / `rig_disconnect` (skin joints → rig joints)
- **Controller pickwalk** (Maya `controller` tags): block authoring (`controller_walkChain`, `controller_wireHandles`) and puppet rig pass (`controller_verify`, `get_controllerDat`, block `controller_getDat`)
- Dispatch pattern: `atUtils`, `atRigModule`, `atRigPuppet` on meta classes

### Out of scope

- Block **state** message wiring (`d_wiring_form`, `d_wiring_prerig`, `msgDat_check`) — brief cross-ref only; detail stays in block build docs
- Face control **attribute** wiring (`face_utils` `wiringDict`) — separate system
- Mirror **index** assignment and pairing logic inside `mirror_verify` — brief cross-ref only; still depends on control rewire (see §D). The live assigner is `puppet_utils.mirror_verify` (`puppet_utils.py:241`), which reads per-module controls via `module_utils.get_mirrorDat` -> `controls_getDat`; `builder_utils.register_mirrorIndices` and `module_utils.mirror_verifySetup` are dead (both raise).
- Legacy **zoo** MEL pickwalk (`cgm/lib/zoo/zooMel/zooPickwalk*.mel`) — not used by MRS `controller_verify`
- Artist Google Doc / shelf wording (this doc can seed that later)

---

## Entry Points and Call Graph

| Surface | Entry | Notes |
|---------|-------|-------|
| Block build | `block_utils.puppet_verify` | Non-master blocks attach module to puppet |
| Meta API | `cgmRigPuppet.connect_module` / `gather_modules` | Delegates to `puppet_utils` |
| Block parent change | `block_utils.moduleTarget_wire_from_blockParent` | Syncs block tree → module tree |
| Module hierarchy | `module_utils.parentModule_set` / `parentModule_detach` | Bidirectional `moduleParent` / `moduleChildren` |
| String dispatch | `cgmRigBlock.atRigModule('set_parentModule', …)` | `RigBlocks.py` |
| Control repair | `controls_getDat(..., rewire=True)` | Puppet + module level |
| Pickwalk rig pass | `mPuppet.atUtils('controller_verify')` | Builder puppet menu, `batch_utils` after build |
| Pickwalk reset | `mPuppet.atUtils('controller_purge')` | Deletes `mController` nodes; `controller_verify` calls this first |

```mermaid
flowchart TD
  Build[block build / state change] --> MV[module_verify]
  MV --> PV[puppet_verify]
  PV --> CM[connect_module]
  CM --> GM[gather_modules]
  BP[blockParent_set] --> MTW[moduleTarget_wire_from_blockParent]
  MTW --> PMS[parentModule_set or modulePuppet]
  Mirror[mirror_verify] --> RW[controls_get rewire=True]
  RW --> Cache[mControlsAll caches]
  CV[controller_verify] --> Purge[controller_purge]
  Purge --> CG[controls_get wire pass]
  CG --> GCD[get_controllerDat per module]
  GCD --> Wire[parent_set controller graph]
```

### Key files

| File | Responsibility |
|------|----------------|
| [`cgm/core/mrs/lib/puppet_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/puppet_utils.py) | Puppet↔module connect, module enumeration, puppet control aggregation, `controller_verify`, `rig_connectAll` |
| [`cgm/core/cgm_Meta.py`](../../cgmToolsPy3/cgm/core/cgm_Meta.py) | `controller_get`, `cgmController.parent_set`, `purge` |
| [`cgm/core/mrs/blocks/organic/limb.py`](../../cgmToolsPy3/cgm/core/mrs/blocks/organic/limb.py) | Example `controller_getDat`, `d_controlDat_links` |
| [`cgm/core/mrs/lib/module_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/module_utils.py) | Module hierarchy, attach/driver points, module control rewire, rig connect per module |
| [`cgm/core/mrs/lib/block_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/block_utils.py) | `puppet_verify`, `module_verify`, `moduleTarget_wire_from_blockParent`, `controller_walkChain`, `controller_wireHandles` |
| [`cgm/core/mrs/RigBlocks.py`](../../cgmToolsPy3/cgm/core/mrs/RigBlocks.py) | `cgmRigPuppet`, `cgmRigModule` meta classes, `atUtils` / `atRigModule` dispatch |
| [`cgm/core/mrs/lib/general_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/general_utils.py) | `get_puppet_heirarchy_context` (hierarchical module order) |
| [`cgm/core/mrs/lib/shared_dat.py`](../../cgmToolsPy3/cgm/core/mrs/lib/shared_dat.py) | `_l_controlOrder`, block wiring UI keys |

---

## Core Concepts

### Three meta layers

MRS maintains **two parallel hierarchies** that must stay aligned:

1. **Block tree** — `blockParent` on `cgmRigBlock` (authoring / build order)
2. **Module tree** — `moduleParent` / `moduleChildren` on `cgmRigModule` (runtime part graph)

Each non-master block owns a **`moduleTarget`** (`cgmRigModule`). All modules roll up to a single **`cgmRigPuppet`** (the master block's `moduleTarget`).

```mermaid
flowchart TB
  subgraph blockLayer [Block layer]
    RB[cgmRigBlock]
    BP[blockParent]
  end
  subgraph moduleLayer [Module layer]
    RM[cgmRigModule]
    MP[moduleParent]
    MC[moduleChildren]
  end
  subgraph puppetLayer [Puppet layer]
    RP[cgmRigPuppet]
    MCH[moduleChildren]
    MA[mModulesAll cache]
  end
  RB -->|moduleTarget| RM
  BP -->|moduleTarget_wire_from_blockParent| MP
  RP -->|module_connect| RM
  RM -->|modulePuppet| RP
  MCH --> RM
  MP --> MC
```

**Sync point**: when `blockParent_set` runs, it calls `moduleTarget_wire_from_blockParent` so the module tree reflects the block tree.

### Message attribute contract

| Object | Attribute | Direction | Role |
|--------|-----------|-----------|------|
| `cgmRigBlock` | `moduleTarget` | block → module | Built module instance |
| `cgmRigModule` | `rigBlock` | module → block | Source block |
| `cgmRigModule` | `modulePuppet` | module → puppet | Owning puppet |
| `cgmRigModule` | `moduleParent` | module → module | Parent part |
| `cgmRigModule` | `moduleChildren` | module → module[] | Child parts |
| `cgmRigPuppet` | `moduleChildren` | puppet → module[] | Top-level modules only |
| `cgmRigPuppet` | `mModulesAll` | cache | Flat module list (`rewire=True` rebuilds) |
| `cgmRigModule` | `mControlsAll`, `mControlsCore` | cache | Per-module control lists |
| `cgmRigPuppet` | `mControlsAll`, `mControlsCoreAll` | cache | Aggregated control lists |

### Manual list maintenance invariant

`moduleChildren` on puppet and modules is updated by **explicit append/remove** (`__setMessageAttr__`, list reassignment) — not only `connectChildNode`. This is intentional: simple message attrs stay predictable and list order is controlled by the utils.

Always use **`parentModule_set`** / **`parentModule_detach`** for module-to-module links; do not set `moduleParent` alone without updating the parent's `moduleChildren`.

### Block state wiring (related, separate)

Per-block-type **`d_wiring_{state}`** dicts (e.g. `d_wiring_form`, `d_wiring_prerig`) declare which message links must exist for `is_form`, `is_prerig`, etc. Resolved via `block_utils.get_stateLinks` and checked by `msgDat_check`. This is **block null wiring**, not the module part graph — do not conflate the two when debugging.

---

## Normative Wiring Sequences

### A. Build attach (non-master block)

Inside `puppet_verify` (`block_utils.py`):

1. **`module_verify`** — create or find `moduleTarget` on the block
2. **Resolve puppet** — from existing `modulePuppet`, or walk block parents to master `moduleTarget`, or create new puppet
3. **`connect_module(mi_module)`** — append to puppet `moduleChildren`, set `modulePuppet`, parent module DAG under `masterNull.partsGroup`
4. **`gather_modules()`** — iterate all modules and re-run `module_connect` on each

`module_connect` (`puppet_utils.py`) in order:

- Append module to puppet `moduleChildren` if not present
- Set `mModule.modulePuppet = self.mNode`
- Set `mModule.parent = self.masterNull.partsGroup.mNode`

### B. Block parent → module parent sync

`moduleTarget_wire_from_blockParent` runs from `blockParent_set` whenever block parenting changes:

| Block parent | Module action |
|--------------|---------------|
| Master block | `modulePuppet = parentModuleTarget` (top-level under puppet) |
| Non-master block | `set_parentModule(parentModuleTarget)` |
| No block parent | `parentModule_detach`, then `modulePuppet = puppet_get(self)` |

`parentModule_set` (`module_utils.py`) maintains bidirectional links:

1. Remove self from old parent's `moduleChildren` (if any)
2. Append self to new parent's `moduleChildren`
3. Set `moduleParent` message on self
4. Copy new parent's DAG parent: `self.parent = mModuleParent.parent`

```mermaid
sequenceDiagram
  participant Block as cgmRigBlock
  participant BU as block_utils
  participant Mod as cgmRigModule
  participant MU as module_utils

  Block->>BU: blockParent_set
  BU->>BU: moduleTarget_wire_from_blockParent
  BU->>Mod: parentModule_detach
  alt parent is master
    BU->>Mod: modulePuppet = parentModuleTarget
  else parent is part block
    BU->>MU: set_parentModule(parentModuleTarget)
    MU->>Mod: update moduleParent + moduleChildren both ways
  end
```

### C. Module enumeration

| Function | Behavior |
|----------|----------|
| `modules_get(rewire=False)` | Start from puppet `moduleChildren`; recursively extend via `get_allModuleChildren` → `moduleChildren_get` (BFS deque) |
| `modules_getHeirarchal(rewire=True)` | Ordered list via `get_puppet_heirarchy_context` |
| `rewire=True` | Writes `mModulesAll` on puppet |

**Referenced assets**: all rewire paths skip writes when `isReferenced()` is true.

### D. Control discovery and rewire

Two-level aggregation:

**Module** — `controls_getDat(..., rewire=True)` in `module_utils.py`:

1. Walk `d_controlLinks` keys against `rigNull` message/msgList plugs (merge block-module overrides from `d_controlDat_links`)
2. Second pass: reconcile against `rigNull.moduleSet` members; tag via `cgmControlDat` / `cgmTypeModifier`
3. On rewire: purge/rebuild `moduleSet`, repair broken `rigNull` parent links on controls, write `mControlsAll` and `mControlsCore`

**Rewire drops unreachable controls**: the purge in item 3 runs on the `keys=''` path (module `controls_get` at `module_utils.py:1066`, called from puppet `controls_get` at `puppet_utils.py:1675`). `moduleSet` is rebuilt only from controls found by plug name (`d_controlLinks` + block `d_controlDat_links`) or tagged `cgmControlDat`. Controls reachable only through `moduleSet` are dropped. The rescue at `module_utils.py:996` re-adds leftover `moduleSet` members only when `keys is None` and there is no `ignore`. `get_mirrorDat` takes that path, but `mirror_verify`'s pre-pass (`puppet_utils.py:252`) has already purged them by then. Result: `mirror_verify` never indexes those controls, and their `mirrorIndex` is never assigned.

**Puppet** — `controls_get(..., rewire=True)` in `puppet_utils.py`:

1. Collect puppet-level controls via puppet `d_controlLinks` (`root`, `settings`, `motionHandle`, etc.)
2. Extend with each module's `atUtils('controls_get', rewire=rewire)`
3. On rewire: repair broken `cgmOwner` links, write `mControlsAll` and `mControlsCoreAll`

**Control category maps**: puppet `d_controlLinks` adds puppet-only keys (`root` → `masterControl`, `cog`, …). Module `d_controlLinks` follows `BLOCKSHARE._l_controlOrder` (`fk`, `ik`, `direct`, …). Block modules may extend via `d_controlDat_links`.

**Downstream consumers**: `mirror_verify` calls `controls_get(..., rewire=True)` before pairing; that is a purge-and-rebuild (see the rewire note above), not a cache refresh. `controller_verify` calls `controls_get(..., rewire=False)` as a wire pass after purge — stale module control lists still break pickwalk; run `controls_get(..., rewire=True)` when controls are missing from lanes.

### E. Spatial attachment (rig build)

Used when a child module must attach to its parent's skeleton or controls:

| Function | Returns | Notes |
|----------|---------|-------|
| `get_attachPoint(mode)` | Parent skeleton joint | Reads parent `moduleJoints` or `rigJoints` (head/end special case); modes: `end`, `base`, `closest`, `index` |
| `get_driverPoint(mode)` | Constraint driver transform | Often `masterGroup` or `dynParentGroup` off rig joint; root modules get puppet `masterControl`; default mode from block `attachPoint` enum |
| `skeleton_connectToParent` | — | Parents first `moduleJoint` under resolved attach joint; block-parent aware |

#### Dyn-parent defaults: limb and segment root

Applies to the limb and segment `rigRoot` (`rig_cleanUp` in `limb.py` and `segment.py`). Limb confirmed in Maya (2026-12-29, fd4df54). Segment confirmed in Maya (2026-12-31, 4e7d5f1).

| Case | `follow` / `orientTo` (or `space`, per `root_dynParentMode`) | `scaleSpace` (only when `root_dynParentScaleMode=space`) |
|------|------|------|
| `scaleSetup` on, not a limb digit | The block's own `attachDriver` (`{partName}_rootDriver`) | Nearest parent cog; none = `{partName}_rootDriver` |
| `scaleSetup` on, segment with `parentToDriver` on | Same as above | `{partName}_rootDriver`, cog or not |
| `scaleSetup` off, or limb digit | Unchanged | Limb: `puppet`, except digits. Segment: not set |

- The parent cog is found by node (`md_dynTargetsParent['cog']`, set in `get_dynParentTargetsDat`), not by enum index or label.
- Parent option lists are unchanged.
- Head and handle differ: attachPoint driver, `scaleSpace` = `puppet`.
- Call: `scaleSetup_dynParentDefaultIndex(..., mTarget=, attrs=)` in `builder_utils.py`.
- Build log: `|rig_cleanUp| >> Root default | <attr>: <value>`.

### F. Rig connect (deform layer)

Separate from message wiring — connects **skin joints to rig joints** for live deformation:

| Module type | Constraints |
|-------------|-------------|
| Face modules | `parentConstraint` (rig → skin) |
| Body/limb | `pointConstraint` + `orientConstraint` + `scaleConstraint` |

- **`rig_connect`** / **`rig_disconnect`** — per module
- **`rig_connectAll`** on puppet — walks `[self] + modules_get(self)` and calls each `rig_connect` or `rig_disconnect`

Puppet-level **`rig_connect`** (master) connects `rootJoint` to `rootMotionHandle` via `RIGCONSTRAINT.driven_connect`.

---

## Controller pickwalk (Maya tags)

MRS **rig pickwalking** is Maya **`controller` tag** navigation (arrow-key walk in the viewport with controller prepopulate enabled). It is **not** zoo/MEL `zooPickwalk`. The walk graph lives on **`controller` nodes** linked from controls via **`mController`**, not on control DAG parenting.

### Concepts

| Piece | Role |
|-------|------|
| Control transform | Animatable rig control (`cgmControl`) |
| `mController` message | Control → its `controller` network node |
| `controller_get` | Creates `mc.controller` on the control if missing; stores `mController` (`cgm_Meta.py`) |
| `cgmController.parent_set` | Connects child controller to parent via `parent` plug or `children[i]` **message** (`msgConnect=True`) |
| `cycleWalkSibling`, `prepopulate`, `parentprepopulate` | Set on controllers during verify / walk helpers |

**Maya version**: helpers no-op or warn when `cgmGEN.__mayaVersion__ < 2018`.

### Two pipelines (do not conflate)

```mermaid
flowchart LR
  subgraph authoring [Block authoring states]
    BW[controller_wireHandles]
    WC[controller_walkChain]
    BW --> CtrlNodes[Controller nodes on handles/lofts]
    WC --> CtrlNodes
  end
  subgraph rig [Rig puppet pass]
    Purge[controller_purge]
    CG[controls_get wire pass]
    GCD[get_controllerDat per module]
    CV[controller_verify]
    Purge --> CG --> GCD --> CV
  end
  authoring --> rig
```

| Pipeline | When | Entry | Purpose |
|----------|------|-------|---------|
| **Authoring** | define / form / prerig on blocks | `block_utils.controller_walkChain`, `controller_wireHandles` (via `self.UTILS` or `atUtils`) | Walk **handles** while building; append controller nodes to block `{state}Stuff` lists |
| **Rig** | After rig build (explicit) | `mPuppet.atUtils('controller_verify')` — Builder puppet menu, `batch_utils` | Rebuild full puppet walk graph from **rig controls** and **module hierarchy** |

Authoring examples: `limb.py`, `head.py`, `segment.py`, `eye.py`, `muzzle.py`, `handle.py`. **`controller_verify` is not run automatically on every block state change** — agents must not assume authoring chains replace the rig pass.

### Data: ordered lanes (tags)

`controller_verify` iterates a **fixed tag list** per module (`puppet_utils.py`):

`root`, `settings`, `fk`, `fkReverse`, `ik`, `segmentHandles`, `direct`, `face`

For each tag, controls are processed **in list order** — that order is the pickwalk chain for that lane.

**Source of lane lists** (`module_utils.get_controllerDat`):

1. **Preferred:** block Python module **`controller_getDat(mModule)`** when the block module defines it (reloads block module on call).
2. **Fallback:** `get_mirrorDat(..., rewire=False)` → `md_controls` from `controls_getDat` when no `controller_getDat`.

**Discovery vs pickwalk order**

| Mechanism | Keys / order | Used for |
|-----------|--------------|----------|
| `controls_getDat` | `d_controlLinks` + `BLOCKSHARE._l_controlOrder` (`shared_dat._l_controlOrder`: `pivot`, `segmentHandle`, `spacePivot`, …) | Control caches, mirror lists, fallback controller data |
| `controller_getDat` | Per-block ordered dict per lane | **Authoritative pickwalk order** for `controller_verify` |
| `d_controlDat_links` on block module | Overrides `d_controlLinks` message names (e.g. limb `fk` / `ik` lists) | Control discovery; should stay consistent with `controller_getDat` |

**Limb FK lane:** `limb.controller_getDat` / `d_controlDat_links['fk']` must include **`fkJoints`** (rig registers FK on that msgList). Segment blocks use **`controlsFK`**; do not drop **`fkJoints`** when editing bezier pickwalk on limb.

**Naming drift:** verify uses lane key **`segmentHandles`**; shared control order uses **`segmentHandle`**. Both should resolve the same `rigNull` plugs (`handleJoints`, `controlSegMidIK`, etc.) — do not rename one without checking the other.

### Bezier pickwalk guard rails

Bezier work must **not** bypass the FK/IK lane system. Use this split on every change:

| Phase | May write `rigNull`? | Responsibility |
|-------|----------------------|----------------|
| **`rig_shapes` / `rig_controls` closeout** | **Yes** | Create subs, `MODULECONTROL.register`, connect per-main **`bezierIKSubs`**, build **aggregate** pickwalk msgLists |
| **`controller_getDat`** | **No** | Read plugs + read-only merge helpers only; return lane dict for **`controller_verify`** |
| **`bezier_ik_ensure_aggregate_ik_msglist`** | Yes (repair) | Tooling / Script Editor only — **never** call from **`controller_getDat`** or **`controller_verify`** |

**Aggregate msgLists (build writes, verify reads)**

| Block / mode | Build (typical) | Verify lane |
|--------------|-----------------|-------------|
| Limb `segmentType=bezier` (roll) | `controlsSegmentBezier` via `_limb_bezier_connect_control_msglists` | **`segmentHandles`** — `controller_getDat_limb_segment_handles_lane` |
| Segment `ikSetup=bezier` (module IK) | `controlsIK` via `bezier_ik_rig_controls_build_controls_ik` | **`ik`** (`checkList` + `controlsIK`); **`segmentHandles`** merges `handleJoints` + `controlsIK` |
| Segment `segmentType=bezier` (deform CVs) | `controlsSegmentBezier` via `bezier_ik_rig_controls_build_controls_segment_bezier` | **`segmentHandles`** — `controller_getDat_segment_handles_lane` (also merges `controlsIK` when present) |
| Head `neckIK=bezier` | `controlsNeckBezier` via `bezier_ik_rig_controls_build_controls_ik` | **`ik`** — `d_controlDat_links` includes **`controlsNeckBezier`** |

Do **not** duplicate the same bezier chain on both **`ik`** and **`segmentHandles`** unless that was true on **main**; do **not** drop legacy lane plugs when adding bezier (see limb FK below).

**Mirror discovery registration (normative)**: every aggregate msgList that holds registered controls must also be listed in `d_controlLinks` or the block's `d_controlDat_links`. `MODULECONTROL.register` plus `moduleSet` membership is not enough, because the rewire in §D rebuilds `moduleSet` from those keys.

- **Limb**: `d_controlDat_links['segmentHandle']` lists **`controlsSegmentBezier`** (it already holds the bezier mains and subs; there is no separate `bezierIKSubControls` entry to add).
- **Segment**: the bezier aggregate is **`controlsIK`**, already in `d_controlDat_links['ik']`. Do not also list it under `segmentHandle`.
- **Override rule**: a block's `d_controlDat_links[key]` **replaces** the default `d_controlLinks[key]` (`dict.update`, `module_utils.py` ~902-905). A block overriding a key must re-list every default it still needs; limb's `segmentHandle` keeps `handleJoints` and `controlSegMidIK` for this reason.
- **`controlsAll`** is written at build but is not a mirror discovery source.
- **Open question (not a fix)**: `controls_getDat` builds `ml_core` (`module_utils.py` ~977) from key `segmentHandles` (with `s`), while the order key is `segmentHandle`. Segment-handle controls are therefore not in `mControlsCore`. Confirm whether that is intended before changing either key.
- **Verified in Maya 2026-12-01** (existing rig: Reload Dependencies + mirror verify, no rebuild): bezier segment controls (mains and subs) get mirror indices with the limb `segmentHandle` link above.
- **Bezier sub `mirrorAxis` (contract)**: sub controls register with the same `mirrorAxis` as their main (they are `doCreateAt` children of it, same frame), `translateX,rotateY,rotateZ` on every side, Centre included. One local `str_mirrorAxis` per site feeds both registrations. Needs a rig rebuild to change.
  - Limb (`_limb_rig_controls_bezier_segment`): confirmed in Maya 2026-12-23.
  - Segment, neck and Centre bezier subs: Josh confirmed in Maya 2026-12-23 that all mirror correctly (8948de2). Which segment configurations (and so which of `rig_controls`, `rig_controls_bezier_segment_handles`, `rig_controls_bezier_segment_parent_hips_chain`) and which sides were tested were not individually stated.

**Limb FK (orthogonal to bezier)** — `d_controlDat_links['fk']` and **`controller_getDat`** must list **`fkJoints`**. Limb **`rig_controls`** registers FK on **`fkJoints`**, not **`controlsFK`** (segment pattern). Removing **`fkJoints`** breaks FK pickwalk while bezier lanes still look fine.

**Per-anchor pickwalk order (normative)** — implemented in **`bezier_ik_pickwalk_append_main_index`** (`bezier_ik_block_utils.py`):

- **Base:** main → forward subs  
- **Mid:** back subs → main → forward subs  
- **End:** back subs → main  

**Subs source of truth when building lists**

1. Prefer **`md_subs_by_slot`** / section **`bezierIKSubs_*_{section}`** from **`rig_shapes`** (full back+forward on mids).  
2. **`bezier_ik_subs_for_main_pickwalk`** / limb **`_limb_bezier_section_pickwalk_one_section`** — slot first, then merge **`bezierIKSubs`** on the main if needed.  
3. **Do not** prefer **`mMain.bezierIKSubs`** alone — it is **overwritten per roll section** on shared joints (`shared_end` / `shared_start`); slot data stays complete.  
4. **`bezier_ik_connect_main_sub_msglists_for_mains`** must **merge** into existing **`bezierIKSubs`** on the main, not replace, so shared joints accumulate back + forward across sections.

**Agents / PR checklist (bezier + pickwalk)**

- [ ] No **`bezier_ik_ensure_*`** or **`_limb_bezier_connect_*`** inside **`controller_getDat`**  
- [ ] Limb **`fkJoints`** still in **`d_controlDat_links['fk']`**  
- [ ] New bezier controls wired at **build** to the correct aggregate plug (table above)  
- [ ] Pickwalk list built with **`bezier_ik_pickwalk_append_main_index`** (or limb section helper that calls it)  
- [ ] After merge, spot-check a **mid** main: **`controlsSegmentBezier`** / **`controlsIK`** contains back → main → forward  
- [ ] Re-run **`controller_verify`** on a test puppet; FK and bezier **`segmentHandles`** / **`ik`** lanes

### `controller_verify` algorithm (normative)

Implementation: [`puppet_utils.controller_verify`](../../cgmToolsPy3/cgm/core/mrs/lib/puppet_utils.py).

1. **Referenced puppet** → return (no writes).
2. **`controller_purge`** — for each module, delete `mController` nodes for controls in `get_mirrorDat` lists.
3. **`controls_get(self, True, rewire=False)`** — wire pass on puppet controls.
4. **Collect** `md_moduleController[mModule] = mModule.atUtils('get_controllerDat')` for all modules in **`modules_getHeirarchal`** order.
5. For each module, each **tag**, each control at index **`ii`** in that tag’s list:
   - **`get_tag(mObj)`** — `controller_get(mObj, verify=True)`; set `cycleWalkSibling`, `prepopulate`, `parentprepopulate`.
   - Skip further wiring if this controller was already processed in `ml_all` (duplicate slot).
   - **First in lane (`ii == 0`)** — parent to module parent’s **same tag** at index from block **`attachPoint`**: `start`→0, `end`→-1, `index`→`attachIndex`. If parent has no entries for that tag, use parent **`root[0]`**. If no `moduleParent`, use this module’s **`root[0]`** from the current pass (`md_tmp`) when available.
   - **Children** (controllers that receive `parent_set` from this control):
     - Not last in lane: next control in the list; if it has **`mirrorControl`**, mirror is an extra child.
     - **Last in lane:** for each **`moduleChildren`** module, append **first control** in that child’s **same tag** lane (cross-module continuation).
   - For each child controller: **`parent_set(mController, msgConnect=_msg)`** where `_msg` is `True` when child index `iii > 0` or module block type is **`eye`**, **`muzzle`**, or **`brow`** (lateral / sibling branches).

**`parent_set` contract** (`cgm_Meta.cgmController`):

- `msgConnect=False` → connect child’s **`parent`** to `parent.children[idx]`.
- `msgConnect=True` → connect child’s **`msg`** to `parent.children[idx]` (sibling-style branch).

**Cross-module example (FK lane):**

```text
Spine module FK: [chest, mid, hip]     Limb module FK: [clav, shoulder, elbow, ...]
                      |                                      ^
                      +--- last in spine FK lane ------------+
                      (moduleChildren link: limb FK[0] parented under spine FK[-1])
```

### Authoring helpers (normative)

**`controller_walkChain(block, ml_chain, state)`** (`block_utils.py`):

- Ensures each handle has a controller; first handle → **`controller_get(block)`** with `msgConnect=True`; each next → previous handle’s controller with `msgConnect=False`.
- Sets prepopulate flags; appends controllers to block **`{state}Stuff`**.

**`controller_wireHandles(block, ml_handles, state)`**:

- For each handle: optional **`loftCurve`** controller, then handle controller; sets prepopulate flags and may connect **`visibilityMode`** to block **`visProximityMode`**.
- **Parent chain wiring is commented out** in the active function body — only flags + `*Stuff` registration. **Rig `controller_verify` is still required** for production pickwalk on built controls.

### Prerequisites and ordering

- Module tree must match block tree (`moduleTarget_wire_from_blockParent`, `gather_modules`) before verify, or first-in-lane links attach to the wrong parent module.
- Healthy control membership: `controls_get(..., rewire=True)` when caches or `rigNull` links are stale (see §D).
- After editing **`controller_getDat`** message order or **`controller_verify`** tag list, re-run **`controller_verify`** on a non-referenced puppet.

---

## Dispatch API

Meta classes route string calls to lib utils:

| Caller | Method | Resolves to |
|--------|--------|-------------|
| `cgmRigPuppet` | `atUtils(func, …)` | `puppet_utils.{func}(self, …)` |
| `cgmRigModule` | `atUtils(func, …)` | `module_utils.{func}(self, …)` |
| `cgmRigBlock` | `atRigModule(func, …)` | `block.moduleTarget.atUtils(func, …)` |
| `cgmRigBlock` (master) | `atRigPuppet(func, …)` | `block.moduleTarget.atUtils(func, …)` |
| `cgmRigBlock` (non-master) | `atRigPuppet(func, …)` | `block.moduleTarget.modulePuppet.atUtils(func, …)` |

Convenience wrappers on `cgmRigPuppet`: `connect_module`, `get_modules`, `gather_modules` → direct `PUPPETUTILS` calls.

---

## Common Rig Patterns

### Pattern: Master + two part blocks

| Item | Value |
|------|-------|
| **Setup** | Master block + spine block + limb block; limb `blockParent` = spine |
| **Expected** | Master `moduleTarget` = puppet; spine and limb modules in puppet `moduleChildren`; limb `moduleParent` = spine module |
| **DAG** | All module transforms under `masterNull.partsGroup` |
| **Verify** | `puppet.atUtils('modules_get', rewire=True)` returns 2+ modules |

### Pattern: Reparent block in form state

| Item | Value |
|------|-------|
| **Setup** | Change limb `blockParent` from spine to master |
| **Expected** | `moduleTarget_wire_from_blockParent` detaches old parent, sets `modulePuppet` or new `moduleParent` |
| **Regression** | `get_driverPoint` / `get_attachPoint` must resolve against new parent |

### Pattern: Mirror verify after rig build

| Item | Value |
|------|-------|
| **Setup** | Built bilateral limbs with mirror blocks |
| **Expected** | `mirror_verify` runs `controls_get(..., rewire=True)` then pairs controls by tag/name |
| **Failure** | Controls missing from the mirror pass: the §D rewire purge drops controls not found by plug name. Fix by listing the aggregate plug in `d_controlDat_links`. |

### Pattern: Controller verify after rig build

| Item | Value |
|------|-------|
| **Setup** | Fully built puppet (limb/spine/face modules rigged) |
| **Expected** | `mPuppet.atUtils('controller_verify')` completes; each anim control has `mController`; controller `parent` / `children` graph matches module order and `controller_getDat` lanes |
| **Prereq** | Non-referenced asset; module tree synced; run `controls_get(..., rewire=True)` if controls were added or `rigNull` links repaired |
| **Failure** | Walk stops at module boundary → check last-in-lane + `moduleChildren` link; wrong parent on FK[0] → check `attachPoint` / parent module same tag |

### Pattern: Module mirror lookup (`mirror_get`)

| Item | Value |
|------|-------|
| **Setup** | Puppet with multiple same-name modules on one side (e.g. `L_coat_segment_part` and `L_FRNT_coat_segment_part`) |
| **Expected** | `module_utils.mirror_get` resolves the opposite-side module with flipped `cgmDirection` **and** matching CGM name tags (`cgmPosition`, `cgmPositionModifier`, `cgmDirectionModifier`); absent tags compare as `False` |
| **Contract** | Same tag-matching contract as control pairing in `mirror_verify` — do not match only on `cgmName` + `moduleType` + direction when modifiers differ |
| **Failure** | Ambiguous match → `"Shouldn't have found more than one mirror module!"`; animate context may fail downstream if uncaught |

### Pattern: Referenced rig asset

| Item | Value |
|------|-------|
| **Setup** | Puppet/module from referenced file |
| **Expected** | Query functions work; `rewire=True` is no-op (no message writes) |
| **Contract** | Do not expect rewire to repair referenced assets in-place |

---

## Anti-Patterns and Failure Modes

| Anti-pattern | Symptom | Contract |
|--------------|---------|----------|
| Aggregate msgList with registered controls not listed in `d_controlLinks` / `d_controlDat_links` | Mirror pass misses those controls (§D rewire purge drops them) | List the plug in `d_controlDat_links`; keep `rewire=True` on non-referenced assets for stale `mModulesAll` / `mControlsAll` caches (UI) |
| Block parent changed but module tree stale | Wrong attach parent / driver | `blockParent_set` must call `moduleTarget_wire_from_blockParent` |
| Only set `moduleParent` without updating parent's `moduleChildren` | Orphan or duplicate in hierarchy | Always use `parentModule_set` / `parentModule_detach` |
| Iterate+mutate same list in module children walk | Infinite loop / "Max count reached" | Use BFS deque in `moduleChildren_get` (do not regress) |
| Confuse block wiring with module wiring | `is_prerig` fails vs module not on puppet | Block `d_wiring_*` = state null links; module wiring = part graph |
| Rewire on referenced puppet | Unexpected message writes | `rewire` skips when `isReferenced()` |
| Manual `mc.parent` on module without message sync | DAG and module graph diverge | Use utils; `parentModule_set` copies DAG parent from module parent |
| Reordered `controller_getDat` or dropped `rigNull` keys | Walk skips IK/FK segments or jumps wrong | Restore lane order; re-run `controller_verify` |
| Changed `controller_verify` tag loop without updating all `controller_getDat` | Empty lanes / orphaned controllers | Keep tag keys aligned across block modules |
| Wired control DAG instead of controller graph | Maya pickWalk ignores hierarchy | Use `parent_set` on `mController` nodes |
| Ran `controller_verify` on referenced puppet | No-op purge/rewire | Edit source file or duplicate puppet |
| Patched zoo pickwalk instead of Maya controllers | No change in MRS rig behavior | Use `controller_verify` / `controller_getDat` |
| Edited `controls_getDat` / `d_controlDat_links` only | Controls discovered but walk order unchanged | Edit **`controller_getDat`** for pickwalk order |
| Bezier repair / connect inside **`controller_getDat`** | FK OK, bezier or shared-joint walk wrong; scene msgLists mutate on verify | Build-time msgLists only; verify uses read-only merge helpers |
| Dropped **`fkJoints`** from limb **`d_controlDat_links['fk']`** for “cleanup” | FK pickwalk dead (group/shape default); bezier seems fine | Keep **`fkJoints`**; segment uses **`controlsFK`**, limb does not |
| Pickwalk uses **`bezierIKSubs` on main** before slot dict | Mid **forward** missing on limb roll | **`bezier_ik_subs_for_main_pickwalk`** / slot-first in limb section pickwalk |
| **`bezierIKSubs` connect overwrites** on shared roll joint | Back or forward lost on elbow-style shared main | Merge in **`bezier_ik_connect_main_sub_msglists_for_mains`** |
| Segment verify merges wrong aggregate (e.g. limb plug on segment block) | Deform bezier walk wrong | Segment **`segmentHandles`**: **`controlsIK`** + **`controlsSegmentBezier`** via **`controller_getDat_segment_handles_lane`** |

---

## Verification Checklist (dev)

Run in Maya after wiring changes:

1. **Master + child blocks** — build spine → limb; verify `modulePuppet`, `moduleParent`, puppet `moduleChildren`, DAG under `partsGroup`
2. **Reparent block** — change `blockParent`; verify `moduleTarget_wire_from_blockParent` updates module tree and attach points
3. **Module cache** — `puppet.atUtils('modules_get', rewire=True)`; `mModulesAll` count matches scene modules
4. **Control rewire** — `mirror_verify` or `controls_get(..., rewire=True)`; no broken `rigNull` / `cgmOwner` links in log
5. **Rig connect** — `rig_connectAll(mode='connect')` constrains skin joints; `rig_disconnect` clears constraints
6. **Referenced asset** — confirm rewire does not write messages; queries still return expected lists
7. **Controller pickwalk** — `mPuppet.atUtils('controller_verify')` on non-referenced rig; spot-check `mController` on FK/IK controls and cross-module last-in-lane links
8. **Lane data** — `mModule.atUtils('get_controllerDat', report=True)` vs expected `rigNull` messages; grep block module for `controller_getDat` after agent edits
9. **Authoring vs rig** — if form handles walk but rig controls do not, run rig verify; do not only fix `controller_walkChain`

---

## Related Documentation

- **[Feature_SceneExportFlow.md](Feature_SceneExportFlow.md)** — export bake/prep uses puppet/module qss sets (orthogonal)
- **[Feature_DynSimTool.md](Feature_DynSimTool.md)** — dyn drivers collected to puppet `worldSpaceObjects` / `puppetSpaceObjects` groups
- **[Guides/NewFeature_Guide.md](../Guides/NewFeature_Guide.md)** — feature doc conventions

### Code references (py3)

- [`cgm/core/mrs/lib/puppet_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/puppet_utils.py) — `module_connect`, `modules_get`, `controls_get`, `controller_verify`, `controller_purge`
- [`cgm/core/mrs/lib/module_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/module_utils.py) — `parentModule_set`, `controls_getDat`, `get_controllerDat`, `get_attachPoint`, `rig_connect`
- [`cgm/core/mrs/lib/block_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/block_utils.py) — `puppet_verify`, `moduleTarget_wire_from_blockParent`, `controller_walkChain`, `controller_wireHandles`
- [`cgm/core/cgm_Meta.py`](../../cgmToolsPy3/cgm/core/cgm_Meta.py) — `controller_get`, `cgmController.parent_set`
- [`cgm/core/mrs/blocks/organic/limb.py`](../../cgmToolsPy3/cgm/core/mrs/blocks/organic/limb.py) — `controller_getDat`, `d_controlDat_links`
- [`cgm/core/mrs/RigBlocks.py`](../../cgmToolsPy3/cgm/core/mrs/RigBlocks.py) — `cgmRigPuppet`, `cgmRigModule`, dispatch methods

---

## Limb segment mid IK (`segmentMidIKSetup`)

Limb **roll** segments (per `numRoll` / `md_roll` index) can expose a mid IK control **`controlSegMidIK_{rollIndex}`**. Spine/neck mids on **Segment** / **Head** still use **`ikMidSetup`** + prerig **`ikMidHelpers`** and **`RIGFRAME.segment_mid`** (full handle chain). **Limb only** uses **`segmentMidIKSetup`** and **`RIGFRAME.limb_segment_mid`** (localized to that roll’s segment handles).

### Block attrs (Limb)

| Attr | Role |
|------|------|
| **`segmentMidIKControl`** | When on (and roll joint count allows): create mid control + **`segmentMidHandles_*`**, shapes, aim on helpers; **always** insert mid into roll segment ribbon **`influences`** when the control exists. |
| **`segmentMidIKSetup`** | How the mid **follows** along the segment span. **`none`** = no extra follow rig (mid still affects segment deformation via influences + aim on seg mid handles). |
| **`segmentEndHandleUp`** | Last roll-segment **`back_aimer`** aim **`worldUpObject`**: **`stableUp`** (default, **`stableEnd`** upObj) \| **`last`** (previous **`handleJoints`** main). Bezier end-main + legacy ribbon/curve last-handle paths. |

**`segmentMidIKSetup`** enum: `none` | `ribbon` | `ribbonLive` | `prntConstraint` | `linearTrack` | `cubicTrack`. Default **`ribbon`** (legacy per-segment mid `IK.ribbon`).

**`segmentEndHandleUp`** enum: `stableUp` | `last`. Default **`stableUp`**.

### Follow modes (`limb_segment_mid`)

| Mode | Behavior |
|------|----------|
| **`none`** | Skip **`limb_segment_mid`**; mid remains in **`ml_influences`** and aim constraints on **`segmentMidHandles_*`**. |
| **`ribbon`** | Per-segment `IK.ribbon` on joint list start + mid + end; **`influences`** = **`ml_segHandles`** (seg duplicate handles). |
| **`ribbonLive`** | Same as ribbon but **`liveSurface=True`**, **`extendEnds=True`**, **`sectionSpans`** from **`d_squashStretchIK`** (default **2**). Live loft drivers = **seg end handles only** (mid rides via **`jointList`**, not live influence rails). |
| **`prntConstraint`** | **`mainDriver`** on mid + parentConstraint to **`ml_segHandles`**. |
| **`linearTrack`** / **`cubicTrack`** | **`CORERIG.create_at`** track through ordered **`ml_handleJoints[i:i+2]`** (segment boundary handles, no mid controls); **`BLOCKSHAPES.attachToCurve`** on mid **`masterGroup`** with **`param`** (segment prerig pattern). |

Parent mid **`masterGroup`** to **`mRoot`** only for **`ribbon`** / **`ribbonLive`**; track modes keep **`rig_controls`** parent (blend at roll index).

### Bezier limb: mid drivers (`_limb_rig_segments_bezier_section_mid`)

`limb.py`, `b00a75a` on `jburton/Fall26`. Ribbon build confirmed in Maya 2026-12-22; posing, rest position and `ribbonLive` not confirmed.

Each roll section has two span drivers: the start main's forward tangent sub and the end main's back tangent sub (the main is the fallback when a sub is missing). Subs are transforms with curve shapes; mains are joints.

| Mode | What the drivers feed |
|------|-----------------------|
| **`ribbon`** / **`ribbonLive`** | `IK.ribbon` needs joints for **`jointList`** and skin **`influences`**, so `ml_segHandles` is one joint per driver: a hidden child **`<sub>_midRibbonDriver`** (message **`midRibbonDriver`** on the sub), or the main itself in the fallback case. The squash `scaleConstraint` on mid `masterGroup` still uses the drivers. |
| **`linearTrack`** / **`cubicTrack`** | The drivers themselves (`ml_trackHandles`). |
| **`prntConstraint`** | `parentConstraint` from the drivers to mid `masterGroup` (built in `limb.py`, not `limb_segment_mid`). |

Contract: never pass a tangent sub control to `IK.ribbon` as a joint.

### Roll segment squash / aim (Limb)

Per-roll **`IK.curve`** / **`IK.ribbon`** in **`limb.rig_segments`** now matches Segment/Head:

- **`skipAim`**: block bool **`squashSkipAim`** (default **True** on Limb, same as Segment).
- **`setupAimScale`**: **True** when **`segmentStretchBy == 'scale'`** and **not** **`squashSkipAim`**, else **False** on ribbon path; curve path sets **`setupAim = 1`** + same **`setupAimScale`** gate when scale stretch.
- **`liveSurface`**: **`segmentType == ribbonLive`** on main roll ribbon build.

**Files**: [`limb.py`](../../cgmToolsPy3/cgm/core/mrs/blocks/organic/limb.py) (`rig_dataBuffer`, `rig_segments`); [`rigFrame_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/rigFrame_utils.py) (`limb_segment_mid`); [`block_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/block_utils.py) (`segmentMidIKSetup` in rig-state vis list); [`shared_dat.py`](../../cgmToolsPy3/cgm/core/mrs/lib/shared_dat.py) (rig + squash UI lists).

**Not in scope**: no **`ikMidDynParentMode`** / extra seg-mid dyn-parent rebuild in **`rig_cleanUp`** (unlike Segment spine mids); pole **`controlIKMid`** is separate from roll seg mids.

---

## Segment `followParentBank`

Organic **Segment** blocks support the same parent-bank rig as **Limb** digits: block bool **`followParentBank`**, rigNull plugs **`followParentBankJoints`**, **`controlFollowParentBank`**, **`bankParentFKDriver`**, **`bankParentIKDriver`**, settings **`visParentBank`** on the bank control shape.

### Defaults

| Block | `followParentBank` default |
|-------|----------------------------|
| **Segment** (`segment.py`) | **`False`** — opt in per block (rig UI / attr). |
| **Limb** (`limb.py`) | **`True`** on digit-style profiles (unchanged). |

Existing Segment blocks keep whatever value is already stored on the node; only **new** blocks pick up the Segment default.

### When it runs

1. Block attr **`followParentBank`** is on.
2. **Parent module** `rigNull` has a live **`pivotResultDriver`** message (typical foot/hand pivot from parent Limb pivot setup).

If (2) fails, build sets **`b_followParentBank`** false and skips bank nodes (same as Limb).

### Build (Segment)

| Step | Role |
|------|------|
| `rig_dataBuffer` | Sets `b_followParentBank`; pushes parent **`pivotResultDriver`** into **`ml_dynParentsAbove`** for space lists. |
| `rig_skeleton` | `followParentBankJoints` chain. |
| `rig_shapes` / `rig_controls` | `controlFollowParentBank`, `visParentBank`. |
| `rig_frame` | Local FK/IK groups (unchanged). |
| **`rig_followParentBankSetup`** | SC IK bank, parent FK/IK blend dags, aim — bank root = **`rigRoot`** (not `limbRoot`). |
| `rig_cleanUp` | Dyn parents: **`followParentBank`** on rig root, first FK, **`controlIK`**, **`controlIKBase`** when drivers exist. |

Works with **FK-only or IK** Segment (`ikSetup` not required for the bank path).

Parent FK/IK blending still reads **parent** `settings.result_FKon` / `result_IKon`; if those attrs are missing on the parent, blend drivers are not created (parent pivot may still appear in space lists via `ml_dynParentsAbove`).

### Space / follow UI (artist-facing)

Dyn-parent menus use each target’s **`cgmAlias`**, not rigNull plug names.

| What you want | What appears in space / orient lists |
|---------------|--------------------------------------|
| Parent foot/hand pivot | Parent pivot’s alias (e.g. `*_PivotResult`) — from **`ml_dynParentsAbove`**. |
| Parent-bank follow (FK/IK switch) | **`followParentBank`** — from **`bankParentFKDriver`** / **`bankParentIKDriver`**. |

Implementation: [`segment.py`](../../cgmToolsPy3/cgm/core/mrs/blocks/organic/segment.py) (`rig_followParentBankSetup`, `rig_cleanUp`). Limb reference: [`limb.py`](../../cgmToolsPy3/cgm/core/mrs/blocks/organic/limb.py) (`rig_pivotSetup`).

---

## Segment Bezier IK (`ikSetup=bezier`)

Full build flow, stretch/squash, and prechecks: [`Feature_BezierIK.md`](Feature_BezierIK.md). Branch roadmap (parent vs `segmentType` bezier): [`Branches/Archive/Branch_BezierIK.md`](../Branches/Archive/Branch_BezierIK.md).

**`rigNull` messages** (written in `rigFrame_utils.bezier` / segment `rig_shapes`):

| Plug / msgList | Role |
|----------------|------|
| `bezierIKDriverCurve` | Hidden POCI **splineIKCurve** — IK `inCurve` + `bezier_spline_stretch` `curveInfo` |
| `bezierIKCurve` | Visible Bezier settings curve from `IK.bezier_spline` (when connected) |
| `ikSplineHandle` | ikSpline IK handle |
| `segmentBezierIKCurve`, `segmentBezierIKDriverCurve`, `segmentBezierIKSplineHandle`, `segmentBezierIKControlsGrp` | Segment deform bezier (parallel to module **`bezierIKCurve`**); same IK CV controls, separate shape/driver to avoid DG cycles |
| `bezierIKSubControls` | Tangent sub controls (msgList) |
| `bezierIKTrackCurves` | Aux track curves between main IK and subs |
| `bezierIKSubsBase`, `bezierIKSubsMid*`, `bezierIKSubsEnd` | Sub controls per main IK slot |

**Unchanged from ribbon/spline IK**: `ribbonIKDrivers` (end influence locators), `ikJoints`, `blendJoints`, standard IK controls on `rigNull`.

**Build instance buffers** (segment block factory **`self`**, not rigNull messages): **`rig_dataBuffer`** initializes **`ml_ikBlendUse = None`**. **`rig_frame`** with IK: **`ml_ikBlendUse = copy(ml_ikJoints)`** for FK/IK **`blendChainsBy`** / **`blendChainsScaleByAttr`** chain2. When **`ikBase=hips`**, **`segment_ik_base_orient_follow_setup(self, …)`** sets **`ml_ikBlendUse[0]`** to **`*_ikOrientFrame`** while **`ml_ikJoints[0]`** / **`ml_ikUse[0]`** remain the solver pelvis. Detail: [`Feature_BezierIK.md`](Feature_BezierIK.md) § Segment IK orient follow.

**Precheck**: `ikSetup=bezier` requires `segmentType=parent` until non-parent segment bezier is implemented.

**Controller graph (pickwalk)**: Build writes aggregate msgLists (table in § Bezier pickwalk guard rails). **`segment.controller_getDat`** / **`limb.controller_getDat`** only **read** those lists via **`checkList`** and **`controller_getDat_*_handles_lane`** — see [`bezier_ik_block_utils.py`](../../cgmToolsPy3/cgm/core/mrs/lib/bezier_ik_block_utils.py).

---

## Revision History

| Date | Summary |
|------|---------|
| 2026-12-30 | Dyn-parent defaults on the segment root match limb; `parentToDriver` keeps `scaleSpace` on the own `attachDriver` (4e7d5f1, confirmed in Maya 2026-12-31) |
| 2026-12-29 | Dyn-parent defaults on the limb root: own `attachDriver`; `scaleSpace` to parent cog (fd4df54, confirmed in Maya) |
| 2026-12-01 | Mirror discovery: `controls_getDat` rewire purge drops `moduleSet`-only controls (mirror pre-pass runs it first); bezier aggregate msgLists must be listed in `d_controlLinks` / `d_controlDat_links` (limb `segmentHandle` -> `controlsSegmentBezier`; segment uses `controlsIK`); block keys replace defaults; `register_mirrorIndices` / `mirror_verifySetup` confirmed dead. Verified in Maya 2026-12-01 (existing rig: Reload Dependencies + mirror verify, no rebuild) |
| 2026-10-27 | Bezier pickwalk guard rails — build vs verify, aggregate msgList table, limb **`fkJoints`**, subs slot-first / merge on shared joints; anti-patterns |
| 2026-10-23 | Segment **`ml_ikBlendUse`** — FK/IK IK chain copy; hips **`*_ikOrientFrame`** at index **0**; cross-ref orient follow in [`Feature_BezierIK.md`](Feature_BezierIK.md) |
| 2026-10-12 | Cross-ref [`Feature_BlockCreateHelpers.md`](Feature_BlockCreateHelpers.md) — `mrsHelpers` placement msgList (BlockCreate) |
| 2026-10-13 | Segment Bezier IK section — rigNull message table + precheck note; cross-ref [`Feature_BezierIK.md`](Feature_BezierIK.md) |
| 2026-10-09 | Limb roll seg mid IK: track modes via `attachToCurve`; `squashSkipAim` on roll ribbons; `segmentMidIKControl` vs setup enum contract |
| 2026-10-09 | Segment `followParentBank`: docs (default off, space UI, build table); `rigRoot` bank; parent pivot in `ml_dynParentsAbove` |
| 2026-10-08 | Limb roll seg mid IK: `segmentMidIKSetup` (segment/head keep `ikMidSetup`) |
| 2026-07-21 | Initial feature doc — block/module/puppet message contract, build sync, control rewire, attach points, anti-patterns |
| 2026-10-15 | Controller pickwalk (Maya tags): authoring vs rig pipelines, `controller_verify` / `get_controllerDat`, debugging checklist |
