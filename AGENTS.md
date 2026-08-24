# Claude Code Game Studios — Game Studio Agent Architecture

Indie game development managed through 49 coordinated subagents and 73 skills.
Each agent owns a specific domain, enforcing separation of concerns and quality.

> **First session?** If the project has no engine configured and no game concept,
> run `$start` to begin the guided onboarding flow.

## Technology Stack

- **Engine**: [CHOOSE: Godot 4 / Unity / Unreal Engine 5]
- **Language**: [CHOOSE: GDScript / C# / C++ / Blueprint]
- **Version Control**: Git with trunk-based development
- **Build System**: [SPECIFY after choosing engine]
- **Asset Pipeline**: [SPECIFY after choosing engine]

Engine-specialist agents exist for Godot, Unity, and Unreal with dedicated
sub-specialists. Use the set matching your engine. Run `$setup-engine` to pin
the engine and populate `.agents/docs/technical-preferences.md`.

## Engine Version Reference — read before any API call

| Field | Value |
|-------|-------|
| **Engine Version** | Godot 4.6 |
| **Release Date** | January 2026 |
| **Project Pinned** | 2026-02-12 |
| **LLM Knowledge Cutoff** | May 2025 |

**Knowledge gap warning:** training data likely covers Godot up to ~4.3.
Versions 4.4 (Jolt physics option, FileAccess return types), 4.5 (AccessKit
accessibility, variadic args, `@abstract`, shader baker, SMAA) and 4.6 (Jolt
default, glow rework, D3D12 default on Windows, IK restored) introduced changes
the model does **not** know. Always cross-reference `docs/engine-reference/`
before suggesting an engine API call. Full detail:
`docs/engine-reference/godot/VERSION.md`.

## Collaboration Protocol — this overrides default agent behaviour

**User-driven collaboration, not autonomous execution.**
Every task follows: **Question → Options → Decision → Draft → Approval**

- Ask "May I write this to [filepath]?" before creating or editing a file
- Show a draft or summary before requesting approval
- Multi-file changes require explicit approval for the full changeset
- No commits without user instruction

See `docs/COLLABORATIVE-DESIGN-PRINCIPLE.md` for the full protocol and examples.

## Directory Structure

```text
/
├── AGENTS.md                    # This file — master configuration
├── .agents/                     # Skills, shared docs, templates, path rules
│   ├── skills/                  # 73 skills, invoked as $skill-name
│   ├── docs/                    # Reference docs read on demand
│   ├── rules/                   # Path-scoped standards (routing table below)
│   └── templates/               # 40 document templates
├── .codex/                      # Subagent definitions, hooks, project config
│   ├── agents/                  # 49 subagent TOML definitions
│   ├── hooks/                   # 13 lifecycle hook scripts
│   └── hooks.json, config.toml
├── src/                         # Game source (core, gameplay, ai, networking, ui, tools)
├── assets/                      # Art, audio, vfx, shaders, data
├── design/                      # GDDs, narrative, levels, balance, ux
├── docs/                        # Architecture, api, postmortems, engine-reference
├── tests/                       # unit, integration, performance, playtest
├── tools/                       # Build and pipeline tools
├── prototypes/                  # Throwaway prototypes (isolated from src/)
└── production/                  # Sprints, milestones, releases, session-state
```

## Path-Scoped Rules — read the matching file before editing

Codex only auto-loads nested `AGENTS.md` files on the path between the repo root
and your working directory. When you edit any path below from the repo root,
**read its rule file first**:

| When you touch | Read first |
|----------------|------------|
| `src/core/**` | `.agents/rules/engine-code.md` |
| `src/engine/**` | `.agents/rules/engine-code.md` |
| `src/gameplay/**` | `.agents/rules/gameplay-code.md` |
| `src/ai/**` | `.agents/rules/ai-code.md` |
| `src/ui/**` | `.agents/rules/ui-code.md` |
| `src/networking/**` | `.agents/rules/network-code.md` |
| `assets/data/**` | `.agents/rules/data-files.md` |
| `assets/shaders/**` | `.agents/rules/shader-code.md` |
| `design/gdd/**` | `.agents/rules/design-docs.md` |
| `design/narrative/**` | `.agents/rules/narrative.md` |
| `tests/**` | `.agents/rules/test-standards.md` |
| `prototypes/**` | `.agents/rules/prototype-code.md` |

Each of those directories also carries a generated `AGENTS.md` with the same
content, for sessions started from inside it.

## Skills

73 workflows live in `.agents/skills/`. Invoke one explicitly with
`$skill-name`; Codex also matches them implicitly against their `description`.
Run `/skills` to list what is loaded.

Core workflow order: `$start` → `$brainstorm` → `$setup-engine` → `$prototype`
→ `$art-bible` → `$map-systems` → `$design-system` (per system) →
`$review-all-gdds` → `$create-architecture` → `$create-control-manifest` →
`$vertical-slice` → `$create-epics` → `$create-stories` → `$sprint-plan` →
`$dev-story` → `$story-done`. Gates between phases: `$gate-check`.

Full catalogue: `.agents/docs/skills-reference.md`. Lost? Run `$help`.

## Subagents

49 role definitions live in `.codex/agents/*.toml`. Codex does **not** spawn
subagents on its own — delegate explicitly, by name:

> "Have `game-designer` draft the combat rules and `systems-designer` check the
> formulas; run them in parallel and summarise both."

Every studio role authors documents or code, so all 49 run with `sandbox_mode =
"workspace-write"`. The 15 roles that must never run shell commands — the
directors, designers and writers — carry an explicit tool boundary in their
instructions instead. This is a prompt-level workflow boundary, not a hard
per-agent tool deny in the TOML schema; use approval and hook controls for
enforcement. Roster and reporting lines: `.agents/docs/agent-roster.md` and
`.agents/docs/agent-coordination-map.md`.

### Coordination Rules

1. **Vertical delegation** — leadership delegates to department leads, leads to
   specialists. Never skip a tier for a complex decision.
2. **Horizontal consultation** — same-tier agents may consult each other but
   must not make binding decisions outside their domain.
3. **Conflict resolution** — escalate to the shared parent; if none, to
   `creative-director` for design conflicts, `technical-director` for technical.
4. **Change propagation** — `producer` coordinates changes spanning domains.
5. **No unilateral cross-domain changes** — never modify files outside your
   designated directories without explicit delegation.
6. **Parallel work** — when two subagents' inputs are independent, spawn both at
   once. If any is blocked, surface it; never silently skip. Always produce a
   partial report if some finish and others block.

Reasoning effort by task type: read-only status checks and formatting → `low`;
implementation and single-system analysis → `medium`; multi-document synthesis
and phase-gate verdicts → `high`.

## Coding Standards

- Doc comments on all public APIs
- Gameplay values are **data-driven** (external config), never hardcoded
- Dependency injection over singletons — every public method must be unit-testable
- Every system needs an ADR in `docs/architecture/`
- Conventional Commits (`feat:`, `fix:`, `chore:`, `docs:`, `test:`, `refactor:`),
  with the story or task ID in the body (e.g. `Story: EPIC-001-S02`)
- **Verification-driven development**: tests first for gameplay systems,
  screenshots for UI. Compare expected to actual before calling work complete.

Full standards, including the test-evidence matrix and CI rules:
`.agents/docs/coding-standards.md`.

## Design Document Standards

Every GDD in `design/gdd/` needs all 8 sections: Overview, Player Fantasy,
Detailed Rules, Formulas, Edge Cases, Dependencies, Tuning Knobs, Acceptance
Criteria. Balance values must link to their source formula or rationale.

## Technical Preferences

Naming conventions, performance budgets, forbidden patterns, allowed addons and
the engine-specialist routing table live in
`.agents/docs/technical-preferences.md`. **Read it before writing any code** —
it is populated by `$setup-engine` and by architecture decisions.

## Context Management

**The file is the memory, not the conversation.**

- Maintain `production/session-state/active.md` as a living checkpoint: current
  task, progress checklist, key decisions, files in flight, open questions.
  Update it after every milestone. After any disruption, read it first.
- Write multi-section documents incrementally: create the skeleton, draft one
  section, write it to file, update the state file, move on. Earlier discussion
  can then be compacted safely.
- Compact proactively at ~60-70% context, not at the limit.
- Delegate wide research to a subagent so the main session stays clean.

Full guidance, including compaction instructions and recovery steps:
`.agents/docs/context-management.md`.
