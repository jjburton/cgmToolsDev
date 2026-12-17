# Branch: jburton/Fall26

## 📋 Quick Info
**Status**: Active  
**Created**: November 10, 2026  
**Last Updated**: November 12, 2026  
**PR**: Pending  
**py3 checkout**: `jburton/Fall26` (cut from `main` at `86b4b39`, after the Face26 merge — `__BRANCH` = `Fall26`, `__RELEASE` = `26.11.06.01` in `cgm_General.py`)

## 🎯 Goals
[2-3 sentence summary of what this branch accomplishes — TBD. Fall 2026 working branch following the Face26 and BezierIK merges.]

## 📚 Related Documentation
- **[Branch_Face26.md](Branch_Face26.md)** - Previous branch (merged via PR #19); facial block, Segment, and cgmMeta hierarchy work
- **[Branch_BezierIK.md](Branch_BezierIK.md)** - Previous branch (merged via PR #18); Bezier/spline IK and ShotList UI
- **[NewBranch_Guide.md](../Guides/NewBranch_Guide.md)** - Branch doc format
- **[Feature_MRSPivots.md](../Features/Feature_MRSPivots.md)** - MRS pivot pipeline, ballRotate frames
- **[Feature_MRSMeshCreation.md](../Features/Feature_MRSMeshCreation.md)** - Proxy mesh routing; Handle proxyGeo group lock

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

*Last Updated: November 10, 2026*  
*Branch Status: Active*
