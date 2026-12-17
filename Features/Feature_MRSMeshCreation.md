# Feature: MRS Mesh Creation (proxy / puppet / skinned)

## Status and Overview

- **Status**: Active — code complete on Face26; Maya-verified for skin-unify puppet path and geoGroup stability
- **Last Updated**: November 5, 2026
- **Audience**: Dev / TA — design contract for MRS **module proxy mesh**, **puppet mesh**, and **batch post** mesh steps
- **Purpose**: Canonical reference for how rig blocks build display/geo mesh, how face blocks (`muzzle`, `brow`, `eye`) align with body blocks (`segment`, `limb`, `head`), and how puppet-level unify/skin routing works without corrupting puppet hierarchy (`geoGroup`, armature).

**Maintenance rule**: Update this doc when changing `build_proxyMesh`, `create_simpleMesh`, `proxyMesh_verify`, `puppetMesh_create`, `puppet_mesh_use_proxy_pipeline`, face-block mesh attrs, the rig-free / `skin=False` guards below, or batch post mesh stages. Block-level loft geometry (`create_simpleLoftMesh`, cap vs pivot) is documented separately — update [`Feature_BlockLoftMesh.md`](Feature_BlockLoftMesh.md) in the same pass when that layer changes.

**Related docs**

- [`Feature_BlockLoftMesh.md`](Feature_BlockLoftMesh.md) — block loft geometry contract: `create_simpleLoftMesh`, `cap` vs `_b_loftCollapseCap` vs `b_doPivot`, loft attr dependencies
- [`Branch_Face26.md`](../Branches/Archive/Branch_Face26.md) — implementation timeline (muzzle/brow/eye mesh pipeline, normals, geoGroup fix)
- [`Feature_MRSWiring.md`](Feature_MRSWiring.md) — module/puppet message graphs; `moduleTarget`, `rigNull`
- [`Feature_SceneExportFlow.md`](Feature_SceneExportFlow.md) — export prep (separate from mesh build, but shares puppet geo expectations)

---

## Scope

### In scope

- **Block attrs** — `meshBuild`, `proxyBuild` on face blocks; canonical proxy/puppet modes on all mesh-capable blocks
- **Module proxy** — `build_proxyMesh`, `verify_proxyMesh`, `proxyMesh` msgList on `rigNull`
- **Puppet proxy dup** — `puppetMeshMode=True` reuses module proxy where possible; `puppetProxyMesh` msgList
- **Skinned puppet mesh** — `create_simpleMesh` (per block) and `puppetMesh_create` (puppet-level unify)
- **Batch post** — `proxyMesh_verify` then `puppetMesh_create` in `batch_utils`
- **Post-create helpers** — normals, proxy shaders, geoGroup resolution, protected-node delete filter
- **Face-specific tessellation** — `get_meshFromNurbs` `mode='general'` for brow/eye lid splits
- **Rig-free / `skin=False` invariants** — `build_proxyMesh` with no puppet and no rigJoints; `create_simpleMesh` override dispatch

### Out of scope

- Final game-engine export mesh (FBX bake, tdSets) — see `Feature_SceneExportFlow`
- Module rig build (joints, controls, constraints) — see `Feature_MRSWiring`
- Block loft geometry internals (`create_simpleLoftMesh`, cap / pivot resolution, loft attrs) — see `Feature_BlockLoftMesh`
- MetaHuman facial solve — see `Feature_Metahuman`
- Artist Google Doc prose — seed from this doc via [`GoogleDoc_Capture_Guide.md`](../Guides/GoogleDoc_Capture_Guide.md) when shipping to manual

---

## Core Concepts

### Two block-level switches (face blocks)

| Attr | UI group | Default (muzzle/brow/eye) | Role |
|------|----------|---------------------------|------|
| **`meshBuild`** | `proxySurface` | `True` | Master on/off for **any** mesh on the block (module proxy, puppet proxy dup, or skinned puppet mesh) |
| **`proxyBuild`** | `proxySurface` | `False` | When **on**: module `proxyMesh` + puppet proxy-dup path (`puppetMeshMode`). When **off**: skinned puppet mesh via `create_simpleMesh` |

**Artist default on face blocks**: `meshBuild=True`, `proxyBuild=False` → batch builds a **single skinned puppet mesh** (no colored module proxy pass).

Body blocks (`segment`, `limb`, `head`, …) use the proxy pipeline unless `meshBuild` is off; face blocks gate proxy flow through `proxyBuild`.

### Three mesh “modes” in `build_proxyMesh`

Canonical blocks implement `build_proxyMesh` with these kwargs:

| Mode | `puppetMeshMode` | `simpleMeshMode` | Output |
|------|------------------|------------------|--------|
| **Module proxy** | `False` | `False` | Colored proxy on `rigNull.proxyMesh`; used for rig visualization |
| **Puppet proxy dup** | `True` | `False` | Reuse module proxy when possible; dup to `puppetProxyMesh`; skin copied for export preview |
| **Simple skinned mesh** | `False` | `True` | Tessellated/skin mesh for puppet unify (face `create_simpleMesh` delegates here) |

Face blocks (`muzzle`, `brow`, `eye`) refactored to match `segment` / `head` / `limb` split. **`eye.create_simpleMesh`** must call module-level `build_proxyMesh(self, …)` — not `self.build_proxyMesh` (Red9 meta has no such method on the block node).

### Puppet-level storage

| msgList | Owner | Contents |
|---------|-------|----------|
| `proxyMesh` | `rigNull` (per module) | Module proxy geo |
| `puppetProxyMesh` | `rigNull` | Puppet-level proxy dupes |
| `simpleMesh` | `rigBlock` | Per-block skinned mesh (when connected) |
| `puppetMesh` | `cgmRigPuppet` | Unified or per-part puppet output |

Parent for skinned output: **`puppet_geoGroup_get(mPuppet)`** → `masterNull.geoGroup` (or armature child `geo` after `armature_verify`).

---

## Architecture

### Batch post mesh flow (default)

```mermaid
flowchart TD
  subgraph step1 [Step 1 — proxyMesh_verify]
    A[For each rigBlock in puppet order] --> B{Face block?}
    B -->|yes| C{proxyBuild on?}
    B -->|no| D[verify_proxyMesh puppetMeshMode=False]
    C -->|no| E[skip module proxy]
    C -->|yes| D
  end
  subgraph step2 [Step 2 — puppetMesh_create unified skin proxy]
    F[For each meshable block] --> G{meshBuild off?}
    G -->|yes| H[skip]
    G -->|no| I{proxy and block_proxy_mesh_flow and not skinUnify?}
    I -->|yes| J[verify_proxyMesh puppetMeshMode=True]
    I -->|no| K[create_simpleMesh skin=True]
    K --> L[puppetMesh_normalCheck]
    L --> M{block_puppet_mesh_self_colored?}
    M -->|no| N[puppetMesh_colorGeo]
    M -->|yes| O[keep per-part shaders e.g. eye]
    J --> P[ml_proxy]
    N --> Q[ml_skinned]
    O --> Q
    Q --> R{unified and skin?}
    R -->|yes| S[puppet_mesh_filter_nodes]
    S --> T[polyUniteSkinned]
    T --> U[parent to geoGroup]
    P --> V{proxy unify?}
    V -->|yes| W[polyUnite]
  end
  step1 --> step2
```

**Batch kwargs** (`batch_utils` post rig):

```python
mPuppet.atUtils('puppetMesh_create', unified=True, skin=True, proxy=True)
```

- **`skin=True`**: skin-unify path; `_skinUnify` disables per-block proxy dup (`and not _skinUnify` on `_blockProxyFlow`)
- **`proxy=True`**: body/segment blocks still eligible for proxy dup when not skin-unifying; face blocks only when `proxyBuild` on
- Skinned pieces → `polyUniteSkinned`; proxy pieces → `polyUnite` (never run `polyUniteSkinned` on unskinned proxy geo)

### Routing helper

```python
def block_proxy_mesh_flow(mBlock):
    if mBlock.blockType in ['muzzle', 'brow', 'eye', 'facs']:
        return mBlock.getMayaAttr('proxyBuild') in [True, 1]
    return True
```

Used in `block_utils.puppetMesh_create`, `puppet_utils.puppetMesh_create`, and `puppet_utils.proxyMesh_verify` (skip face blocks when `proxyBuild` off).

---

## Implementation Details

### Files and responsibilities

| File | Responsibility |
|------|----------------|
| `cgm/core/mrs/blocks/organic/muzzle.py` | `meshBuild` / `proxyBuild`; `build_proxyMesh` modes; `create_simpleMesh`; nurbs `GEO.normalCheck` |
| `cgm/core/mrs/blocks/organic/brow.py` | Same; `get_meshFromNurbs` **`mode='general'`** (`numSplit_u` / `numSplit_v`) |
| `cgm/core/mrs/blocks/organic/eye.py` | Same; **`block_puppet_mesh_self_colored`** (per-part lid shaders); lid splits via `general` mode |
| `cgm/core/mrs/blocks/organic/head.py` | `create_simpleMesh` (head dup + optional neck loft); **intermediate geo stays at world until final unite** |
| `cgm/core/mrs/blocks/organic/segment.py` | Canonical `build_proxyMesh` reference (`puppetMeshMode`, `ml_proxyExisting`) |
| `cgm/core/mrs/blocks/simple/handle.py` | `proxySetColorAdded`; proxy geo shader gating in form, Proxy Geo Add, `create_simpleMesh`, `build_proxyMesh` |
| `cgm/core/mrs/lib/block_utils.py` | `block_proxy_mesh_flow`, `puppetMesh_create`, `create_simpleMesh`, `create_simpleLoftMesh`, mesh helpers |
| `cgm/core/mrs/lib/puppet_utils.py` | Puppet-level `proxyMesh_verify`, `puppetMesh_create`; `groups_verify` |
| `cgm/core/mrs/lib/batch_utils.py` | Post rig: `proxyMesh_verify` → `puppetMesh_create` |
| `cgm/core/mrs/lib/shared_dat.py` | `proxySurface` UI group (`meshBuild`, `proxyBuild`, `proxyGeoCap`, `proxySetColorAdded`, …) |
| `cgm/core/rig/create_utils.py` | `get_meshFromNurbs` + `GEO.normalCheck` on tessellate |
| `cgm/core/mrs/lib/builder_utils.py` | `create_loftMesh` + `GEO.normalCheck` |

### Key APIs (`block_utils`)

| Function | Role |
|----------|------|
| `block_proxy_mesh_flow(mBlock)` | Face blocks: proxy path only when `proxyBuild` on |
| `block_proxy_skip_shader_assignment(mBlock)` | `True` for handle when `proxySetColorAdded` off — skip proxy/puppet geo shader assignment |
| `block_puppet_mesh_self_colored(mBlock)` | `True` for `eye`, or handle with `proxySetColorAdded` off — skip blanket `puppetMesh_colorGeo` |
| `puppetMesh_normalCheck(ml_geo)` | Per-shape `GEO.normalCheck` after create |
| `puppetMesh_colorGeo(mBlock, ml_geo)` | `CORERIG.color_mesh` with block side (`'center'` when side is `none`/empty) |
| `puppet_geoGroup_get(mPuppet, verify=True)` | `groups_verify` + `getMessageAsMeta('geoGroup')`; falls back to armature geo plug |
| `puppet_mesh_protected_mNodes(mPuppet)` | masterNull groups, armature, masterControl — never delete/unite |
| `puppet_mesh_filter_nodes(mPuppet, ml_nodes, for_delete=False)` | Strip protected nodes; for unite, require mesh shape |
| `puppet_mesh_delete_existing(mPuppet)` | Safe `forceNew` cleanup of `puppetMesh` msgList |
| `puppetMesh_create(...)` | Block or puppet entry; unified skin/proxy split |
| `puppetMesh_delete(self)` | Block-context delete via `puppet_mesh_delete_existing` |
| `create_simpleMesh(self, skin=, ...)` | Dispatches to block module or `create_simpleLoftMesh` |
| `proxy_geo_cap_enabled(mBlock)` | `True` when `proxyGeoCap` is `both` — run `polyCloseBorder` / guided caps on open tube ends |
| `proxy_mesh_cap_after_nurbs_tessellate(...)` | Head and similar: full-mesh close after nurbs tessellate when caps enabled |

### Rig-free and `skin=False` invariants (Nov 2026)

These four invariants were each violated on Face26 and each produced Maya-visible breakage. Mesh build is a **form-state** operation: it must work on a block that has never been rigged.

**1. Mesh build must not require a rig or a puppet.**

**`BLOCKUTILS.get_puppet(self)`** returns **`None`** by design when the module has no **`modulePuppet`** — it is a *skinning-mode* helper and logs `Must have puppet for skining mode` as an error on the way out. `build_proxyMesh` must therefore **never dereference its result unguarded**.

The puppet is used in `build_proxyMesh` for exactly two connects:

```python
ATTR.connect("{0}.proxyLock".format(mPuppetSettings.mNode), "{0}.overrideDisplayType".format(mProxy.mNode))
ATTR.connect("{0}.proxyLock".format(mPuppetSettings.mNode), "{0}.overrideDisplayTypes".format(mShape.mNode))
```

When **`mPuppetSettings`** is `None` that wiring is **skipped and logged**; geometry creation, caps, parenting and msgList connect all proceed. Guarded in all seven mesh blocks: **muzzle**, **brow**, **eye**, **head**, **limb**, **segment**, **handle**.

**2. `skin=False` must mean no skinCluster.**

`build_proxyMesh` previously **accepted `skin` and never read it**, so `mc.skinCluster` ran unconditionally against **`ml_rigJoints`** — on an unrigged block that is either a crash or a bogus bind. Every `mc.skinCluster` call in `build_proxyMesh` is now behind **`if skin:`**; geometry creation stays **outside** the guard. The muzzle teeth helper **`_muzzle_build_teeth_proxy_pieces_for_slot`** gained a **`skin`** parameter, passed through from `build_proxyMesh`.

**3. rigJoints are required only for skinning — and only in the face blocks.**

| Blocks | `No rigJoints connected` ValueError | Why |
|--------|-------------------------------------|-----|
| **muzzle**, **brow**, **eye** | Raised **only when `skin=True`**; unskinned path falls back to `ml_rigJoints = []` with a debug log | `ml_rigJoints` is used solely as skinCluster influences (plus eye's **`md_map`** bucketing, which exists only for skinning) |
| **head**, **limb**, **segment** | **Still unconditional — deliberately not relaxed** | Geometry genuinely indexes rigJoints: `ml_rigJoints[-1]` parenting, `mesh_proxyCreate` cast targets, `ml_rigJoints.pop(-1)`, `ATTR.copy_to(ml_rigJoints[-1], ...)` |

Relaxing the guard in head/limb/segment would trade a readable `ValueError` for an `IndexError` deeper in the build.

**4. Which blocks reach `build_proxyMesh` on the unskinned route.**

`block_utils.create_simpleMesh` dispatches on module override presence:

```python
if 'create_simpleMesh' in mBlockModule.__dict__:
    ml_mesh = mBlockModule.create_simpleMesh(self, skin=skin, parent=mParent, deleteHistory=deleteHistory)
else:
    ml_mesh = create_simpleLoftMesh(self, form=2, ..., loftMode=loftMode, **kws)
```

| Block | Defines `create_simpleMesh` override? | Path |
|-------|---------------------------------------|------|
| **muzzle**, **brow**, **eye** | Yes | Override delegates to the module-level `build_proxyMesh` → needs the guards above |
| **head** | Yes | Override is rig-free (head dup + optional neck loft) |
| **handle** | Yes | Override is rig-free |
| **limb**, **segment** | **No** | Generic rig-free **`create_simpleLoftMesh`** path — see [`Feature_BlockLoftMesh.md`](Feature_BlockLoftMesh.md) |

This dispatch is what determines **which blocks need a rig to get mesh**; document any new override against this table.

### `puppetMesh_create` unskinned behavior

**Unified parenting (known rough edge, not a fix).** In `block_utils.puppetMesh_create`, **`mParent`** is initialised **`False`** and only assigned (`mParent = mGeoGroup`) inside the **`if skin:`** branch. On the **unskinned** path blocks therefore receive **`parent=False`** and the resulting geo is left **in world**, not under the puppet `geoGroup`. Current behavior — record it before "fixing" a stray mesh at world root.

**Unskinned unify.** The **`elif ml_skinned:`** branch must **`polyUnite`** when there is more than one mesh:

```python
elif ml_skinned:
    if len(ml_skinned) > 1:
        _united = mc.polyUnite([mObj.mNode for mObj in ml_skinned], ch=False)[0]
        ml_mesh.extend(cgmMeta.validateObjListArg(_united, 'cgmObject', setClass=True))
    else:
        ml_mesh.extend(ml_skinned)
```

It previously only **extended** the list, so an unskinned unified run returned **N meshes** with only the first renamed **`*_unified_geo`**.

**Latent drift:** `cgm/core/mrs/lib/puppet_utils.py:2239` is a **full duplicate of `puppetMesh_create`** with **zero callers**, carrying the same unite bug. Fix or delete it when touching the block-level copy; do not let the two versions diverge further.

### Proxy end caps vs root geo (`proxyGeoCap`, `proxyGeoRoot`)

These attrs are **not** the same:

| Attr | UI group | Enum / type | Role |
|------|----------|-------------|------|
| **`proxyGeoCap`** | `proxySurface` | `none` \| `both` | **Close open ends** after cast/tessellate/segment slices — typically **`polyCloseBorder`** (or curve-guided caps in `block_utils`). **`both`** = capped ends (often reads as a filled/rounded plug on a tube cut). **`none`** = leave open borders. |
| **`proxyGeoRoot`** | `post` | `none` \| `loft` \| `ball` | **Extra base/root** geometry on limb/segment proxy via `mesh_proxyCreate` (`ballBase` / `ballMode`). Not the same as capping a cut face. |

**Defaults (typical new blocks)**

| Block | `proxyGeoCap` | `proxyGeoRoot` |
|-------|---------------|----------------|
| **handle** | `both` | *(attr not used on handle proxy build)* |
| **segment** | `both` (when attr present) | **`loft`** (`d_defaultSettings` index `1`) — **not** always on; set **`none`** to disable root ball/loft (e.g. **`earUp`** profile uses `0`) |
| **limb** | per profile | often **`loft`** on leg profiles; foot paths may add **`proxyEnd`** splits separately |

**Handle castMesh** caps: `_handle_proxy_finalize_mesh` / `_proxy_geo_cap_enabled` in `handle.py` — mirrors `proxy_geo_cap_enabled` in `block_utils` for limb/segment/head.

**Runtime gate for root geo** (segment example): `if mBlock.proxyGeoRoot:` then pass `ballBase=True` and `ballMode` enum string into `mesh_proxyCreate`; enum index **`none`** (`0`) is falsy → root off.

### Head `create_simpleMesh` invariants

When `neckBuild` is on (or multiple visible head proxy pieces), the block runs internal `polyUniteSkinned` before returning to puppet unify.

**Rules** (geoGroup stability fix, Sep 2026):

1. **Do not** parent intermediate head/neck pieces under `geoGroup` before internal unite — keep at world during build
2. Parent **only** the final unified head mesh to `parent` (`geoGroup`)
3. Clear `ml_headStuff` after `polyUniteSkinned` (inputs are deleted by Maya)
4. Cleanup loop must never delete `parent` if it appears in the source list

### geoGroup / armature

- `groups_verify` creates/renames puppet groups under `masterNull` (`geo` transform, message `geoGroup`)
- `armature_verify` may reparent `geoGroup` under armature and rename to `geo` — message plugs on **both** `masterNull` and `armature` should still resolve via `puppet_geoGroup_get`
- **Do not** use bare `masterNull.geoGroup` property when message is broken — Red9 returns `[]`, and parenting silently fails or misbehaves
- **Do not** `mc.delete` raw `puppetMesh` msgList without `puppet_mesh_filter_nodes` — protects structure groups if msgList is stale

### Tessellation (`get_meshFromNurbs`)

| `mode` | Split behavior |
|--------|----------------|
| `'default'` | Hardcoded 3×3 — **avoid** for artist-driven density |
| `'general'` | Respects `uNumber` / `vNumber` (brow `numSplit_u`/`numSplit_v`, eye `numLidSplit_u`/`numLidSplit_v`) |

### Shaders on puppet mesh

| Block type | Puppet mesh coloring |
|------------|---------------------|
| muzzle, brow, head, body, … | `puppetMesh_colorGeo` → `CORERIG.color_mesh` (`proxy=True`) |
| eye | **Skipped** — `build_proxyMesh` / lids assign per-part shaders (eyewhite, iris, pupil) |
| handle (`proxySetColorAdded` off) | **Skipped** — keep source materials on proxy/puppet geo; rig control colors unchanged |

---

## Configuration Guide (block attrs)

### Face block defaults (muzzle, brow, eye)

| Attr | Recommended default | Artist workflow |
|------|---------------------|-----------------|
| `meshBuild` | `True` | Turn off to skip all mesh for that block |
| `proxyBuild` | `False` | Turn **on** only when you want colored module + puppet proxy dup (two skinned sets) |

### Muzzle teeth proxy geo (form+)

Separate **upper** and **lower** user mesh slots (not one combined teeth bucket). Builder RMB on muzzle block → **Teeth Proxy Geo** → **Upper** / **Lower** (Add / Replace / Remove / Report / Select). Enabled when `blockState` is **form** or later (`define` blocked).

| Slot | Block message | msgList | Form parent |
|------|---------------|---------|-------------|
| Upper | `teethUprGeoGroup` | `teethUprMeshProxy` | `uprGum` form handle |
| Lower | `teethLwrGeoGroup` | `teethLwrMeshProxy` | `lwrGum` form handle |

- **Prerig:** when `teethUpr` / `teethLwr` DagHelpers exist, each geo group gets a **parentConstraint** (maintain offset) to its DagHelper.
- **`build_proxyMesh` / `create_simpleMesh`:** duplicates visible entries per msgList; **single-influence** skin to `teethUpr` or `teethLwr` rig joint (slot-specific jaw fallback if that teeth joint is missing). Never unites upr+lwr; never uses lip loft joint lists for teeth geo.

Implementation: `cgm/core/mrs/blocks/organic/muzzle.py` — `teethProxyGeo_*`, `_muzzle_build_teeth_proxy_pieces_for_slot`.

### Handle block (`simple/handle.py`)

| Attr | UI group | Default | Artist workflow |
|------|----------|---------|-----------------|
| `proxySetColorAdded` | `proxySurface` | `True` | Turn **off** when proxy geo should keep its existing materials (imported/textured mesh). When off, skips cgm proxy shaders on form `proxyHelper`, Proxy Geo Add, `create_simpleMesh`, `build_proxyMesh`, and batch `puppetMesh_colorGeo`. Does not change rig control coloring. |
| `proxyGeoCap` | `proxySurface` | `both` | Set **`none`** to skip `polyCloseBorder` on cast/tessellate proxy pieces (open ends at cuts). |
| `proxy` | `proxySurface` | `lock` | `off:lock:on`. In form, drives hidden `proxyVis` / `proxyLock` → `proxyGeo` group `visibility` / `overrideDisplayType` (lock = reference). |

**Form `proxyGeo` group lock**

- `form()` wires `proxy` → `proxyGeo` group **only for non-`shapers` `proxyShape`**. `shapers` forms get the group but no lock wiring.
- **Retrofit without rebuild:** Builder → Advanced → Utilities → **Proxy Geo Lock | wire** → `block_utils.proxyGeoGroup_wireLock(mBlock)`. Builds missing `proxyVis`/`proxyLock`, wires the group plus every shape under it (Proxy Geo Add pieces). Blocks with no `proxyGeoGroup` message are skipped.
**Form `proxyGeo` group → `proxyMeshGeo` msgList**

- The group is the source of truth for user geo; geo parented under other geo (any depth) counts. `proxyGeo_add` only appended the top selected node, so nested children were missed.
- Handle Geo menu → **Validate Geo** (`handle.proxyGeo_validate`) runs `proxyGeo_refresh`, then `proxyGeo_localizeMaterials` when `proxySetColorAdded` is off (see below). It logs the list count and how many SGs were localized.
- `handle.proxyGeo_refresh(mBlock)` appends every non-intermediate mesh/nurbsSurface transform under the group that isn't listed. It keeps existing entries outside the group (the `shapers` form loft `proxyHelper` lives under `formNull`).
- `create_simpleMesh` and `build_proxyMesh` call the refresh automatically when the group exists.
- Each msgList entry is duplicated **without child transforms** (`_proxy_geo_duplicate_piece`), so nested geo is not doubled. geoOnly/geoAdd user-geo filter accepts any depth under the group (`_proxy_geo_under_group`), not just direct children.
**Referenced materials → scene-local shading (`proxySetColorAdded` off)**

- When Handle keeps its own materials, geo from a referenced asset would otherwise point at referenced shadingEngines and lose shading when the reference unloads.
- `shader_utils.shadingEngines_localize(nodes)` (`cgm/core/rig/shader_utils.py`): for each mesh/nurbs shape, any assigned SG that is referenced (or fed by a referenced shader) gets a local copy. It creates a new renderable SG, runs `duplicate -upstreamNodes` on each shader input network (material, textures, place2d), and moves that shape's members across with `sets -forceElement`, so per-face assignments are kept.
- Local SGs carry `cgmLocalizedFrom` (string = source SG name) and are reused on later calls, so repeated builds don't pile up copies.
- Runs automatically in `proxyGeo_add` and in every build-path piece duplicate (`_proxy_geo_duplicate_piece`) when `block_proxy_skip_shader_assignment` is true. Manual: Handle Geo menu → **Validate Geo** (calls `proxyGeo_localizeMaterials`) for geo already in the group.
- With `proxySetColorAdded` on, cgm proxy shaders replace assignments, so nothing is localized.
- **Handle Geo menu → Toggle Lock:** `handle.proxyGeo_lock` flips the group's `overrideEnabled` (Head's `headGeo_lock` pattern). When `overrideDisplayType` is unwired it sets reference (2) before locking.

### Segment / limb proxy root (reference)

| Attr | Default (segment) | Artist workflow |
|------|-------------------|-----------------|
| `proxyGeoRoot` | `loft` | Set to **`none`** to drop the extra root/base proxy piece; **`ball`** / **`loft`** modes feed `mesh_proxyCreate`. |

### Batch post toggles (`batch_utils` kws)

| Kw | Default | Effect |
|----|---------|--------|
| `proxyMesh` | `1` | Runs `proxyMesh_verify` (respects face `proxyBuild`) |
| `puppetMesh` | `1` | Runs `puppetMesh_create(unified=True, skin=True, proxy=True)` |

---

## Testing and Validation

### Manual Maya checklist

**Face — `proxyBuild` off (default skinned puppet path)**

- [ ] Batch post on character with muzzle + brow + eye: single unified skinned `*_unified_geo` under geo group
- [ ] `geoGroup` / `geo` transform still exists after puppet mesh create (including re-run with `forceNew`)
- [ ] Head with `neckBuild` on: no geoGroup loss after puppet mesh (regression for internal `polyUniteSkinned`)
- [ ] Normals face outward on unified mesh (`puppetMesh_normalCheck`)
- [ ] Muzzle/brow use side-appropriate `color_mesh`; center blocks use `'center'`
- [ ] Muzzle **Teeth Proxy Geo** (form+): upper/lower Add selected; puppet/proxy mesh skins each piece to the correct teeth (or jaw fallback) joint
- [ ] Eye keeps multi-shader parts when not skin-unifying per-block meshes

**Face — `proxyBuild` on**

- [ ] Step 1 builds module `proxyMesh` on face blocks
- [ ] Step 2 builds puppet proxy dupes with skin copied (`SKIN.transfer_fromTo` / module path)
- [ ] Proxy unify uses `polyUnite` (not skinned unite)

**Handle — proxy materials and caps**

- [ ] `proxySetColorAdded` on: Proxy Geo Add and puppet mesh get side proxy shaders (baseline)
- [ ] `proxySetColorAdded` off: imported/textured geo keeps materials; batch `puppetMesh_colorGeo` skipped
- [ ] `proxyGeoCap` `none`: castMesh / tessellate leaves open ends (no `polyCloseBorder`)
- [ ] `shapers` Handle in form: **Proxy Geo Lock | wire** → `proxy` lock/on/off drives `proxyGeo` group and added geo; no form rebuild
- [ ] Handle Geo → **Toggle Lock** flips group selectable ↔ reference
- [ ] Geo parented under other geo in `proxyGeo`: **Validate Geo** picks it up; proxy/puppet mesh includes each piece once (no doubled children)
- [ ] `proxySetColorAdded` off + geo from a referenced asset (incl. per-face materials): Add / **Validate Geo** → `*_local` SGs + networks; textures still resolve; unload the reference → proxy and puppet mesh keep shading; rebuild reuses the same `*_local` SGs
- [ ] Duplicate a Handle with Proxy Geo added: copies appear under the new block's `proxyGeo` group and `proxyMeshGeo` msgList (nested hierarchy kept; source geo untouched). Mechanism: `BLOCKUTILS.duplicate` calls the block module's optional `blockDuplicate_post(self, mSrc)` (self = the duplicate) via `atBlockModule` after `blockDat_load` (`handle.blockDuplicate_post`), since blockDat does not carry scene geo and the dup's form builds an empty group. Verify in Maya.

**Body / mixed puppet**

- [ ] Segment/limb/head participate in skin-unify when `skin=True`
- [ ] Body loft normals correct (`create_simpleLoftMesh` / `create_loftMesh` `GEO.normalCheck`)
- [ ] Brow density responds to `numSplit_u` / `numSplit_v`

**Rig-free / unskinned**

- [ ] Block Mesh on a **form-state** block with no puppet: geo builds, no exception; log shows the `proxyLock` wiring skipped
- [ ] `build_proxyMesh` with `skin=False`: no `skinCluster` node created anywhere under the block
- [ ] muzzle/brow/eye unskinned with no rigJoints connected: geo builds (debug log, no `ValueError`)
- [ ] head/limb/segment with no rigJoints: still raises `No rigJoints connected` (not an `IndexError`)
- [ ] Muzzle teeth upper/lower unskinned: pieces build, unskinned
- [ ] `puppetMesh_create(unified=True, skin=False)` on a multi-block puppet: **one** `*_unified_geo`, not N meshes
- [ ] Known: unskinned puppet mesh lands at **world**, not under `geoGroup`

**Hierarchy**

- [ ] With armature: geo group resolves under armature as `geo`
- [ ] Without armature: geo group under `masterNull`

### Reload snippet (dev)

```python
import cgm.core.cgm_General as cgmGEN
import cgm.core.mrs.lib.block_utils as BLOCKUTILS
import cgm.core.mrs.lib.puppet_utils as PUPPETUTIL
import cgm.core.mrs.blocks.organic.head as HEADBLOCK
import cgm.core.mrs.blocks.organic.muzzle as MUZZLEBLOCK
import cgm.core.mrs.blocks.organic.brow as BROWBLOCK
import cgm.core.mrs.blocks.organic.eye as EYEBLOCK
import cgm.core.mrs.blocks.simple.handle as HANDLEBLOCK
for m in (BLOCKUTILS, PUPPETUTIL, HEADBLOCK, MUZZLEBLOCK, BROWBLOCK, EYEBLOCK, HANDLEBLOCK):
    cgmGEN._reloadMod(m)
```

---

## Dependencies and Integration

| System | Interaction |
|--------|-------------|
| `Feature_MRSWiring` | Requires `moduleTarget`, `rigNull.moduleJoints` for skin path |
| `puppet_utils.groups_verify` | Creates geo/skeleton groups before mesh parent |
| `puppet_utils.armature_verify` | May reparent geo under armature |
| `SKIN.transfer_fromTo` | Puppet proxy dup skin copy on face/body blocks |
| `CORERIG.color_mesh` | Proxy/puppet display shaders |
| `GEO.normalCheck` | Inside-out tessellation fix (nurbs, loft, puppet post) |

**Breaking changes**: None intended. Blocks without `proxyBuild` attr behave as proxy off (skinned puppet path). New attrs are opt-in via block definitions.

---

## Future Work

- [ ] Maya-verify `proxyBuild` on vs off on production face rigs (two skinned sets vs single unify)
- [ ] Eye unified puppet mesh may collapse multi-shader parts if all eye pieces enter one `polyUniteSkinned` — separate unify group or post-unite shader pass if needed
- [ ] Extend `block_puppet_mesh_self_colored` if other blocks need per-part puppet shaders
- [ ] Document blockDat mesh handle identity when adding prerig geo (Face26 deferred)

---

## Revision History

| Date | Author | Summary |
|------|--------|---------|
| 2026-11-05 | Face26 / doc pass | Rig-free `build_proxyMesh` (puppet-optional `proxyLock` wiring), `skin=False` skinCluster guards, rigJoints-only-for-skin split (face vs body), `create_simpleMesh` override dispatch table, `puppetMesh_create` unskinned parent/unite notes; cross-link `Feature_BlockLoftMesh.md` |
| 2026-12-15 | Fall26 | Head: `build_proxyMesh` guards a missing `prerigLoftMesh` for `neckJoints == 1` (`getMessageAsMeta`, `log.warning` "no prerigLoftMesh \| skipping neck proxy", skip instead of raise) |
| 2026-11-12 | Fall26 | Handle Geo menu: Refresh List + Localize Materials folded into **Validate Geo** (`proxyGeo_validate`) |
| 2026-11-12 | Fall26 | Handle referenced materials → local shading copies (`shader_utils.shadingEngines_localize`) |
| 2026-11-12 | Fall26 | Handle `proxyGeo_refresh`: nested group geo onto `proxyMeshGeo`, auto-run before mesh builds; child-stripped duplicates |
| 2026-11-11 | Fall26 | Handle `proxyGeo` group lock: `proxyGeoGroup_wireLock` retrofit (Builder Advanced → Utilities) + Handle Geo Toggle Lock |
| 2026-12-02 | Fall26 | Handle duplicate carries added Proxy Geo (`blockDuplicate_post` block-module hook) |
| 2026-12-15 | Fall26 | Head: `build_proxyMesh` guards a missing `prerigLoftMesh` for `neckJoints == 1` (`getMessageAsMeta`, `log.warning` "no prerigLoftMesh \| skipping neck proxy", skip instead of raise) |
| 2026-10-27 | Face26 | Muzzle teeth proxy geo: separate upr/lwr msgLists, form+ Builder, per-slot skin in `build_proxyMesh` |
| 2026-10-09 | Face26 / doc pass | Handle `proxySetColorAdded` + `proxyGeoCap`; `proxyGeoCap` vs `proxyGeoRoot`; segment root default notes; checklist + reload snippet |
| 2026-09-04 | Face26 / doc pass | Initial feature doc: face `proxyBuild`/`meshBuild`, routing, helpers, geoGroup invariants, head neckBuild fix |
| 2026-09-03 | Face26 | Normals, `puppetMesh_colorGeo`, skin-unify proxy skip |
| 2026-09-02 | Face26 | Face proxy/puppet pipeline; brow/eye/muzzle `build_proxyMesh` refactor |

Timeline detail: [`Branch_Face26.md`](../Branches/Archive/Branch_Face26.md).
