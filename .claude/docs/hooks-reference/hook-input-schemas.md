# Hook Input/Output Schemas

This documents the JSON payloads each Claude Code hook receives on stdin for
the events used by the generated Claude Code tree.

## PreToolUse

Fired before a tool is executed. A hook can allow the call with exit 0 or block
it with exit 2 and a message on stderr.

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

### PreToolUse: Write

```json
{
  "tool_name": "Write",
  "tool_input": {
    "file_path": "src/gameplay/health.gd",
    "content": "extends Node\n..."
  }
}
```

### PreToolUse: Edit

```json
{
  "tool_name": "Edit",
  "tool_input": {
    "file_path": "src/gameplay/health.gd",
    "old_string": "var health = 100",
    "new_string": "var health: int = 100"
  }
}
```

### PreToolUse: Read

```json
{
  "tool_name": "Read",
  "tool_input": {
    "file_path": "src/gameplay/health.gd"
  }
}
```

## PostToolUse

Fired after a tool completes. **Cannot undo or prevent the side effect.** Exit 2
can surface feedback to the model, but it is not a pre-execution block.

### PostToolUse: Write/Edit

```json
{
  "tool_name": "Edit",
  "tool_input": {
    "file_path": "assets/data/enemy_stats.json",
    "old_string": "\"health\": 50",
    "new_string": "\"health\": 75"
  },
  "tool_output": "File edited successfully"
}
```

## SubagentStart

Fired when a subagent is spawned via the Task tool.

```json
{
  "agent_name": "game-designer",
  "model": "sonnet",
  "description": "Design the combat healing mechanic"
}
```

## SubagentStop

Fired when a subagent finishes. The payload contains the agent name and
completion status when available.

## SessionStart

Fired when a Claude Code session begins. **No stdin input** — the hook runs and
its stdout is shown to Claude as context.

## PreCompact

Fired before context window compression. **No stdin input** — the hook saves
state before compression occurs.

## Stop

Fired when the Claude Code session ends. **No stdin input** — the hook runs for
cleanup and logging.

## Exit Code Reference

| Exit Code | Meaning | Applicable Events |
|-----------|---------|-------------------|
| 0 | Allow / Success | All events |
| 2 | Block/feedback (stderr shown to Claude) | PreToolUse blocks; PostToolUse reports feedback only |
| Other | Treated as error, tool proceeds | All events |

## Notes

- Hooks receive JSON on **stdin** (pipe). Use `INPUT=$(cat)` to capture.
- Parse with `jq` if available, fall back to `grep` for cross-platform compatibility.
- On Windows, `grep -P` (Perl regex) is often unavailable. Use `grep -E` (POSIX extended) instead.
- Path separators may be `\` on Windows. Normalize with `sed 's|\\|/|g'` when comparing paths.
