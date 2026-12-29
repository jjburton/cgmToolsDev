# Validator spec: blockDat_roundTrip.py (not written yet)

By the blockdat-validator worker, 2026-12-29, from reading the code. Nothing here has run in Maya.
BU = mrs/lib/block_utils.py, MD = mrs/MRSDat.py, RB = mrs/RigBlocks.py (cgmToolsPy3/cgm/core).

## Placement
`cgm/core/tests/test_MRS/blockDat_roundTrip.py`, new file, called directly, not in `cgmTests._d_modules`.
That registry imports `test_<group>.test_<name>` and runs `mc.file(new=True,f=True)` with no unsaved check. The name has no
`test_` prefix, so it does not look like a registry test. `test_MRS/` holds only `__init__.py` and `test_RigBlocks.py`.

## Flow per case
1. New scratch scene. Create the block with explicit `side`, `autoForm=False`, `baseSize`, `blockProfile`, `name`; set case attrs;
   `changeState('define', forceNew=True)` so settings that change the define set take effect.
2. At define, form and prerig: record "pre", make authored edits, record again. Then advance.
3. Save the source to a temp `.ma`. Before EACH path reopen that file, so one path's damage or failure cannot leak into the next.
4. Record the source, run the path, record the result, compare. Record the source again after duplicate, mirror and file paths and
   report "source disturbed" (MD:356 moves the source block to the origin while reading it).
5. Append the finished case to the detail file at once, so a cancel keeps it.

## Paths
| Path | Call | Note |
|---|---|---|
| reopen | reopen the temp scene only | Null test: any difference is validator noise. Run it in the quick run |
| dupSame, dupNew | `BU.duplicate` | Always calls `mc.promptDialog`, then again with `query=True, text=True`. Swap it, restore in `finally` |
| scene | `saveBlockDat()`, `changeState('define')`, `changeState('define', forceNew=True)`, `loadBlockDat()` | Same block, so ud attrs do not change; dup covers those |
| file | `MD.BlockDat(mBlock)`, set `dir_export` to the temp folder, `write()`, new `BlockDat(filepath=...)`, `create()` | `create()` prompts for a name (MD:243). `write` calls `COREPATHS.prepare_output_for_write`, which can use P4: check it stays quiet for a temp path |
| rebuild (optional) | `BU.rebuild` | Deletes the source and returns a new block. Copies all datLists, no `redefine`, no `blockDuplicate_post` call |
| mirror | `BU.blockMirror_create` | Needs side left/right (BU:217), else report "skipped: not sided". Compare roles, counts, mirrored positions |

## Recorder
- Wiring: one call per node, `mc.listConnections(node, s=True, d=False, c=True, p=True, sh=True)`; keep pairs whose source plug ends in
  `.message`. Breadth-first from the block, attrs sorted. Role = first path found. Keep every other path as an alias, and pair leftovers by
  alias. Do not enter another rigBlock, module or puppet: record those as outside links.
- Prefer `handleTag` where present. Muzzle: read `defineSubHandles`, not `defineHandles`.
- UNWIRED: transforms under the block (or under visited nodes) with shapes and free channels that no link reaches. Still compare them, keyed
  by nearest wired ancestor + cgmType + creation order. Always list them.
- Also list which nodes `controls_get` returns, as information only.
- Per node: type, tags, matrix relative to the block, local t/r/s, per-channel free (`getAttr settable`) / driven / locked, rotateOrder,
  user attrs on the handle (incl. `param`), curve CVs or mesh points (authored only when `create` / `inMesh` has no input).
- Per block: all user attrs except messages and `blockDat`; datLists; outside links.

## Compare
- LOST: a free channel differs locally AND relative to the block (t against position, r against orientation, s against axis length).
  Label "reverted to default" when it equals the pre-edit value.
- RESPACED: free channel differs, block-relative result is the same. Low priority.
- DRIFT: a driven or locked channel differs, or only a group without shapes. Reported apart.
- MISSING / EXTRA roles, wiring differences, attr differences. Expected differences (names, side on mirror) are listed as such, not dropped.
- Report magnitudes, so small convergence error (loaders loop 3 times) is not read as loss.

## Edits
Deterministic from a hash of the role: small offsets (about 3% of block size), small rotations, small scales, on free channels of nodes with
shapes. On about half the loft curves use values that cancel (r 10,-10,0; s 1.25,.8,1) to catch the sum/product test. Move one CV on each curve
with no history. Nudge keyable float attrs within min/max. Read back and record edits that did not stick. Offer `edits=False`.

## Matrix
Use section 7 of each `inventory_*.md`. Known-bad case: limb, `ikSetup` on, `ikEnd=pad`, `dupNew`.
Limb rows: `inventory_limb.md` arrived while this was written and has NOT been read. Hand is define only.
Selectable by block type, case and path. Quick run: limb known-bad case with reopen, dupNew, scene, file. Print the time per path; no timing
data exists yet, so the one-minute aim is untested.

## Safety
Refuse on unsaved changes unless the caller passes an explicit discard flag. Temp folder only. Swap `promptDialog` and `confirmDialog`
(changeState can confirm, BU:9128, 9181) and log any call. Cancellable bar with `CGMUI.doStartMayaProgressBar` (GuiFactory:2081), end in
`finally`. Catch each path's exception, record it with its traceback, go on. Print a first line with module path and version as proof it ran.

## Scope (relayed by the blockdat-design session, quoting Josh)
"this isn't just Limb but it's fine we start with limb". Limb is the first type to build and run. The recorder, paths and compare must stay
block-type neutral, with per-type data only in the case table. The matrix still covers limb, segment, handle, head, eye, eyeMain, muzzle,
brow and master (hand: define only).
