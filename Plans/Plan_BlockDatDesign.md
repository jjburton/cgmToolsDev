# Plan: blockDat, complete design

**Status**: Draft for Josh's review, 2026-12-29. Nothing implemented, nothing run in Maya.
Replaces the 2026-12-29 duplicate proposal that used to be `Plan_BlockDatDuplicate.md` (stable keys in five small patches; in git history).
Evidence: [Plan_BlockDatInventory.md](Plan_BlockDatInventory.md) (shared code) and
[Plan_BlockDatInventory_Types.md](Plan_BlockDatInventory_Types.md) (each block type).
**[V]** marks a choice the Maya validation can still change.

Scope: every live block type, the three data types (blockDat, blockConfig, shapeDat), their UIs, and the data buffered on blocks in the scene. Limb goes first because its settings change the handle set the most. The design is not limb-specific.

## Goal

Rebuild any block from its saved data and get back what the artist authored, in every place that saves, loads, duplicates, rebuilds or
mirrors a block. Where something cannot be restored, say so by name.

## Why the current code cannot be patched into this

- Handles are identified by node name or list position. Names change on rename; positions shift when a count changes.
- One shared function, `controls_get`, decides what a block's data is. It does not know about data that only one block type has, so that
  data is lost without a message.
- Scene save, file save, shape data and mirror each collect and apply poses in their own way. A fix in one misses the others.
- Load warnings are discarded, so losses stay hidden.

## The design in brief

1. **Snapshot**: one plain dict per block, relative to the block, with a schema version. The scene attr and the file hold the same dict.
2. **Roles**: each saved item has a key that says what it is (`form.main.start.loft`), found through the block's wiring, never its name.
3. **Declarations**: each block module lists its roles and what to save for each. Shared roles are declared once.
4. **One flow**: `capture`, then `transform` (rename, mirror, convert old data), then `apply`, then `verify`. Every feature uses it.
5. **Report**: every item ends as applied, skipped with a reason, or different after load.

## 1. Snapshot

```
schema      1
kind        'blockSnapshot'
blockType, state
identity    cgmName, side, position, nameModifier, nameRoot {mode, value}
profiles    blockProfile, buildProfile, shapeProfile
placement   world position, world orient, blockScale
settings    {attr: value}                 enums as strings
lists       {nameList, loftList, rollCount, numSubShapers, ...}
roles       {role: record}
extras      {hook name: data}             e.g. proxy geo
links       {blockParent, ...}            name and block type, for lookup only
```

A record holds only what its declaration asks for, and only channels that were free when saved:

| Field | Content |
|---|---|
| `pos`, `orient` | Relative to the block, computed from matrices. The block is never moved to measure it |
| `scale` | Local |
| `local` | Local translate and rotate, kept because relative values alone may not survive non-uniform parent scale **[V]** |
| `attrs` | Authored attrs on the handle, such as `param` |
| `shapes` | Per curve: object-space CVs, degree, form |

- `roles` and `lists` use string keys only, so the dict is the same in memory, on the attr and in a file.
- All values are saved, not only edited ones. Build defaults can change between tool versions, and a saved block should not.
- Derived nodes are not saved.

## 2. Roles

A role is `<state>.<group>.<place>[.<part>]`:

| Role | Found through |
|---|---|
| `define.<tag>` | Define handle's `handleTag` |
| `form.main.lever`, `.start`, `.mid.0`, `.end` | Block `formHandles` |
| `form.main.start.loft` | That handle's `loftCurve` |
| `form.main.start.sub.0` | That handle's `subShapers` |
| `form.pivot.<link name>` | Pivot helper message links |
| `prerig.main.<place>`, `prerig.jointHelper.<place>`, `prerig.settings`, `prerig.cog` | Prerig lists and links |

Rules:

- **Start and end are named, not numbered**, so a count change keeps them matched. Mid items match by number only when the counts agree;
  otherwise they keep the build's default and are reported.
- **Pivots use the link name, not `cgmName`.** On limb, the ball and centre pivots share the name `ball`.
- **Wiring is the only source.** A role is not also stamped on every node, because two records of one fact can disagree.
- **Where no unique wiring exists, the build adds it.** Known cases: muzzle lip and feature anchors, eye full-lid
  anchors, brow temple anchors. The other types need none. Muzzle define roles use `defineSubHandles`, because its form step overwrites
  `defineHandles`.
- **The block is never one of its own roles.** Today handle, head and eye can return it as a prerig control.
- Blocks built before that change get a type-specific fallback, and the report says the fallback was used.

## 3. Block declarations

Each block module has one function that returns its role entries for the current settings. A shared helper supplies the common ones.

```python
def blockDat_roles(self):
    l_roles = BLOCKDAT.roles_common(self)
    l_roles.append({'role': 'form.pivot.pivotTilt', 'path': ['form.pivot.main', 'pivotTilt'],
                    'channels': 'tr', 'shapes': True})
    return l_roles
```

| Entry field | Meaning |
|---|---|
| `role`, `path` | Key, and the links that lead to the node |
| `channels` | Which of translate, rotate, scale are authored |
| `attrs`, `shapes` | Handle attrs to save; whether CVs are authored |

A module can also declare:

- `settingsLate`: block attrs the build overwrites, set again after a named state: limb `jointRadius` after form, eye `lidJointDepth` after
  prerig.
- `extras`: a named get/set pair for data that is not a handle. Handle, head and muzzle geo need one; geometry policy is
  decision 4.

These are module functions, not new `mClass` methods. Role names used by several types belong in `shared_data.py`.

**Safety net:** the validator walks all wiring without using declarations, so a handle someone forgets to declare shows up as undeclared.

## 4. The flow

**capture(mBlock)** reads the block and returns a snapshot. It changes nothing in the scene.

**transform(snapshot)** changes data, never nodes:
- *Rename*: sets `cgmName` and matching `nameList` entries. Only whole name parts are replaced; today's substring replace would turn
  `forearm` into `foreleg` when `arm` becomes `leg`.
- *Mirror*: flips side, side-based enums, and positions.
- *Convert*: turns old data into the current schema.

**apply(mBlock, snapshot)** in this order:
1. Check block type and schema. Stop before touching anything if they do not fit.
2. Set identity, settings and lists. Lists come before form, because form reads them.
3. Set placement.
4. For define, form, then prerig, up to the target state: build it, resolve roles, apply records parents first (handle attrs such as
   `param` before position), repeat until the values hold or three passes are done.
5. Set `settingsLate`, run `extras`.
6. Verify: capture again, compare by role, return the report.

Placement comes before the build so nothing has to move the block afterwards. Brow needs this order, since it locks the
block at prerig. Today's file load builds at the origin instead. **[V]**: test on
rotated and scaled blocks.

| Feature | Uses |
|---|---|
| Save and load on the block | capture, write attr / read attr, apply |
| Save and load file | capture, write file / read file, apply |
| Duplicate | capture, rename, create block, apply |
| Rebuild | capture, write a temp copy, rebuild, apply |
| Mirror create and push | capture, mirror, apply |
| Shape data | capture and apply limited to form roles |
| Block config | capture or apply for each block, plus the links between them |

**Mirror moves last.** Today's `controls_mirror` pairs handles by index and holds per-control rules this design has not fully mapped. It keeps
its own maths, but takes its pairs from roles, until validation shows the snapshot route gives the same result. **[V]**

**Failure part way:** a duplicate is left in place and reported. For rebuild and load onto an existing block, the starting snapshot is
written to a temp file first and its path is logged.

## 5. Report

`apply` returns a result and prints one summary line, then one line per problem:

```
blockDat apply | L_arm_limb | applied 41 | skipped 2 | different 1
  skipped    form.main.mid.1       saved 3 mids, block has 2
  different  prerig.settings       scale y: saved 1.40, now 1.00
```

- Skipped or different items are warnings. Nothing is dropped silently.
- Default is to load what matches and report. A `strict` option raises instead, for tests.
- Long loads show the cancellable Maya progress bar.

## 6. Storage and old data

- **File:** JSON, same `.cgmBlockDat` extension. The base class already supports JSON (`cgm_Dat.py`); `BlockDat` currently uses its older
  config format.
- **Scene:** a new string attr, `blockSnapshot`. The old `blockDat` attr is left as it was.
- **Reading old data:** two converters, one for the scene layout and one for the file layout. Old data has no roles, so its lists are matched
  through a frozen copy of today's collection order, then by name, then by index. The report marks the result as converted.
- **Old files are never rewritten.** Saving makes a new file, or asks before replacing one.
- Old config files are reportedly decoded with `eval`, which can run code from a crafted file. The converter should parse literals only.
- If an older tool version saves `blockDat` after `blockSnapshot` was written, the snapshot is stale. It stores a hash of the old attr so load
  can detect that and ask.

## 7. Buffers, blockConfig, shapeDat and the UIs

Added after Josh confirmed these are part of the design. Read from code only; the UI layout itself needs its own pass with Josh.

### Where a snapshot can live

There are three places today, and an artist cannot easily tell which one a button uses:

| Place | Today | In the design |
|---|---|---|
| **On the block** (scene buffer) | `blockDat` attr, written by save, duplicate, mirror and others. Nothing marks it as out of date | `blockSnapshot` attr. Same dict as the file, plus when it was saved and from what |
| **In the open UI** (working copy) | `uiDat.dat`, filled from a block or a file, lost when the window closes | Same role. Shows its source and whether it has unsaved changes |
| **On disk** | `.cgmBlockDat`, `.cgmBlockConfig`, `.cgmShapeDat` | Same extensions, new schema |

- All three hold the same snapshot, so moving data between them is a plain copy with no conversion.
- **The scene buffer is a restore point, not the source of truth.** The live block is. Duplicate, rebuild and mirror capture fresh data and do
  not depend on the buffer.
- State changes do not save the buffer automatically, so a bad build cannot replace a good restore point. See decision 7.
- "Out of date" is worked out by comparing the buffer with the live block when a UI asks, not tracked all the time.

### What each data type becomes

- **blockDat:** one snapshot.
- **shapeDat:** a snapshot holding only form roles and shape settings, not a separate format. It can be applied to a different block, so it uses
  start, mid and end roles, and spreads mids when counts differ. That is today's purpose of shapeDat's relative data and lever offsets, and
  is the one place that interpolates instead of leaving mids at default. **[V]**
- **blockConfig:** an ordered list of snapshots plus the links between them. Today a parent is looked up by name, which can pick the wrong block
  after a rename or when a name is already in the scene. The new config gives each entry an ID and stores parent and mirror links by ID.
  Parents outside the config are still found by name, and reported when missing.

Creating a config makes all blocks first, then links them, then applies each snapshot, so order in the list cannot break a parent.

### UI changes

All three windows share one base (`MRSDat.ui`) and would share these:

- **Source line:** which block or file the data came from, when, its schema, and unsaved changes.
- **Preview before applying:** what will match, be skipped or change, from the same report `apply` uses.
- **Result after applying:** the report in the window, with a way to select the handles it names. Today errors go only to the Script Editor.
- **Clear actions:** Block to UI, UI to Block, Block to Buffer, Buffer to Block, Open, Save.
- **What to load:** settings, placement, define, form, prerig, shapes, as choices that map directly to `apply` options.

| UI | Specific to it |
|---|---|
| BlockDat | Buffer view: compare buffer, live block and file |
| BlockConfig | Add, remove, reorder and update entries; show parent and mirror links; create one or all |
| ShapeDat | Apply to several blocks; show how start, mids and end will map |

UI code only calls `capture`, `transform`, `apply` and file read/write. It holds no data rules of its own.

### Faults seen in this code

- **BlockConfig Update looks broken.** `uiFunc_update` writes to `dat['config'][idx]`, but entries now live in `dat['blockEntries']`, and saving
  reads only those. The update would fail or not be saved. Verify in Maya.
- `ShapeDat.set` calls `dat_set`, which the platform dig reports is not defined. The UI calls `shapeDat_set` directly, so artists do not hit it.
- shapeDat supports only limb, segment, handle and head. Declarations would let any type with form roles use it.

## Alternatives considered

| Choice | Alternative | Why not |
|---|---|---|
| Roles from wiring | Better name matching | Names are what rename changes. Every new naming feature would need another rule |
| Roles from wiring | A unique ID stamped on each node | An ID does not survive a rebuild, so it cannot match a new block's handles |
| Per-block declarations | Extend `controls_get` | It also feeds mirror and other callers, and list order is part of old data. Adding to it changes both |
| Per-block declarations | Save every wired node automatically | Cannot tell authored from derived, so loads would fight constraints. Good for the validator, not for saving |
| One format | Keep scene and file separate (the earlier proposal) | Its concern was mixing world and relative values. A version number and converters answer that; two formats keep two sets of bugs |
| Relative values | World values | A saved file could not be placed elsewhere without the original transform |

## What validation can still change

| Question | If it goes the other way |
|---|---|
| Do relative values restore exactly under scaled or constrained parents? | Use `local` for those roles |
| Do handles attached to surfaces (eye, brow, muzzle) hold restored positions? | Save the surface parameter instead of position |
| Does building in place match building at the origin? | Build at the origin, then place |
| Is each reported loss real? | Drop or correct the declaration |
| Is data outside the inventory also lost? | Add roles before the declarations are fixed |
| Does mirror through roles match today's mirror? | Mirror keeps its own maths for good |

Finalise after limb, muzzle and one surface-attached face block (eye or brow) have been validated. Muzzle is the hardest test of roles.

## Risks

- **Older tools cannot read new data.** New files fail in tools from before the rework. New scenes keep their old `blockDat`, which will be out
  of date. Until the branch merges, use scratch scenes or copies.
- **Bad duplicates cannot be detected.** Limbs duplicated under a new name between 2026-07-22 (`659df48`) and the fix hold wrong form poses,
  and so does anything saved from them.
- **Old data stays incomplete.** Converting cannot recover what was never saved.
- **Old muzzle data** saved after form has form handles filed under define. The converter must detect this and drop that part.
- **More will be restored than before**, prerig handle scale for example. Blocks may load differently from what artists are used to.

## Implementation order

On its own `cgmToolsPy3` branch, after the validator has recorded what today's code loses:

1. Snapshot, roles, capture and report in a new `cgm/core/mrs/lib/` module. Nothing calls it yet.
2. Limb declaration and apply, checked by the validator.
3. Remaining types: segment, handle, head, muzzle, eye, brow, master, eyeMain.
4. Old data converters, tested on real old files.
5. Switch duplicate, save, load, rebuild and file save over together. Then mirror.
6. Move the three UIs onto the new flow. Agree the layout with Josh first.
7. Remove replaced and dead code after checking shelves and string-based calls.

The first four steps change nothing artists use, apart from the new wiring tags. Step 5 is the switch, so the UIs must at least call the new
load and save in that step; their new features follow in step 6.

## Decisions for Josh

| # | Question | Recommendation |
|---|---|---|
| 1 | One format for scene and file? | Yes, with converters for old data |
| 2 | Write to a new `blockSnapshot` attr, or replace `blockDat`? | New attr. The old data stays as a fallback |
| 3 | On duplicate, rename `nameList` entries containing the old name? | Yes, whole name parts only |
| 4 | Save added proxy geo inside files? | Not at first. Carry it on duplicate, mirror and rebuild; a file load reports it as missing |
| 5 | When handle counts differ, load what matches or refuse? | Load what matches and report the rest |
| 6 | Can you supply a few real `.cgmBlockDat` files and scenes with saved blockDat? | Needed for step 4. The repo reportedly has 9 `.cgmBlockConfig` and 16 `.cgmShapeDat` files to start with, but no `.cgmBlockDat` |
| 7 | When should the buffer on the block be saved? | Only when an artist asks, or just before a load or rebuild overwrites the block |
| 8 | Does shapeDat stay its own file type? | Yes, same extension, but it holds a partial snapshot |
