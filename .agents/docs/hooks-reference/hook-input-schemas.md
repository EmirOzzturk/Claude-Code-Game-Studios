# Hook Input/Output Schemas

This documents the JSON payloads each Codex CLI hook receives on stdin for the
events used by this project.

## PreToolUse

Fired before a tool is executed. A hook can deny the call with the documented
`hookSpecificOutput` response or report a blocking error with exit 2.

### PreToolUse: Bash

```json
{
  "tool_name": "Bash",
  "tool_input": {
    "command": "git commit -m 'feat: add player health system'",
    "description": "Commit changes with message",
    "timeout": 120000
  }
}
```

### PreToolUse: apply_patch

```json
{
  "tool_name": "apply_patch",
  "tool_input": {
    "patch": "*** Update File: src/gameplay/health.gd\n..."
  }
}
```

## PostToolUse

Fired after a tool completes. **Cannot undo or prevent the side effect.** Exit 2
can surface feedback to the model, but it is not a pre-execution block.

### PostToolUse: apply_patch

```json
{
  "tool_name": "apply_patch",
  "tool_input": {
    "patch": "*** Update File: assets/data/enemy_stats.json\n..."
  },
  "tool_output": "Patch applied successfully"
}
```

## SubagentStart

Fired when a subagent is spawned via the subagent tool.

```json
{
  "agent_id": "agent-abc123",
  "agent_type": "game-designer",
  "model": "...",
  "description": "Design the combat healing mechanic"
}
```

## SubagentStop

Fired when a subagent finishes. The payload uses the same `agent_id` and
`agent_type` fields as `SubagentStart`, plus the completion status and the last
assistant message when available.

## SessionStart

Fired when a Codex CLI session begins. **No stdin input** — the hook just runs and its stdout is shown to Codex as context.

## PreCompact

Fired before context window compression. **No stdin input** — the hook runs to save state before compression occurs.

## SessionEnd

Fired when the Codex CLI session ends. **No stdin input** — the hook runs for
cleanup and logging. Use `Stop` for per-turn continuation logic, not session
archival.

## Exit Code Reference

| Exit Code | Meaning | Applicable Events |
|-----------|---------|-------------------|
| 0 | Allow / Success | All events |
| 2 | Block/feedback (stderr shown to Codex) | PreToolUse blocks; PostToolUse reports feedback only |
| Other | Treated as error, tool proceeds | All events |

## Notes

- Hooks receive JSON on **stdin** (pipe). Use `INPUT=$(cat)` to capture.
- Parse with `jq` if available, fall back to `grep` for cross-platform compatibility.
- On Windows, `grep -P` (Perl regex) is often unavailable. Use `grep -E` (POSIX extended) instead.
- Path separators may be `\` on Windows. Normalize with `sed 's|\\|/|g'` when comparing paths.
- Hook commands in this project change to the repository root before invoking a
  script, so relative paths resolve consistently from a subdirectory session.
