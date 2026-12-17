# Feature: Block Loft Mesh (`create_simpleLoftMesh`)

## Status and Overview

- **Status**: Documented November 5, 2026 — pivot-loft fix **Maya-verified**; the remainder **code-verified** (read from the working tree, not run in Maya)
- **Last Updated**: November 5, 2026
- **Audience**: Dev / TA — design contract for **block-level loft geometry**, the generic rig-free mesh path under MRS mesh creation
- **Purpose**: `create_simpleLoftMesh` is the fallback geometry builder for any block without its own `create_simpleMesh` override. It has no doc, and in one branch it produced two separate Maya-visible bugs: silently dropped foot pivot lofts on every limb, and an `AttributeError` on blocks that do not declare the loft attrs. This doc pins down the three cap concepts, the attr dependencies, and the diagnostic log line.

**Maintenance rule**: Update this doc when changing `block_utils.create_simpleLoftMesh`, `_l_simpleLoftOpenCapBlockTypes`, the `b_doPivot` conditions, the `loft plan` log line, `loftMode` resolution, or the `loftDegree` / `loftSplit` / `loftSides` attr set on any block.

**Related docs**

- [`Feature_MRSMeshCreation.md`](Feature_MRSMeshCreation.md) — parent contract: proxy vs puppet mesh, `create_simpleMesh` dispatch, rig-free / `skin=False` invariants
- [`Branch_Face26.md`](../Branches/Branch_Face26.md) — timeline for the mesh work that surfaced both bugs
- [`.cursor/rules/cgm-clear-code.mdc`](../.cursor/rules/cgm-clear-code.mdc) — naming rule behind keeping `cap`, `_b_loftCollapseCap` and `b_doPivot` as three distinct names

---

## Purpose

```python
def create_simpleLoftMesh(self, form=2, degree=None, uSplit=None, vSplit=None, cap=True,
                          uniform=False, skip=[], reverseNormal=None, deleteHistory=True,
                          divisions=None, loftMode=None, flipUV=False):
```

In `cgm/core/mrs/lib/block_utils.py`. Builds geometry from a block's **`formHandles`** msgList (each handle's **`loftCurve`**, plus any **`subShapers`** loft curves), then hands the curve list to **`BUILDUTILS.create_loftMesh`**.

- **No rig, no joints, no puppet.** Only form-state data is read. `isBlockFrame` blocks bypass immediately.
- It is the **generic fallback** in `block_utils.create_simpleMesh`: taken whenever the block module does **not** define its own `create_simpleMesh` (`if 'create_simpleMesh' in mBlockModule.__dict__`). Today that means **`limb`** and **`segment`** reach it from the generic caller; `muzzle`, `brow`, `eye`, `head` and `handle` define overrides.
- Normals are checked per shape (`GEO.normalCheck`) and the result is renamed `{block}_0_geo`.

---

## Scope

### In scope

- `create_simpleLoftMesh` argument semantics, especially the **three cap concepts**
- `b_doPivot` — when `pivotHelper` loft sections are built
- `loftDegree` / `loftSplit` / `loftSides` attr dependencies and which block types declare them
- `loftMode` resolution and the tessellation dict it drives
- The **`loft plan`** log line as the primary diagnostic

### Out of scope

- `BUILDUTILS.create_loftMesh` internals (collapse-cap construction, tessellate params)
- Proxy pipeline geometry (`build_proxyMesh`, `mesh_proxyCreate`, `proxyGeoCap`) — see `Feature_MRSMeshCreation`
- Puppet-level unify and skinning — see `Feature_MRSMeshCreation`
- Form handle / loft curve creation itself (block `form` state build)

---

## The Contract: three cap concepts, never conflated

This is the bug that lost foot lofts. The three names look like one idea and are not.

| Name | Kind | Default | Meaning |
|------|------|---------|---------|
| **`cap`** | Function argument | **`True`** | The caller's request for capped ends. **The generic caller never passes it**, so in practice it is always `True` on the `create_simpleMesh` fallback path. |
| **`_b_loftCollapseCap`** | Local | derived | Whether **`create_loftMesh`** actually applies a **collapse cap**. Initialised from `cap`, then forced **`False`** when the block type is in **`_l_simpleLoftOpenCapBlockTypes`** — currently **`('limb', 'segment')`** — because collapse caps on multi-profile limb lofts add extra end geo. |
| **`b_doPivot`** | Local | `True` | Whether the **`pivotHelper`** loft sections (foot base curve, `topLoft`) are built, gated at `if ml_formHandles[-1].getMessage('pivotHelper') and b_doPivot:`. |

```python
_b_loftCollapseCap = cap
if cap and self.blockType in _l_simpleLoftOpenCapBlockTypes:
    _b_loftCollapseCap = False

b_doPivot = True
str_addPivot = self.getEnumValueString('addPivot')
str_ikEnd    = self.getEnumValueString('ikEnd')
if self.blockProfile in ['arm']:
    b_doPivot = False
elif str_addPivot and str_addPivot in ['ballRotate', 'wobbleOnly']:
    b_doPivot = False
elif str_ikEnd and str_ikEnd in ['ball']:
    b_doPivot = False
if _b_loftCollapseCap:
    b_doPivot = False
```

**Contract**: pivot-loft suppression keys off **`_b_loftCollapseCap`**, **never** off raw **`cap`**.

Keying the final suppression off `cap` makes it **unconditionally true** — `cap` defaults to `True` and the generic caller never overrides it — which silently removes **foot pivot lofts from every limb**. The symptom is a leg loft that simply ends at the ankle, with no error and no warning. Keying it off `_b_loftCollapseCap` means it only fires where a synthetic collapse cap and a pivot section would land on the same span and read as a double cap; on `limb` / `segment` the collapse cap is already off, so pivot lofts build.

The only **legitimate** `b_doPivot = False` conditions are the three block-data ones:

| Condition | Rationale |
|-----------|-----------|
| `blockProfile in ['arm']` | Arms have no foot pivot |
| `addPivot in ['ballRotate', 'wobbleOnly']` | Pivot handled by rig setup, not loft geo |
| `ikEnd in ['ball']` | Ball end replaces the pivot loft section |

**Open-end caps are a separate step.** When `cap` is on but the collapse cap was suppressed (`cap and not _b_loftCollapseCap` — i.e. limb/segment), the function closes the open loft ends afterwards via `proxy_mesh_cap_simple_loft_ends`, gated by `proxy_geo_cap_enabled(self)` when the block has `proxyGeoCap`. That is a fourth, post-build concept; do not fold it into the three above either.

---

## Attr dependencies

With `degree`, `vSplit` or `uSplit` left at **`None`**, the function reads block attrs directly:

| Argument | Falls back to | Note |
|----------|---------------|------|
| `degree` | `1 + self.loftDegree` | `degree == 1` also forces `form = 3` |
| `vSplit` | `self.loftSplit` | |
| `uSplit` | `self.loftSides` | |

**Not every block declares these.** **`muzzle`** has **`'loftDegree'`** and **`'loftSplit'`** commented out of its attr list (`cgm/core/mrs/blocks/organic/muzzle.py`), so putting a muzzle block through the generic loft path raises:

```
AttributeError: object instance has no attribute : loftDegree
```

**Contract**: any caller routing a block through `create_simpleLoftMesh` must either guarantee those attrs exist on that block type, or pass **explicit** `degree` / `vSplit` / `uSplit` values.

Declared attrs by block type (verified by grep over `cgm/core/mrs/blocks/`):

| Block | `loftDegree` | `loftSplit` | `loftSides` |
|-------|--------------|-------------|-------------|
| **segment** | Yes (default `linear`) | Yes | Yes (default `10`, min `3`) |
| **limb** | Yes (default `linear`) | Yes | Yes (default `10`, min `3`) |
| **head** | Yes (default `linear`) | Yes | Yes (default `10`, min `3`) |
| **handle** | Yes | Yes | Yes (default `10`) |
| **brow** | Yes (default `cubic`) | Yes | **No** |
| **eye** | Yes (default `cubic`) | Yes | **No** (`set_min` call is commented out) |
| **muzzle** | **No — commented out** | **No — commented out** | **No** |

Only the first four are safe on the generic path with all three arguments defaulted. `brow` / `eye` have their own `create_simpleMesh` overrides and never reach it; `muzzle` likewise, which is why the `AttributeError` only appears when something routes a muzzle here by mistake.

---

## `loftMode` resolution

Resolved by the **caller**, `block_utils.create_simpleMesh`, when not supplied:

```python
if not loftMode:
    if self.getEnumValueString('loftDegree') == 'cubic':
        loftMode = 'evenCubic'
    else:
        loftMode = 'evenLinear'
```

Inside `create_simpleLoftMesh`, `loftMode` builds the tessellate dict `d_tess` (`format=2` General, `polygonType=1` quads, `vType=3`, `uType=1`, `vNumber=1`) and overrides degree/uniform:

| `loftMode` | `degree` | `uniform` | `d_tess['uNumber']` |
|------------|----------|-----------|---------------------|
| `'evenCubic'` | `3` | `True` | `(4 + vSplit + len(ml_loftCurves) * vSplit) * 2` |
| `'evenLinear'` | `1` | unchanged | `vSplit + len(ml_loftCurves) * vSplit` |
| `'default'` | no change | no change | not set |

Note this **overrides** the `degree` resolved from `loftDegree` above — `loftDegree` reaches geometry through `loftMode`, not through the `degree` argument, on the generic path.

---

## Diagnostic: the `loft plan` log line

`create_simpleLoftMesh` logs, at **info**, before gathering curves:

```
loft plan | cap={} create_loftMesh collapseCap={} | degree={} form={} uSplit={} vSplit={} loftMode={} skip={} b_doPivot={} | formHandles={}
```

This is the one line that separates the three cap concepts at runtime. Reading it:

| Field | Reads as |
|-------|----------|
| `cap=True create_loftMesh collapseCap=False` | Normal for **limb** / **segment** — open-cap block type, collapse cap suppressed |
| `cap=True create_loftMesh collapseCap=True` | Any other block type — collapse cap on, and `b_doPivot` will be `False` |
| **`b_doPivot=True` on a leg** | **Confirmation that foot pivot lofts will build.** `b_doPivot=False` on a leg is the foot-loft regression. |
| `formHandles=0` | Nothing to loft — block is not in form state, or `formHandles` is unconnected |

Two more info lines follow: `loft curves={} | pivotHelper={}` after gathering, and `create_loftMesh | curves={} cap={}` immediately before the build call. A leg that logs `b_doPivot=True` but `pivotHelper=False` is a form-data problem (no `pivotHelper` on the last form handle), not a cap-logic problem.

---

## Files and symbols

| File | Symbol | Responsibility |
|------|--------|----------------|
| `cgm/core/mrs/lib/block_utils.py` | `create_simpleLoftMesh` | The loft build; cap / pivot resolution; `loft plan` log |
| `cgm/core/mrs/lib/block_utils.py` | `_l_simpleLoftOpenCapBlockTypes` | `('limb', 'segment')` — collapse cap suppressed |
| `cgm/core/mrs/lib/block_utils.py` | `create_simpleMesh` | Override dispatch; resolves `loftMode`; passes `skip=[0]` for limb lever base |
| `cgm/core/mrs/lib/block_utils.py` | `proxy_geo_cap_enabled`, `proxy_mesh_cap_simple_loft_ends` | Post-build open-end close when the collapse cap was suppressed |
| `cgm/core/mrs/lib/builder_utils.py` | `create_loftMesh` | Actual loft + tessellate + `GEO.normalCheck` |
| `cgm/core/mrs/blocks/organic/limb.py` | attr list, `blockProfile`, `addPivot`, `ikEnd` | Supplies the three legitimate `b_doPivot` conditions |
| `cgm/core/mrs/blocks/organic/segment.py` | attr list | Second open-cap block type |
| `cgm/core/mrs/blocks/organic/muzzle.py` | commented `'loftDegree'` / `'loftSplit'` | Why the generic path raises `AttributeError` for muzzle |

---

## Verification checklist (Maya)

**Foot pivot lofts (the regression)**

- [ ] Leg limb block, form state, Block Mesh: log shows `cap=True create_loftMesh collapseCap=False ... b_doPivot=True`
- [ ] Resulting leg geo includes the **foot/pivot loft sections**, not a loft stopping at the ankle
- [ ] `loft curves=N | pivotHelper=True` with N larger than the plain form-handle count

**Legitimate suppression**

- [ ] Arm profile: `b_doPivot=False`, no pivot sections, no error
- [ ] `addPivot` = `ballRotate` or `wobbleOnly`: `b_doPivot=False`
- [ ] `ikEnd` = `ball`: `b_doPivot=False`

**Cap behavior**

- [ ] Segment block: `collapseCap=False`; open loft ends closed afterwards when `proxyGeoCap` is `both`
- [ ] Same with `proxyGeoCap` = `none`: open ends left open
- [ ] A non-limb/segment block on this path: `collapseCap=True`, collapse cap present, no doubled end geo

**Attr dependencies**

- [ ] Muzzle block forced through the generic path reproduces `AttributeError: ... loftDegree` — and the fix is explicit args or an override, not adding the attr casually
- [ ] `loftDegree` = `cubic` on a handle: `loftMode=evenCubic` in the log, denser even tessellation
- [ ] `loftSides` change on segment/limb/head alters `uSplit` in the `loft plan` line

**Rig-free**

- [ ] All of the above run on a block with **no puppet and no rig**

### Reload snippet (dev)

```python
import cgm.core.cgm_General as cgmGEN
import cgm.core.mrs.lib.builder_utils as BUILDUTILS
import cgm.core.mrs.lib.block_utils as BLOCKUTILS
for m in (BUILDUTILS, BLOCKUTILS):
    cgmGEN._reloadMod(m)
```

---

## Future Work

- [ ] Fold `cap` / `_b_loftCollapseCap` / open-end close into one explicit `capMode` enum argument, so the three concepts cannot be re-conflated
- [ ] Decide whether `muzzle` should declare `loftDegree` / `loftSplit` or whether the generic path should raise a named error instead of `AttributeError`
- [ ] `_l_simpleLoftOpenCapBlockTypes` is a module-local tuple — move to `SHARED` if a third block type joins

---

## Revision History

| Date | Author | Summary |
|------|--------|---------|
| 2026-11-05 | Face26 / doc pass | Initial contract: three cap concepts, `b_doPivot` conditions, loft attr dependencies per block type, `loftMode` resolution, `loft plan` diagnostic |

Timeline detail: [`Branch_Face26.md`](../Branches/Branch_Face26.md).
