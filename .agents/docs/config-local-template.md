# Local Config Template

Codex has no project-level "local overrides" file the way Claude Code does.
Personal settings belong in your **user** config, `~/.codex/config.toml`, which
is never committed. Project config lives in `.codex/config.toml` and is shared.

## What must live in your user config

```toml
# Older Codex clients may require this user-layer feature flag.
[features]
hooks = true
```

Run `/hooks` once to review and trust the studio's 13 hook definitions.

## Useful personal overrides

```toml
# Fewer approval prompts while you work in throwaway code. Scope it with a
# profile rather than making it your global default.
[profiles.prototyping]
approval_policy = "on-request"
sandbox_mode = "workspace-write"

# Heavier default reasoning for architecture-week sessions.
[profiles.architecture]
model_reasoning_effort = "high"
```

Select one with `codex --profile prototyping`.

## Approval posture by phase

| Phase | Suggested posture |
| ----- | ----------------- |
| Design / review | `sandbox_mode = "read-only"` — the agent reads and reports, never writes |
| Production code | Project default (`workspace-write`, `approval_policy = "on-request"`) |
| Prototyping | Same defaults, but work inside `prototypes/` where the relaxed rules apply |

The studio workflow is approval-driven by design (see the Collaboration Protocol
in `AGENTS.md`). Setting `approval_policy = "never"` defeats the review gates
the agents rely on.

## Personal hooks

Hooks accumulate across config layers rather than overriding each other, so a
`~/.codex/hooks.json` of your own runs *in addition to* the project's:

```json
{
  "hooks": {
    "SessionEnd": [
      { "matcher": "", "hooks": [
        { "type": "command", "command": "bash -c 'echo done at $(date)'", "timeout": 5 }
      ]}
    ]
  }
}
```

## Credentials

Auth and provider keys are only read from the user layer — a project config
cannot set them, by design. Keep them in `~/.codex/config.toml`.
