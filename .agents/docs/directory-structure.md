# Directory Structure

```text
/
├── AGENTS.md                    # Master configuration (root)
├── .agents/                     # Agent-facing content, portable across tools
│   ├── skills/                  # 73 skills — invoke with $skill-name
│   ├── docs/                    # Reference docs read on demand
│   ├── rules/                   # 11 path-scoped standards
│   ├── templates/               # 40 document templates
│   └── memory/                  # Per-agent long-term notes
├── .codex/                      # Codex-specific wiring
│   ├── agents/                  # 49 subagent definitions (TOML)
│   ├── hooks/                   # 12 hook scripts + lib/ adapters
│   ├── hooks.json               # Lifecycle hook registration
│   └── config.toml              # Sandbox, approvals, subagent limits
├── src/                         # Game source (core, gameplay, ai, networking, ui, tools)
├── assets/                      # Game assets (art, audio, vfx, shaders, data)
├── design/                      # Game design documents (gdd, narrative, levels, balance)
├── docs/                        # Technical documentation (architecture, api, postmortems)
│   └── engine-reference/        # Curated engine API snapshots (version-pinned)
├── tests/                       # Test suites (unit, integration, performance, playtest)
├── tools/                       # Build and pipeline tools (ci, build, asset-pipeline)
│   └── claude-bridge/           # Generates the .claude/ tree from these sources
├── prototypes/                  # Throwaway prototypes (isolated from src/)
└── production/                  # Production management (sprints, milestones, releases)
    ├── session-state/           # Ephemeral session state (active.md — gitignored)
    └── session-logs/            # Session audit trail (gitignored)
```

Several directories carry their own `AGENTS.md` (`src/`, `src/gameplay/`,
`design/gdd/`, `tests/`, …). Codex merges the ones on the path from the repo
root to your working directory, so starting a session inside `src/gameplay/`
loads the gameplay rules automatically. Working from the root instead? Read the
matching `.agents/rules/` file — the routing table lives in `AGENTS.md`.

`.claude/` is generated output, not a source directory. It exists so the same
studio runs under Claude Code; see `docs/CODEX-SETUP.md`.
