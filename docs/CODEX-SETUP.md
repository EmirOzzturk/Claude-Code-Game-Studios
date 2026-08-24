# Codex Setup

This repo is Codex-first. `AGENTS.md`, `.agents/` and `.codex/` are the source
of truth; the `.claude/` tree and the `CLAUDE.md` files are generated from them
so the same studio also runs under Claude Code.

## Quick start

```bash
npm install -g @openai/codex
cd your-game-project
codex
```

Codex loads `AGENTS.md` at startup and discovers the 73 skills in
`.agents/skills/` automatically. Run `$start` for guided onboarding, or `$help`
if you are mid-project and unsure what comes next.

Three things are worth doing once, before your first real session:

**1. Enable hooks.** They are experimental and read from your user config, not
the project's. In `~/.codex/config.toml`:

```toml
[features]
codex_hooks = true
```

Then run `/hooks` inside Codex to review and trust the project's definitions.
Codex records trust against each script's hash, so editing one re-prompts.
Hooks do not run on Windows — see [Platform notes](#platform-notes).

**2. Install the optional tools.** `jq` and `python3` power the validation and
context hooks. Without them the hooks exit cleanly but validate nothing:
`.agents/docs/setup-requirements.md` has the details.

**3. Check what loaded.** `/status` shows the effective merged config, `/skills`
lists the skills Codex found, and `/hooks` shows hook trust state.

## What lives where

| Layer | Location | Notes |
|-------|----------|-------|
| Project instructions | `AGENTS.md` + nested `AGENTS.md` files | Merged root → cwd, 32 KiB budget |
| Skills | `.agents/skills/<name>/SKILL.md` | `$name` to invoke; also matched implicitly against `description` |
| Path rules | `.agents/rules/*.md` | Routing table in `AGENTS.md`; mirrored as nested `AGENTS.md` |
| Subagents | `.codex/agents/*.toml` | 49 roles; never spawned unless you ask |
| Hooks | `.codex/hooks.json` + `.codex/hooks/` | 13 scripts across 9 lifecycle events |
| Project config | `.codex/config.toml` | Sandbox, approvals, subagent concurrency |
| Shared docs | `.agents/docs/`, `.agents/templates/` | Read on demand by skills |

## Three behaviours that differ from Claude Code

**Path rules do not fire per file.** Codex merges `AGENTS.md` files along the
path from the repo root to your *working directory* — not per file touched. A
session started at the root will not auto-load `src/gameplay/AGENTS.md`. The
routing table in `AGENTS.md` covers this: read the matching `.agents/rules/`
file before editing those paths. Or `cd` into the subdirectory first.

**Subagents never self-start.** Codex spawns a subagent only when you ask for
one. The orchestration skills (`$team-combat`, `$review-all-gdds`, the director
gates) are written to request delegation explicitly, but if you paraphrase a
skill's intent in your own words, say so:

> "Have `qa-lead` write the test plan and `qa-tester` write the cases — run them
> as parallel subagents and summarise both."

**Only `deny` decisions are honoured.** Codex's hook protocol is otherwise a
close port of Claude Code's — same JSON on stdin, same exit codes, same
`hookSpecificOutput` shape — but `allow`, `ask` and `updatedInput` are parsed
and rejected. `guard-commands.sh` therefore replaces the old declarative deny
list, and `PreToolUse` only intercepts shell calls; file edits are observed
after the fact through `PostToolUse` on `apply_patch`.

## The Claude Code bridge

`.claude/` is generated output. Never edit it by hand — the change will be
overwritten and CI will fail.

```bash
python3 tools/claude-bridge/build.py           # regenerate .claude/ + CLAUDE.md
python3 tools/claude-bridge/build.py --check   # CI: fail if the trees drifted
```

Editing a skill, agent, doc or hook on the Codex side and re-running the bridge
is the whole workflow. Everything the two platforms name differently lives in
one ordered table in `tools/claude-bridge/transform.py` — paths, product names,
delegation phrasing, `$skill` versus `/skill`, `apply_patch` versus `Write|Edit`
— and every rule is applied in both directions, so the mapping round-trips.

Three things cannot be expressed on both platforms and are hand-maintained in
`tools/claude-bridge/claude-overrides/`:

- **Three hook scripts** whose tool payloads genuinely differ (`notify.sh`,
  `validate-assets.sh`, `validate-skill-change.sh`).
- **Five platform docs** that describe each tool's own configuration surface.
- **The `permissions` block** in `settings.json`, which Codex expresses as the
  `guard-commands.sh` deny hook instead.

Claude-only frontmatter — `allowed-tools`, `model`, `maxTurns`,
`disallowedTools`, `memory`, `argument-hint` — is recorded verbatim in
`tools/claude-bridge/metadata.json` at migration time and replayed on
regeneration, so comments, key order and multi-line blocks survive intact. On
the Codex side that metadata is surfaced as the `> **Usage:**` banner at the top
of each skill.

### Adding a skill

1. Create `.agents/skills/<name>/SKILL.md` with `name` and `description`
   frontmatter, then a `> **Usage:** ...` banner line.
2. Add an entry under `"skills"` in `tools/claude-bridge/metadata.json` holding
   the Claude frontmatter block you want generated.
3. Run the bridge.

### Adding a subagent

1. Create `.codex/agents/<name>.toml` with `name`, `description`,
   `sandbox_mode`, `model_reasoning_effort` and `developer_instructions`.
2. Add the matching Claude frontmatter under `"agents"` in `metadata.json`.
3. Run the bridge.

## Platform notes

| Platform | Skills | Subagents | Hooks |
|----------|--------|-----------|-------|
| macOS | ✅ | ✅ | ✅ |
| Linux | ✅ | ✅ | ✅ |
| Windows | ✅ | ✅ | ❌ — run under WSL2, or use the generated `.claude/` tree |

## Model and reasoning effort

Subagent TOMLs set `model_reasoning_effort` (`low` / `medium` / `high`) rather
than pinning a model name, so the studio follows whatever model you are running.
The tiers map the old assignment: `low` for read-only status checks and
formatting, `medium` for implementation and single-system analysis, `high` for
multi-document synthesis and phase-gate verdicts. Add an explicit
`model = "..."` line to any agent if you want to pin one.
