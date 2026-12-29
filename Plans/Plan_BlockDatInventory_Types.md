# blockDat rebuild data, by block type

**Status**: Merged from the per-block digs, 2026-12-29. Code reading only; nothing was run in Maya.
Code: `cgmToolsPy3` `jburton/Fall26` at `fd4df54` plus the handle-match fix, since committed as `7e4eef1`, in `block_utils.py` (line numbers include it).
Shared save/load behaviour is in [Plan_BlockDatInventory.md](Plan_BlockDatInventory.md). The design that uses these tables is
[Plan_BlockDatDesign.md](Plan_BlockDatDesign.md).

## How to read the tables

**Files.** `BU` = `mrs/lib/block_utils.py`, `BS` = `mrs/lib/blockShapes_utils.py`, `BEZ` = `mrs/lib/bezier_ik_block_utils.py`, `MD` = `mrs/MRSDat.py`.
Block modules by name: `limb`, `segment`, `head`, `eye`, `muzzle`, `brow` in `mrs/blocks/organic/`; `handle`, `eyeMain` in `mrs/blocks/simple/`;
`master` in `mrs/blocks/`. All under `cgm/core/`.

**Kind.** A = authored. D = derived, do not save. OD = over-default: the build places it, but the artist can edit it.

**Wiring.** `block` = the rigBlock node, `PN` = its `prerigNull`. `x.y` is a message link, `x.y[i]` a msgList.

**Data.** t r s = channels, CV = curve shape, `param` = float attr on the handle that slides it along a curve.

**Scene / File.** What works today through the node attr (save, load, duplicate) / the `.cgmBlockDat` file. `ok` = saved and restored.
`LOST` = not saved. A `-x` means that part is lost. Mirror is a separate path and is not covered here.

**Marks.** [checked] = confirmed in code here or in the verify pass. [reported] = from a dig only. Unmarked refs for wiring come from the digs.
Neither mark means it was seen in Maya.

**Role keys.** `form.main[i]` is the position in the list. The design names places instead (`lever`, `start`, `mid.0`, `end`), because an index shifts
when a count changes.

### Codes for losses that apply to every type

| Code | Loss | Mark |
|---|---|---|
| `-s` | Scene load never applies prerig scale (`_noScale`, BU:5533). The file does (MD:861) | [checked] |
| `-CV` | CVs are not saved. Scene saves none. File saves only loft curves, sub shapers, and the pivot helper and `topLoft` of the last form handle, for limb, segment, handle and head (MD:2815) | [checked] |
| `-loft` | A loft curve's r is dropped when xyz sums to 0, its s when xyz multiplies to 1 (BU:5450). Skipped entirely when hidden (BU:5439). In the file, `shape` still restores them. Position is always kept | [checked] |
| `-param` | `param` is not saved in either format. For a handle that is saved, world position is put back, so it looks right but the slide value is default and the difference becomes an offset | [checked] |

### Other shared findings

- **`controls_get(prerig=True)` follows `jointHelper`, `handle` and `shapeHelper` links on every control it adds**, not only with `getExtra`
  (BU:6778). It does not follow `dagHelper`. [checked]
- **The block returns itself as a prerig control** when a helper's `handle` link is the block: handle with `hasJoint` or `addScalePivot`, head with
  `neckBuild` off, eye with `addScalePivot`. On master it is listed directly. Its pose is already saved at the top level, so the entry is redundant.
  The new format must leave it out. [checked]
- **A handle with any rotate channel locked gets no orient on load** (`ATTR.is_locked` is True if any child is locked, BU:5633). [checked]
  `orientHelper` survives because it is restored per channel through `rootOrientHelper`.
- **`duplicate` does not copy `loftList` or `nameList` from the source.** Both travel as flat attrs in `ud`, so only entries that already exist on
  the new block (made by its profile) are set. Longer lists lose the extra entries. Missing loft entries become `loftShape`. [checked]
- **`duplicate`'s rename inside `nameList` does nothing useful.** It edits the new block's own list (BU:4650), then the `ud` load writes the source's
  names back. [checked]
- File load onto an existing block applies only `numSubShapers`, through `shape`. It ignores `nameList`, `rollCount` and `loftList`. [checked]
- `baseSize` and `baseDat` are rewritten by define or form on most types. Save them, and set them before define.

## limb

### Roles

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| `define.end` | `block.defineEndHelper` | A in define, position D after form | t s | ok | ok | BU:11597, limb:1439 |
| `define.start` | `block.defineStartHelper` | A | s | ok | ok | BU:11764 |
| `define.up`, `define.rp` | `block.defineUpHelper`, `block.defineRpHelper` | A | r | ok | ok | BU:11625, limb:2825 |
| `define.lever` | `block.defineLeverHelper`; always built | A in define, D once the form lever exists | t r s | ok | ok | limb:1148, 1517 |
| `form.main[i]` | `block.formHandles[i]` = `[lever], start, mids, end` | OD | t r s CV; mids `param` | ok -CV -param | ok -CV -param | limb:2016, 1597 |
| `form.main[i].loft` | `form.main[i].loftCurve` | OD | t r s CV | ok -CV -loft | ok | limb:1427, BU:5439 |
| `form.main[i].sub[j]` | `form.main[i].subShapers[j]` | OD | t r s CV `param` | ok -CV -param | ok -param | limb:1976, 2009 |
| `form.orient` | `block.orientHelper` | OD | rz | ok | ok | limb:1471 |
| `form.pivot` | `form.main[end].pivotHelper` | OD | t r s CV | ok -CV; sy forced to 1 [checked] | ok | BS:1744, BU:5667 |
| `form.pivot.pivotBack`, `.pivotFront`, `.pivotLeft`, `.pivotRight`, `.pivotCenter` | Same link names on `form.pivot` | OD | t r s CV | ok -CV | ok -CV | BS:1798-1828 |
| `form.pivot.topLoft` | `form.pivot.topLoft` (foot, pad) | OD | t r s CV | ok -CV | ok | BS:1766 |
| `form.pivot.pivotTilt`, `.pivotSpin`, `.pivotBall` | Same link names on `form.pivot` (`ikEnd=ball`) | OD | t r s CV | **LOST** [checked] | **LOST** [checked] | limb:2127-2161, BU:6783 |
| `form.proxy` | `form.main[end].proxyHelper` (`ikEnd=proxy`) | OD | t r s | **LOST** [checked] | **LOST** [checked] | BS:1195, limb:2089 |
| `prerig.handle[i]` | `block.prerigHandles[i]` = `[lever], segs, [ball], [toe]` | OD | t r s | ok -s | ok | limb:2380-2839 |
| `prerig.jointHelper[i]` | `prerig.handle[i].jointHelper` | OD | t | ok | ok | limb:3223, BS:1329 |
| `prerig.roll[i][j]` | `PN.rollHelpers_{i}[j]` | OD | t; `param` on a bezier | ok -param | ok -param | limb:3308, BEZ:596 |
| `prerig.settings` | `block.settingsHelper` | OD | t r s CV | ok -s -CV | ok -CV | BS:2462 |
| `prerig.cog`, `prerig.cog.shape` | `block.cogHelper`, then `.shapeHelper` | OD | t r s CV | ok -s -CV | ok -CV | BS:1092, limb:2435 |
| `prerig.bezier[i].mid` | `PN.sectionBezierHandles_{i}[0]`, only with `segmentMidIKControl` | OD | t r s | ok -s | ok | BEZ:695 |
| `prerig.bezier[i].tangent[j]` | Rest of the same list, curve order | OD | t | ok | ok | BEZ:695 |

- `pivotTilt`, `pivotSpin` and `pivotBall` are added to `block.prerigHandles` at form, then prerig replaces that list (limb:2839). The rig uses
  them (limb:6655, 9080). It also uses `proxyHelper` (limb:6685). So both losses reach the rig. [checked]
- `pivotBall` and `pivotCenter` both have `cgmName` `ball`. Key pivots by link name.
- Derived: vector arrows, loft and foot meshes, `shaperHandles`, trackers, `ikOrientHandle`, `formLeverHandle` (same node as `form.main[0]`).

### Settings that change the handle set

| Setting | Values | Effect |
|---|---|---|
| `numControls` | int, below 2 opens a dialog | Segment prerig handles |
| `numShapers` | int, min 2 | Form handles; mids = `numShapers`-2 |
| `numSubShapers`, datList `numSubShapers_i` | int, 0 = none | Subs per pair. List length `numShapers`-1, +1 with a lever |
| `addLeverBase` | `none:dag:joint` | Adds form and prerig lever, shifts every index by 1 |
| `addLeverEnd` | `none:dag:joint` | One more segment handle; stops the toe handle |
| `addBall`, `addToe` | `none:dag:joint` | Handles only when a foot helper exists |
| `ikSetup` | `none:rp:spring:spline:ribbon:ribbonLive:curve:bezier` | `none` = no end helpers |
| `ikEnd` | `default:bank:foot:pad:hand:tipBase:tipEnd:tipMid:tipCombo:proxy:ball:wobble` | Which pivot or proxy helpers |
| `addCog` | bool | Cog pair |
| `numRoll`, datList `rollCount_i` | int | Roll helpers per section. List length = handle count - 1 |
| `segmentType`, `ikSplineBezierMode` | `bezier` and `prerig` together | Section bezier handles |
| `segmentMidIKControl` | bool | 5 or 2 bezier handles per section |

`buildLeverBase`, `buildLeverEnd`, `hasBaseJoint` and `hasEndJoint` do not exist on limb.

### Attrs and lists

- `numSubShapers` and `loftList` must be set before form. `nameList` and `rollCount` must be set before prerig, or a dialog opens. [checked]
- `nameList` needs `numControls` + 1 for each of `addLeverBase`, `addBall`, `addLeverEnd`, `addToe` that is on, even if no handle is built. [checked]
- `jointRadius`: define raises it below .3, form below .2 (BS:1598, limb:1312). A small authored value is lost. Set it again after form. [checked]
- `baseDat`: define resets it from `shapeDirection`, so profile rp and lever vectors are lost. [reported]
- `ikEnd` is set to `default` by the rig precheck when `numControls` is below 3 (limb:5527). [checked]
- `loftList` is used even with `loftSetup=default` if it exists. It is trimmed only with `loftSetup=loftList`. [checked]
- Create Joint Helpers deletes and rebuilds the helpers, so main offsets are lost. [reported]

### Extra authored nodes

None. `form.proxy` is a built mesh the artist can move.

### New tags needed

None. Every item has unique wiring. Prerig places come from list index plus the lever, ball and toe settings.

### Test rows

| # | Setup | Covers |
|---|---|---|
| 1 | `default` | Base |
| 2 | `arm` | Lever, hand |
| 3 | `leg plantigrade rear` | Foot, ball, toe, `topLoft` |
| 4 | `leg plantigrade front` | Lever, foot, ball |
| 5 | `leg digitgrade front` | Pad, both levers |
| 6 | `leg ungulate front` | Pad, ball, both levers |
| 7 | `leg crab` | Bank |
| 8 | `thumb`, 4 names | Tip base, no lever |
| 9 | `finger`, 5 names | Tip base, lever |
| 10 | `nub`, `numControls=2 numShapers=2`, 2 names | No mids |
| 11 | `default`, `ikEnd=ball` | Tilt, spin, ball loss |
| 12 | `default`, `ikEnd=proxy` | Proxy loss |
| 13 | `default`, `numSubShapers=0` | No subs |
| 14 | `default`, `addCog=True` | Cog |
| 15 | `arm`, `numRoll=3`, uneven `rollCount` | Rolls |
| 16 | 15 + `segmentType=bezier ikSplineBezierMode=prerig segmentMidIKControl=True` | 5 bezier handles |
| 17 | 16 with `segmentMidIKControl=False` | 2 bezier handles |
| 18 | `default`, `ikSetup=none` | No end helpers |

In each row edit: a handle, loft CVs, a sub's CVs and `param`, a pivot, settings scale, a joint helper, a small `jointRadius`.

**Build crashes.** `ikEnd=wobble`: `mProxy` undefined (limb:2224) [checked]. `addToe` without a foot helper: `f_topLoft` undefined (limb:2808), which
the raw defaults hit [checked]. Fails the rig precheck only [checked]: `ikSetup` ribbon or ribbonLive, `ikEnd=tipCombo`, bezier with no rolls,
`addLeverEnd` with `numControls` below 3, `ikEnd=default` with `addBall`.

## segment

### Roles

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| `define.start` | `block.defineStartHelper` | OD | s | ok | ok | segment:918 |
| `define.end` | `block.defineEndHelper` | A | t | ok | ok | BU:8021 |
| `define.up`, `define.rp` | `block.vectorUpHelper`, `block.vectorRpHelper` | A | r | ok | ok | BU:11340 |
| `form.main[i]` | `block.formHandles[i]` | OD | t r s | ok | ok | BU:7963-8190 |
| `form.main[i].loft` | `form.main[i].loftCurve` | OD | t r s CV | ok -CV -loft | ok | BU:5439 |
| `form.main[i].sub[j]` | `form.main[i].subShapers[j]` | OD | t r s CV | ok -CV | ok | BU:8425 |
| `form.orient` | `block.orientHelper` | A | rz | ok | ok | BU:8034 |
| `prerig.handle[i]` | `block.prerigHandles[i]` | OD | t r s | ok -s | ok | segment:1518 |
| `prerig.jointHelper[i]` | `block.jointHelpers[i]` | OD | t r; `param` on a bezier | ok -param | ok -param | segment:1841, 1882 |
| `prerig.ik.start`, `.end` | `block.ikStartHandle`, `block.ikEndHandle` | OD | t r `param` | ok -param | ok -param | segment:1590, 1925 |
| `prerig.ik.mid[i]` | `PN.ikMidHelpers[i]` | OD | t r `param` | **LOST** [checked] | **LOST** [checked] | segment:1622 |
| `prerig.bezier.tangent[i]` | `PN.bezierPrerigHandles[i]` | OD | t | ok | ok | BEZ:691 |
| `prerig.cog`, `.shape` | `block.cogHelper`, then `.shapeHelper` | OD | t r s CV `param` | ok -s -CV -param | ok -CV -param | segment:1931 |
| `prerig.settings` | `block.settingsHelper` | OD | t r s | ok -s | ok | BS:2462 |
| `prerig.pivot` | `block.pivotHelper` (`addPivot`) | OD | t r s CV | **LOST** [checked] | **LOST** [checked] | segment:1452, 1518 |
| `prerig.pivot.<link>` | `pivotBack/Front/Left/Right/Center/Tilt/Spin/Ball` on it | OD | t r s CV | **LOST** [checked] | **LOST** [checked] | segment:1473-1511 |

The pivots are added to `prerigHandles`, then the list is replaced (segment:1518). `controls_get` looks for `pivotHelper` only on listed handles.

### Settings that change the handle set

`numShapers` (min 2), `numSubShapers` and its datList, `numControls`, `numJoints` (equal to `numControls` makes helpers follow handles),
`ikMidControlNum`, `addCog`, `addPivot` (`none:simple:wobbleAdd:wobbleOnly:ballRotate`), `ikSetup=bezier` with `ikSplineBezierMode=prerig`.
`ikBase`, `ikEnd` change where the ik handles start, not how many there are.

### Attrs and lists

- `numSubShapers` has no effect once its datList is long enough; form only adds missing entries. [checked]
- `loftList` is checked only with `loftSetup=loftList`. `nameList` holds the first and last names.
- Changing `numJoints` on a built block needs the joint helpers rebuilt before skeleton. [reported]

### Extra authored nodes

None.

### New tags needed

None.

### Test rows

1. `simple` (2 shapers, 3 subs, 4 controls, 6 joints). 2. `numShapers=3 numSubShapers=0 numControls=3 numJoints=3`. 3. `spineUp`. 4. `spineSwim`.
5. `ikMidControlNum` 0, 1, 3. 6. `ikSetup=bezier ikSplineBezierMode=prerig ikMidControlNum=1`. 7. `addPivot` simple, wobbleOnly, wobbleAdd,
ballRotate. 8. `buildEnd=dag`.

**Build crash.** `numControls=1` divides by zero at prerig (segment:1279). [checked]

## handle

### Roles

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| `define.start` | `block.defineStartHelper` | OD | s | ok | ok | handle:714 |
| `define.end`, `define.aim` | `block.defineEndHelper`, `block.defineAimHelper` | A | t | ok | ok | handle:747 |
| `define.up` | `block.vectorUpHelper` | A | r | ok | ok | BU:11340 |
| `form.shape` (not `shapers`) | `block.formHandles[0]` | OD | t r s CV | ok -CV | ok -CV | handle:1131 |
| `form.proxy` (not `shapers`) | `block.formHandles[1]`, also `block.proxyHelper` | OD | t r s, verts | ok -verts | ok -verts | handle:1170 |
| `form.main[i]` (`shapers`) | `block.formHandles[i]` | OD | t r s | ok | ok | BU:7963 |
| `form.main[i].loft` | `form.main[i].loftCurve` | OD | t r s CV | ok -CV -loft | ok | BU:5439 |
| `form.main[i].sub[j]` | `form.main[i].subShapers[j]` | OD | t r s CV | ok -CV | ok | BU:8425 |
| `form.orient` (`shapers`) | `block.orientHelper` | A | rz | ok | ok | BU:8034 |
| `prerig.jointHelper` | `block.jointHelper` | OD | t r s | ok -s | ok | handle:1303 |
| `prerig.pivot` | `block.pivotHelper` | OD | t r s CV | ok -s -CV | ok -CV | handle:1348 |
| `prerig.pivot.<link>` | `pivotBack/Front/Left/Right/Center/Tilt/Spin/Ball` on it | OD | t r s CV | ok -s -CV | ok -CV | handle:1373-1410 |
| `prerig.scalePivot` | `block.scalePivotHelper` | OD | t r s | ok -s | ok | BS:951 |
| `prerig.cog`, `.shape` | `block.cogHelper`, then `.shapeHelper` | OD | t r s CV | ok -s -CV | ok -CV | handle:1424 |
| `prerig.shape` (`snapPoint`) | `block.shapeHelper` | OD | t r s CV | ok -s -CV, see below | same, s kept | handle:1292 |

- `prerig.shape` is found only through the block's own prerig entry. It is **LOST** when `hasJoint` and `addScalePivot` are both off. [checked]
- The tilt, spin and ball pivots are saved here, unlike limb and segment, because this block does not replace the list afterwards. [checked]

### Settings that change the handle set

`blockProfile=snapPoint` (no define or form handles), `proxyShape` (`cube:sphere:cylinder:cone:torus:shapers:geoOnly`; `shapers` gives a handle
chain), `numShapers`, `numSubShapers` and its datList, `hasJoint`, `addPivot` (as segment), `addScalePivot`, `addCog`. `addAim` only shows or hides.

### Attrs and lists

- `numSubShapers`: form adds missing entries and never trims. `loftList` is trimmed or filled only with `loftSetup=loftList`. [checked]
- `proxyVis` and `proxyLock` are created at form, so setting them earlier fails. [reported]

### Extra authored nodes

**Added proxy geo**: `block.proxyMeshGeo[]` under the proxy geo group, nested, with shading. Not in the scene or file data [checked]. Duplicate and
mirror copy it through `blockDuplicate_post` (handle:552). `rebuild` does not call that hook and deletes the source block first, so the geo is
lost [checked].

### New tags needed

None for handles. Added geo pieces have no key beyond list order and parent.

### Test rows

1. `basicShape`, `hasJoint` on and off. 2. `snapPoint`, `hasJoint` on and off. 3. `formShape`. 4. `proxyShape=shapers numShapers=2 numSubShapers=0`.
5. Each `addPivot` value. 6. `addCog=1 addScalePivot=1`. 7. `geoOnly` with nested geo. 8. `basicShape` with added geo.

The `box` profile sets `proxyShape` twice and the last value is `None`, so it does not build shapers. No build crash found.

## head

### Roles

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| `define.aim`, `define.start` | `block.defineAimHelper`, `block.defineStartHelper` | A | t | ok | ok | head:1127 |
| `define.end` | `block.defineEndHelper` | A | t s | ok | ok | head:1078 |
| `define.up`, `define.rp` | `block.vectorUpHelper`, `block.vectorRpHelper` | A | r | ok | ok | BU:11755 |
| `define.box` | `block.bbHelper` | OD | t r s | ok | ok | head:675 |
| `form.head` | `block.formHandles[0]` | A | t r s | ok | ok | head:950 |
| `form.main[i]` | `block.formHandles[1+i]` (`neckBuild`) | OD | t r s | ok | ok | head:1042 |
| `form.main[i].loft` | `form.main[i].loftCurve` | OD | t r s CV | ok -CV -loft | ok | BU:5439 |
| `form.main[i].sub[j]` | `form.main[i].subShapers[j]` | OD | t r s CV | ok -CV | ok | BU:8541 |
| `form.orient` | `block.orientHelper` | A | rx ry | ok | ok | head:866 |
| `form.orientNeck` | `block.orientNeckHelper` | A | rz | **LOST** [checked] | **LOST** [checked] | head:1030 |
| `prerig.settings` | `block.settingsHelper` | OD | t r s | ok -s | ok | head:1212 |
| `prerig.jointHelper[i]` | `block.jointHelpers[i]` | OD | t r; `param` on a bezier | ok -param | ok -param | head:1223, 1797 |
| `prerig.handle[i]` | `block.prerigHandles[i]` (`neckBuild`) | OD | t r s | ok -s | ok | head:1403 |
| `prerig.ik.start`, `.end` | `block.ikStartHandle`, `block.ikEndHandle` | OD | t r `param` | ok -param | ok -param | head:1440-1500 |
| `prerig.ik.mid[i]` | `PN.ikMidHelpers[i]` | OD | t r `param` | **LOST** [checked] | **LOST** [checked] | head:1529 |
| `prerig.bezier.tangent[i]` | `PN.bezierPrerigHandles[i]` | OD | t | ok | ok | BEZ:691 |

With `neckBuild` off, `prerigHandles` and `jointHelpers` hold the same node. Joint helper loft curves are hidden and aimed by the build (head:1785);
treat them as derived.

### Settings that change the handle set

`neckBuild`, `neckShapers` (min 2), `neckSubShapers` (0 = none), datList `numSubShapers` (overrides it per pair), `neckControls`, `neckJoints`,
`ikMidControlNum`, `neckIK=bezier` with `ikSplineBezierMode=prerig`. `proxyType` and `proxyShape` change the proxy geo.

### Attrs and lists

- `loftList`: form always fills it to `neckShapers` (head:959). Entries past the profile's count are lost on duplicate. [checked]
- `neckSubShapers_i`: written with one entry too few (head:777) and never read by the form build. Do not save it. [checked]
- `neckSizeX/Y/Z` are driven by the define end until form, so setting them at define fails. [reported]
- `baseSize` is rewritten from `baseDat` at define. [reported]

### Extra authored nodes

**Head proxy geo**: `block.headMeshProxy[]` under `block.headGeoGroup`. Added or replaced geo is lost on every path. Form always rebuilds the default,
and head has no duplicate hook. [checked]

### New tags needed

None.

### Test rows

1. `box`. 2. `simple`. 3. `neck short`. 4. `neck long`. 5. `neckShapers=4 neckSubShapers=0`. 6. `neckShapers=3 neckControls=3 ikMidControlNum=2` with
`neckIK=bezier ikSplineBezierMode=prerig`. Add custom head geo in row 2. No build crash found.

## eye

### Roles

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| `define.irisPos` | `block.irisPosHelper` | OD | t r s | ok with lids. **LOST** with `lidBuild=none` [checked] | same | eye:586, 846 |
| `define.lidOrient` | `block.eyeLidOrientHelper` | A | t r s | ok | ok | eye:808 |
| `define.<tag>` | `block.defineSubHandles[]` by `handleTag`: `upr lwr inner outer` and each + `End` | OD | t r | ok | ok | eye:769, 844 |
| `define.surface` | `block.bbHelper` | OD | t r s CV | **LOST** [checked] | **LOST** [checked] | BS:2611 |
| `define.eye` | `block.<side>EyeHelper` | OD | t r s | **LOST** [checked] | **LOST** [checked] | BS:2633 |
| `define.pupil`, `define.iris` | `block.pupilHelper`, `block.irisHelper` | OD | sx sy | **LOST** [checked] | **LOST** [checked] | BS:2693 |
| `form.<tag>` | `block.formHandles[]` by `handleTag`, e.g. `uprContact_0` | OD | t r | ok | ok | eye:1137, 1231 |
| `prerig.root` | `block.rootHelper` | OD | t r | ok | ok | eye:1322 |
| `prerig.pupil.shape`, `prerig.iris.shape` | `PN.pupilDirectShape`, `PN.irisDirectShape` | OD | t r s | ok -s | ok | eye:1380 |
| `prerig.pupil.joint`, `prerig.iris.joint` | `PN.pupilJointHelper`, `PN.irisJointHelper` | OD | t r | **LOST** [checked] | **LOST** [checked] | eye:1350, 2513 |
| `prerig.eyeOrient` | `block.eyeOrientHelper` | A | t r | ok | ok | eye:1407 |
| `prerig.settings` | `block.settingsHelper` | OD | t r s | ok -s | ok | eye:1453 |
| `prerig.lidRoot` | `block.lidRootHelper` | OD | t r | ok | ok | eye:1618 |
| `prerig.lid.<tag>`, `.joint` | `block.<tag>LidHandle`, then `.jointHelper`; tags `upr lwr uprFanCenter lwrFanCenter` | OD | t r | ok | ok | eye:1504, 1523 |
| `prerig.lid.<list>[i]` (full) | `PN.{upr,lwr}Lid{Inner,Center,Outer}{PrerigShapes,PrerigHandles,JointShapes,JointHelpers}[i]` | OD | t r s | ok -s | ok | eye:2040, 2243 |
| `prerig.lid.anchor.*` (full) | **No unique link**; only a place in `block.prerigHandles` | OD | t r | ok | ok | eye:1808 |
| `prerig.scalePivot` | `block.scalePivotHelper` | OD | t r s | ok -s | ok | eye:2390 |

- **Pupil and iris joint helpers are lost, which the dig missed.** Only the shape goes into `prerigHandles` (eye:1380). It points at its joint helper
  through `dagHelper`, which `controls_get` does not follow. Skeleton places the joint from that helper (eye:2513). [checked]
- The rig reads `bbHelper` and `irisPosHelper`, so those losses reach the rig. [reported]

### Settings that change the handle set

`lidBuild` (`none:clam:clamSimple:full`), `numLidUprShapers` and `numLidLwrShapers` (min 3), `numConLids` (odd for full), `numLidUprJoints`,
`numLidLwrJoints`, `pupilBuild` and `irisBuild` (`none:shape:joint:blendshape`), `ikSetup`, `buildEyeOrb`, `lidFanUpr` (also decides the lower
fan), `addScalePivot`.

### Attrs and lists

- **`lidJointDepth` is overwritten at prerig on a full lid** (eye:1705), after load has set it. Set it again after prerig. [checked]
- `nameList` only. No count lists. No shape data for this type.

### Extra authored nodes

None before rig. The rig also depends on an `eyeMain` block with the same `blockParent`, which is not wired.

### New tags needed

Full-lid anchors. For existing blocks, `cgmName` + `cgmPosition` + `cgmDirection` tell them apart (eye:1786); `cgmName` alone does not, because both upper
corners are `lidCorner`. [checked]

### Test rows

1. `simpleEye`. 2. `lidBuild=none`, everything else off. 3. `clamSimple`. 4. `lidBuild=clam`. 5. `ballLid` with `addScalePivot=1 lidFanUpr=single`.
6. Full, `numConLids=1`, 3 upper and 7 lower shapers, 3 and 4 joints. 7. `nonSphereLid`.

**Build crash.** Full lid with an even `numConLids`: the split has no `center` entry (`math_utils.py:716`) and prerig reads it without a check
(eye:2055). [checked]

## eyeMain

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| Block placement | The block | A | t r, `blockScale` | ok | ok | eyeMain:127 |

- **Handle-set settings**: none. `numSpacePivots` affects the rig only.
- **Attrs**: `baseSize`, `numSpacePivots`, `attachPoint`, `side`, `buildSDK`, `controlOffset`. No ordering or overwrite problem found. No datLists.
- **Extra nodes**: none before rig. **New tags**: none. **Losses**: none found. [reported]
- **Test row**: `side=center numSpacePivots=0`. Loading logs "No define data" errors, which are harmless.

## muzzle

### Roles

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| `define.<tag>` | `block.defineSubHandles[]` by `handleTag` | OD | t r s | ok in define only. **LOST** once formed [checked] | same | muzzle:1727, 3496 |
| `form.<tag>` | `block.formHandles[]` by `handleTag` | OD | t r s | ok | ok | muzzle:3603 |
| `prerig.<tag>.shape` for `jawUpr jaw muzzle noseBase` | `PN.{tag}ShapeHelper` | OD | t r s | ok -s | ok | muzzle:3872, 3927, 4141, 4232 |
| `prerig.<tag>.dag` for the same four | `PN.{tag}DagHelper` | OD | t r | **LOST** [checked] | **LOST** [checked] | muzzle:3871, 3926, 4144, 4235 |
| `prerig.<tag>.shape`, `.dag` for `tongue teethUpr teethLwr` | `PN.{tag}ShapeHelper`, `PN.{tag}DagHelper` | OD | t r s | **LOST** [checked] | **LOST** [checked] | muzzle:3956-4030 |
| `prerig.mouthMove.dag`, `.shape` | `PN.mouthMoveDag`, then `.shapeHelper` | OD | t r s | **LOST** [checked] | **LOST** [checked] | muzzle:4654 |
| `prerig.<tag>.shape`, `.dag` for chin, nose tip, nostril, cheek, smile, sneer | `PN.{tag}ShapeHelper`, `PN.{tag}DagHelper` | OD | t r s | ok -s | ok | BS:2321 |
| `prerig.<tag>.anchor` for the same | **No unique link** | OD | t r | ok | ok | BS:2290 |
| `prerig.lip.anchor.*` | **No unique link** | OD | t r | ok | ok | muzzle:4737 |
| `prerig.lip.<list>[i]` | `PN.{upr,lwr}Lip{Left,Center,Right}{PrerigShapes,PrerigHandles,JointShapes,JointHelpers}[i]` | OD | t r s | ok -s | ok | muzzle:4943, 5134 |

- **Define handles.** `form()` calls `create_defineHandles` without `statePlug`, so the form handles replace `block.defineHandles` and the
  `define{Tag}Helper` links. `defineSubHandles` still holds the real ones. After form, the saved `define` section is a second copy of the form
  handles. Loading it onto a fresh block puts form positions on define handles, by index when no name matches. [checked]
- The four `DagHelper` nodes are in `block.jointHandles`, a list `controls_get` never reads. Skeleton places joints from them.

### Settings that change the handle set

| Setting | Values |
|---|---|
| `defineProfile` | `human:muzzle:beak:muppet:dragon` |
| `jawLwrSetup` / `jawUprSetup` | `none:simple:slide` / `none:simple` |
| `lipSetup`, `noseSetup`, `muzzleSetup` | `none:default`, `none:simple`, `none:dag:joint` |
| `chinSetup`, `cheekSetup`, `sneerSetup`, `tongueSetup` | `none:single` (`cheekSetup` also lists `double`, which raises) |
| `cheekUprSetup`, `smileSetup` | `none:single:lineSimple`; counts from `numUprCheek`, `numSmile` |
| `teethUprSetup`, `teethLwrSetup`, `mouthBagSetup` | `none:simple`, `none:simple`, `none:define` |
| `numJointsNoseTip`, `numJointsNostril`, `numJointsLipUpr`, `numJointsLipLwr`, `numConLips` | Counts; an odd number adds a centre handle |
| `numLipShapersUpr/Lwr`, `numLipOverSplit`, `numLipUnderSplit`, `numBridgeSplit` | Form handle counts and tags |

### Attrs and lists

- All of the above must be set before define. Loading onto an existing define block without a redefine keeps the old handles. [reported]
- `jointRadius` of exactly 1.0 is replaced at define (muzzle:976). [checked]
- Form tags such as `overJoin_0_1` are positions. After a count change the same tag means another place. No datList matters.

### Extra authored nodes

**Teeth geo**: `block.teethUprMeshProxy[]`, `block.teethLwrMeshProxy[]`, in groups parented under a form handle. Not saved, not copied by duplicate, and
deleted when form is deleted. [checked]

### New tags needed

- Anchors: the feature anchors and the lip anchors. For existing blocks, a feature anchor sits directly before its shape in `prerigHandles`
  (BS:2321). Lip anchors can be told apart by `cgmType=preAnchor`, `cgmName` and `cgmDirection`. [checked]
- Define handles do not need a tag. Read `defineSubHandles`, or fix the form call.

### Test rows

Base (M1): `defineProfile=human muzzleSetup=dag jawLwrSetup=simple jawUprSetup=simple lipSetup=default noseSetup=simple numJointsNoseTip=1
numJointsNostril=1`, chin, cheek, upper cheek, smile, sneer and tongue `single`, both teeth `simple`, `mouthBagSetup=define`, 3 lip joints each,
`numConLips=3`.
M2: + `cheekUprSetup=lineSimple numUprCheek=3 smileSetup=lineSimple numSmile=3`. M3: + 4 lip joints each, `numConLips=5`.
M4: jaw and lips only. M5: `muzzleSetup=joint`. Add teeth geo in M1.

**Build crashes.** `lipSetup=none` at prerig: reads the lip and gum curves without a check (muzzle:3789) [checked]. `defineProfile` muzzle or beak: define stops,
no handles (muzzle:1022) [checked]. `noseSetup` without a jaw, and `mouthBagSetup` without lips, at define [reported]. `smileSetup=lineSimple` at skeleton
unless `cheekUprSetup` is also `lineSimple`, because the wrong variable is tested (muzzle:5530) [checked].

## brow

### Roles

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| `define.<tag>` | `block.defineHandles[]` by `handleTag` (25) | OD | t r s | ok | ok | brow:454 |
| `form.<tag>` | `block.formHandles[]` by `handleTag` | OD | t r s | ok | ok | brow:753, 835 |
| `prerig.anchor.center`, `.left[i]`, `.right[i]` | `PN.browCenterAnchors[0]`, `PN.browLeftAnchors[i]`, `PN.browRightAnchors[i]`; i = start, mid, end | OD | t r | ok | ok | brow:1121, 1130 |
| `prerig.anchor.temple.left`, `.right` | **No link and in no list** (`controlTemple`) | OD | t r | **LOST** [checked] | **LOST** [checked] | brow:1073-1130 |
| `prerig.<list>[i]` | `PN.brow{Center,Left,Right}{PrerigShapes,PrerigHandles,JointShapes,JointHelpers}[i]` | OD | t r s | ok -s | ok | brow:1335-1338 |

Nothing reads the temple anchors after they are built, so the loss has little effect today. [reported]

### Settings that change the handle set

`formBrowNum`, `formForeheadNum` (form lines), `numBrowJoints` (per side), `controlTemple`. `browType` (`full:split:side`): full and split give the same
handles. `buildCenter` and `numBrowControl` change none.

### Attrs and lists

- `jointRadius` above a quarter of the block size is reduced at define (brow:277). [checked]
- **Prerig locks the block's `blockScale`, translate and rotate** (brow:980) [checked]. Placement must be set before prerig. The file save moves the block to
  the origin to measure it. What that does on a locked block is unknown until tested in Maya.
- Form tags are line positions, so they shift when a count changes. `nameList` is not used for names.

### Extra authored nodes

None.

### New tags needed

Temple anchors, left and right. For existing blocks: `cgmName=browTemple` with `cgmDirection`. [checked]

### Test rows

B1: `browType=full formBrowNum=1 formForeheadNum=1 numBrowJoints=3 controlTemple=0 buildCenter=joint`.
B2: `browType=split formBrowNum=0 formForeheadNum=0 numBrowJoints=5 controlTemple=1 buildCenter=none`.

**Build crash.** `browType=side` makes no define handles, so form fails. [reported]

## master

### Roles

| Role | Wiring | Kind | Data | Scene | File | Ref |
|---|---|---|---|---|---|---|
| Block placement | The block, also `block.prerigHandles[0]` | A | t r, `blockScale` | ok | ok | master:408 |
| `prerig.rootMotion` | `block.rootMotionHelper` (`addMotionJoint`) | OD | t r s CV | ok -s -CV | ok -CV | BS:1505-1509 |
| `prerig.controlVis`, `prerig.controlSettings` | `PN.controlVis`, `PN.controlSettings` | OD | t | **LOST** [checked] | **LOST** [checked] | master:494-534 |

Prerig looks for the two helpers on the block but links them on `prerigNull`, so it always makes new ones and moves them to the default. [checked]

- **Handle-set settings**: `addMotionJoint`. `numSpacePivots` and `numPuppetSpaces` affect the rig only.
- **Attrs**: `controlOffset` is recalculated if it equals .9999, or on resize [reported]. No datLists.
- **Extra nodes**: none. **New tags**: none. **Build crash**: none found.
- **Test rows**: `addMotionJoint=True`; `addMotionJoint=False`. Move both helpers in each.

## Legacy types

| Type | State | Data |
|---|---|---|
| hand | In the menu, but define only. Last changed 2022 | `define.<tag>` by `handleTag`, saved and restored. Drivers and finger blocks are not carried by duplicate. Rebuild Drivers resets tuned scale lists [reported] |
| doodad | Not in the menu. Cannot reach prerig: uses `_factory`, which is never set | Block placement and attrs only [reported] |
| example | Template. Same `_factory` problem | None |

Leave these out of the new format, apart from block placement and settings.

## Fit with per-type declarations

A declaration is `{role -> wiring path, channels, extra attrs}` plus hooks. Most roles fit. These need more:

| Type | Why | What it needs |
|---|---|---|
| muzzle, eye (full lid), brow (temple) | Some nodes have no wiring path | A build tag, plus a fallback for old blocks |
| muzzle | The define list is overwritten by form | Declare `defineSubHandles`; drop the false `define` data when converting old data |
| handle, head, muzzle | Artist geo | A geo hook: capture or copy, then apply. Muzzle teeth geo must survive form being deleted |
| limb, eye | The build overwrites an authored attr | Set again after a named state: `jointRadius` after form, `lidJointDepth` after prerig |
| limb, segment, head | `param` and position both place the handle | Set `param` before position |
| brow | The block is locked at prerig | Set placement before prerig |
| handle, head, limb, segment | Roles depend on settings | The declaration must be a function of the block, not a fixed table |
| eye, brow, muzzle | Handles track surfaces | Restored positions may not hold. Test in Maya |

## Where the digs disagree or were refuted

| Claim | Result |
|---|---|
| eye: pupil and iris joint helpers are saved | **Refuted.** Only the shapes are listed. New loss [checked] |
| eye: every prerig handle has unique wiring through the `PN` lists | **Refuted** for full-lid anchors [checked] |
| eye: fan and clam joint helper positions are lost to a constraint | **Refuted.** The constraint is on the parent group, so the helper keeps its offset (eye:1540) [checked] |
| head: joint helpers always have a `param` that is lost | **Refuted.** Only with the prerig bezier; otherwise none is made (head:1731) [checked] |
| head: joint helpers always point back to the block | **Partly.** Only with `neckBuild` off [checked] |
| master: `rootMotionHelper` is lost because it is recreated | **Partly.** Pose is saved, CVs are not [checked] |
| handle: `snapPoint` shape is lost with `hasJoint` off | **Partly.** Only if `addScalePivot` is also off [checked] |
| eye: whether `addScalePivot` returns the block was open | **Settled: yes.** The factory's handle is the block (eye:1262, BS:951) [checked] |
| platform dig: `jointHelper`, `handle` and `shapeHelper` are followed only with `getExtra` | **Refuted.** Always followed for prerig (BU:6778) [checked] |
| limb: loft translate that sums to 0 is lost | **Refuted.** World position is always saved [checked] |
| Several: joint helper offset is lost because of int and str keys | The bug is real, but the helpers are also listed as controls, so their pose is restored [checked] |
| Main inventory: `duplicate` copies `nameList` | **Refuted.** It reconnects the new block's own list [checked] |
| Several: file load ignores all datLists | **Partly.** `numSubShapers` is applied through `shape` [checked] |
| platform dig: a limb `byKey` hook may hide losses | **Refuted.** No block module defines `blockDat_prerigByKey` [checked] |
| segment: `numSubShapers` may be lost on duplicate, like `loftList` | **Refuted.** `duplicate` copies it (BU:4640) [checked] |
