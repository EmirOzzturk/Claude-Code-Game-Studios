#!/usr/bin/env bash
# Prints every file path referenced by a PostToolUse payload, one per line.
#
# Codex routes file writes through apply_patch rather than distinct Write/Edit
# tools, so the path can appear as tool_input.file_path, tool_input.path, or
# only inside the patch body ("*** Update File: <path>"). This covers all three.
if [ "$#" -gt 0 ]; then
    INPUT="$1"
else
    INPUT=$(cat)
fi

if command -v jq >/dev/null 2>&1; then
    printf '%s' "$INPUT" | jq -r '
        [ .tool_input.file_path?, .tool_input.path?, .tool_input.filename? ]
        | map(select(. != null and . != "")) | .[]' 2>/dev/null
else
    printf '%s' "$INPUT" | grep -oE '"(file_path|path|filename)"[[:space:]]*:[[:space:]]*"[^"]*"' \
        | sed 's/.*:[[:space:]]*"//;s/"$//'
fi

# apply_patch bodies carry the path in their action headers.
printf '%s' "$INPUT" | grep -oE '\*\*\* (Add|Update|Delete) File: [^"\\]+' \
    | sed 's/.*File: //'
