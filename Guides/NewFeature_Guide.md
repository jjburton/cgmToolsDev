# New Feature Documentation Guide

## Purpose
Feature documents provide a complete record of how a system works: goals, scope, architecture, configuration, testing, and future considerations. They should be the single source of truth for a feature’s design and implementation details, supplementing day-to-day branch docs.

## When to Create a Feature Doc
Create a feature doc when:
- The work spans multiple branches or substantial refactors
- The feature introduces new architecture, configuration, or testing patterns
- The system will be referenced by multiple teams/branches

Skip standalone docs for:
- Small tweaks contained within an existing feature
- One-off bug fixes already covered by a plan doc

## Scope & Splitting (new file vs. section)

A Feature doc is a unit of **contract**, not of subsystem. Subsystems nest, and
nesting is where the pressure to split comes from. A contract boundary doesn't nest.

1. **Unit.** A Feature doc holds everything a caller needs to use one entry surface
   correctly: its invariants, its dispatch, and every target that dispatch reaches.
2. **Seam rule (hard).** A dispatcher and its targets live in the same doc. If a
   flag or attr chooses between code paths, the doc that defines the flag also
   covers every path it chooses. When the doc gets long, add sections and anchors.
   Don't split it into another file. Bugs live at seams, and two docs that are each
   correct still lose the seam between them.
3. **Own-file test.** A candidate gets its own file only if **all** of these hold:
   - (a) its callers are not just one dispatcher that is already documented elsewhere;
   - (b) it can go stale on its own, because its code changes without the parent's code changing;
   - (c) it gets an AGENTS "Update when…" clause that doesn't overlap any existing entry's clause.

   A distinct audience counts only together with (b). **Length is never a reason.**
   This repo already accepts 800-line docs.
4. **One fact, one layer.** Other layers link to the owning layer and don't restate it:
   - `.cursor/rules/*.mdc`: a prohibition plus a minimal example
   - `CLAUDE.md`: a one-line pointer
   - `Feature_*.md`: how and why
   - `Branch_*.md`: when, and what landed
5. **No durable conventions in Branch docs.** A dated entry may discover a
   convention. In the same pass, the convention moves to the owning Feature doc and
   the Branch entry links to it.
6. **Declare a staleness mode.** Put one of these in the Status header:
   - `Mode: Contract`: update whenever the AGENTS clause fires.
   - `Mode: Living map`: expected to drift; carries a `Last swept:` date.
7. **Discoverability without new files.** An AGENTS entry may list `Also covers:`
   section anchors, so a merged topic can still be found by name.

**Worked example.** The block loft mesh layer (`block_utils.create_simpleLoftMesh`)
was first written up as a standalone `Feature_BlockLoftMesh.md`. Its only caller is
the proxy-mesh dispatch, which is documented in `Feature_MRSMeshCreation.md`, so it
fails (a). The bug was a conflation of `cap` / `_b_loftCollapseCap` / `b_doPivot`
across that exact seam. The fix is a "Loft mesh" section inside
`Feature_MRSMeshCreation.md`, placed next to the dispatch, plus an `Also covers:`
anchor in AGENTS.

## File Naming
`Feature_Name.md`

Examples:
- `Feature_LookAnimator.md`
- `Feature_TailAnimator.md`
- `Feature_TrackingDebugUI.md`

Place the file under `Features/` at the cgmToolsDev repo root (e.g. `Features/Feature_SceneExportFlow.md`). The legacy path `Docs/CursorRef/Features/` is not used in this repo.

## Template
Use this template to start a new feature doc, then tailor sections based on the system’s needs.

```markdown
# Feature: [Name]

## 🎯 Status & Overview
- **Status**: Planning / In Progress / Code Complete / Shipped
- **Last Updated**: [Date]
- **Owners**: [Who maintains/tests]
- **Purpose**: [One paragraph summary of why the feature exists]

## 📋 Scope
- **In Scope**:
  - Item 1
  - Item 2
- **Out of Scope**:
  - Item A
  - Item B

## 🧩 Architecture
### Core Concepts
- Concept/Component descriptions

### Data / Configuration
- ScriptableObjects, JSON, or other data sources
- Runtime toggles, inspector fields, debug fences

### State Diagram / Flow (if applicable)
- Text description of flow
- Optionally embed diagram (link or markdown image)

## ⚙️ Implementation Details
### Files & Responsibilities
| File | Responsibility |
|------|----------------|
| `File1.cs` | Description |
| `File2.cs` | Description |

### Key Methods / APIs
- `MethodA()` – what it does, key parameters, return values, exceptions
- `EventB` – who fires it, who listens

### Initialization / Lifecycle
- When the feature initializes, tears down, or responds to Unity events

## 🔧 Configuration Guide
### Inspector Setup
- Required components, serialized fields, recommended defaults

### ScriptableObject Fields
- Field list with descriptions, validations, ranges

### Runtime Controls / Debug UI
- Debug toggles, console commands, dashboard panels

## ✅ Testing & Validation
- Unit / EditMode tests
- Playmode scenarios
- Manual test checklist
- Performance considerations

## 🧱 Dependencies & Integration
- Other systems/features touched by this work
- Known interactions or conflicts
- Feature flags/guard rails

## 📚 Related Documentation
- **[Branch_BranchName.md](../Branches/Branch_BranchName.md)** – development timeline
- **[Plan_System.md](../Plans/Plan_System.md)** – high-level design plan
- **[DebugDoc.md](../Debug/DebugDoc.md)** – runtime tuning reference

## 🚀 Future Work / Ideas
- Follow-on tasks, refactors, or enhancements
- Known limitations or tech debt

## 📝 Revision History
| Date | Author | Summary |
|------|--------|---------|
| 2025-11-07 | Alice | Initial draft |
| YYYY-MM-DD | Name | Major update |
```

## How to Maintain Feature Docs
1. **Create early**: Start during planning so architecture decisions are documented as they happen
2. **Update per milestone**: After each major branch merge or code milestone
3. **Link from branch docs**: Cross-reference the feature doc in every related branch doc’s “Related Documentation” section
4. **Keep PR notes separate**: Feature docs explain “why/how”; branch docs capture implementation timeline and PR copy

## Best Practices
- Keep content system-focused (avoid branch-specific minutiae)
- Include diagrams/figures when they clarify flows or architecture
- Note assumptions, constraints, and non-goals explicitly
- Use tables for config settings and responsibilities
- Update testing section with real test cases and expected results

## Formatting Checklist
- Status line kept up to date
- Scope clearly defined (avoid scope creep)
- Architecture sections explain both high-level principles and specific components
- Configuration instructions include inspector screenshots or field descriptions when necessary
- Testing includes manual test plan + automated coverage when available
- Future work clearly delineated from current scope
- Revision history table updated whenever substantial edits occur

## Ready-Made Process
1. **Create doc** using template above in `Features/` (cgmToolsDev root)
2. **Link doc** in `AGENTS.md` quick reference under appropriate category
3. **Reference doc** in all related branch docs and PR notes
4. **Update doc** post-merge to reflect final status and follow-up items

Maintaining feature docs this way keeps the team aligned, makes onboarding easier, and ensures future work references an accurate, centralized source of truth.

---

## Worked Example: cgm Project Manager

Use **[`Features/Feature_ProjectManager.md`](../Features/Feature_ProjectManager.md)** as a reference when documenting Maya tool features in this repo. It follows the template above but adapts sections to cgm conventions (py3 paths, optional P4, branch cross-links).

### What to capture

| Section | Project example |
|---------|-----------------|
| **Status & Overview** | Tool window name, primary py3 module path, audience (dev/TA vs artist manual) |
| **Scope** | In: `.cfg` data, UI sections, path authority. Out: Scene browser loaders, Google Doc prose |
| **Architecture** | Mermaid call graph; table of `Project.py` / `project_utils` / consumers |
| **Configuration** | General fields (`versionControl`, **`dirMask`**, `nameStyle`); path merge rules |
| **Cross-cutting rules** | Shared **`dirMask`** across scroll lists, Scene, P4 cache — document all consumers in one table |
| **Testing** | Manual Maya checklist grouped by subsystem (core, mask, P4) |
| **Revision history** | Date + one-line summary; point timeline detail to `Branch_p4.md` |

### When to update

- Schema change in **`project_utils`** (`l_projectDat`, defaults)
- New path consumer (export, batch, Scene) reading **`userPaths_get`**
- Mask or walk behavior change — update **every consumer row** in the feature doc
- P4 slice wired through Project UI — link **`Feature_PerforceIntegration.md`** instead of duplicating P4 API tables

### Branch vs feature split

| Doc | Holds |
|-----|--------|
| **`Branch_p4.md`** | Dated entry: what shipped, files touched, verify status |
| **`Feature_ProjectManager.md`** | Stable contract: mask semantics, APIs, checklists |

Do not paste branch timeline prose into the feature doc beyond a short revision-history table.

### Worked Example: MRS Mesh Creation (proxy / puppet / skinned)

Use **[`Features/Feature_MRSMeshCreation.md`](../Features/Feature_MRSMeshCreation.md)** when documenting or extending the MRS mesh pipeline (module proxy, puppet mesh, batch post, face-block attrs).

| Section | Mesh example |
|---------|----------------|
| **Status & Overview** | Face26 mesh routing; audience dev/TA; link `Branch_Face26.md` |
| **Scope** | In: `meshBuild`, `proxyBuild`, `puppetMesh_create`, face block `build_proxyMesh` modes. Out: FBX export, MetaHuman solve |
| **Architecture** | Mermaid: batch `proxyMesh_verify` → `puppetMesh_create`; table of block attrs and msgLists |
| **Implementation** | `block_proxy_mesh_flow`, `puppet_geoGroup_get`, head `create_simpleMesh` invariants |
| **Configuration** | Face defaults (`proxyBuild` off); batch kws `proxyMesh` / `puppetMesh` |
| **Testing** | Checklists for skin-unify, proxyBuild on/off, geoGroup stability, armature reparent |
| **Revision history** | Point timeline to branch doc |

**When to update**: new face block type, change to `puppetMesh_create` unify rules, geoGroup/armature parenting, or post-create normal/shader helpers.

