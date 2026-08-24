# Active Hooks

Hooks are registered in `.codex/hooks.json` and fire automatically once enabled.

## Enabling them

Current Codex releases enable hooks by default. Older clients may require the
canonical feature flag in your **user** config (`~/.codex/config.toml`), not the
project config:

```toml
[features]
hooks = true
```

Then run `/hooks` inside Codex once to review and trust these definitions.
Codex records trust against each hook's hash, so editing a script marks it for
review again. Hooks are not available on Windows.

## The hooks

| Hook | Event | Trigger | Action |
| ---- | ----- | ------- | ------ |
| `guard-commands.sh` | PreToolUse (`^Bash$`) | Every shell call | Denies `rm -rf`, force push, hard reset, `git clean -f`, `sudo`, `chmod 777`, and `.env` reads/writes |
| `validate-commit.sh` | PreToolUse (`^Bash$`) | `git commit` | Validates design doc sections, JSON data files, hardcoded values, TODO format |
| `validate-push.sh` | PreToolUse (`^Bash$`) | `git push` | Warns on pushes to protected branches (develop/main) |
| `validate-assets.sh` | PostToolUse (`apply_patch`) | Asset file changes | Checks naming conventions and JSON validity for files under `assets/` |
| `validate-skill-change.sh` | PostToolUse (`apply_patch`) | Skill file changes | Advises running `$skill-test` after any `.agents/skills/` file is edited |
| `session-start.sh` | SessionStart | Session begins | Loads sprint context, milestone, git activity; previews the active session-state file |
| `detect-gaps.sh` | SessionStart | Session begins | Detects fresh projects (suggests `$start`) and missing documentation |
| `pre-compact.sh` | PreCompact | Before compaction | Dumps session state so it survives summarisation |
| `post-compact.sh` | PostCompact | After compaction | Reminds the agent to restore state from `active.md` |
| `notify.sh` | PermissionRequest | Approval needed | Desktop notification on macOS, Linux and Windows |
| `session-stop.sh` | SessionEnd | Session closes | Summarises accomplishments and updates the session log |
| `log-agent.sh` | SubagentStart | Subagent spawned | Audit trail start |
| `log-agent-stop.sh` | SubagentStop | Subagent finishes | Audit trail stop |

## How the scripts talk to Codex

Codex's hook protocol sends a JSON payload on stdin and accepts structured JSON
on stdout. `PreToolUse` can deny a call with the nested
`hookSpecificOutput.permissionDecision` response; exit 2 is the fallback way to
surface blocking feedback. `PostToolUse` runs after the side effect and cannot
undo an edit. Two details shape the scripts here:

- **The guard uses `deny`.** `ask` is not supported by current Codex releases;
  `allow` and `updatedInput` are supported in the general protocol, but this
  project does not use them. `guard-commands.sh` emits only `deny`.
- **Plain text on stdout is not context.** Scripts that exist to inject context
  (`session-start.sh`, `detect-gaps.sh`, `pre-compact.sh`, `post-compact.sh`)
  are wrapped by `.codex/hooks/lib/emit-context.sh`, which re-publishes their
  output as `hookSpecificOutput.additionalContext`.

`PreToolUse` fires for shell calls only; file edits are observed through
`PostToolUse` on `apply_patch`. Because an `apply_patch` payload can name
several files — sometimes only inside the patch body — the two PostToolUse
scripts resolve paths through `.codex/hooks/lib/extract-paths.sh` and run once
per path.

Hook input schema notes: `.agents/docs/hooks-reference/hook-input-schemas.md`
