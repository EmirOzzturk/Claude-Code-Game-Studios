#!/bin/bash
# Codex CLI PostToolUse hook: Advises running skill-test after skill file changes
# Fires when any file inside .agents/skills/ is written or edited.
#
# Exit behavior:
#   exit 0 = advisory only (non-blocking)
#
# Input schema (PostToolUse): tool_input carries the edited path, or the
# apply_patch body names it in an "*** Update File:" header.

INPUT=$(cat)

# Collect every path the payload touches (apply_patch may carry several).
PATHS=$(bash "$(dirname "$0")/lib/extract-paths.sh" "$INPUT" | sed 's|\\|/|g' | sort -u)
[ -z "$PATHS" ] && exit 0

# The logic below validates one path at a time, so re-enter once per path.
if [ -z "${_CCGS_SINGLE_PATH:-}" ]; then
    STATUS=0
    while IFS= read -r candidate; do
        [ -z "$candidate" ] && continue
        _CCGS_SINGLE_PATH="$candidate" bash "$0" <<< "$INPUT" || STATUS=$?
    done <<< "$PATHS"
    exit $STATUS
fi
FILE_PATH="$_CCGS_SINGLE_PATH"

# Only act on files inside .agents/skills/
if ! echo "$FILE_PATH" | grep -qE '(^|/)\.agents/skills/'; then
    exit 0
fi

# Extract skill name from path (.agents/skills/[skill-name]/SKILL.md)
SKILL_NAME=$(echo "$FILE_PATH" | grep -oE '\.agents/skills/[^/]+' | sed 's|\.agents/skills/||')

if [ -z "$SKILL_NAME" ]; then
    exit 0
fi

echo "=== Skill Modified: $SKILL_NAME ===" >&2
echo "Run \$skill-test static $SKILL_NAME to validate structural compliance." >&2
echo "====================================" >&2

exit 0
