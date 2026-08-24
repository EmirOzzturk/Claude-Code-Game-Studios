#!/bin/bash
# Codex CLI PostToolUse hook: Validates asset files after apply_patch
# Checks naming conventions for files in assets/ directory
#
# Exit behavior:
#   exit 0 = success or advisory warnings only (non-blocking)
#   exit 2 = feedback/error (the already-applied edit cannot be undone here)
#
# Input schema (PostToolUse): tool_input carries the edited path, or the
# apply_patch body names it in an "*** Update File:" header.

INPUT=$(cat)

# Collect every path the payload touches (apply_patch may carry several).
# Stream the payload to avoid OS argument-size limits on large patches.
PATHS=$(printf '%s' "$INPUT" | bash "$(dirname "$0")/lib/extract-paths.sh" | sed 's|\\|/|g' | sort -u)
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

# Only check files in assets/
if ! echo "$FILE_PATH" | grep -qE '(^|/)assets/'; then
    exit 0
fi

FILENAME=$(basename "$FILE_PATH")
WARNINGS=""   # Style/convention issues -- exit 0 with advisory message
ERRORS=""     # Runtime/build issues -- exit 2 to surface feedback

# ADVISORY: Check naming convention (lowercase with underscores only)
# Naming issues are style violations -- warn but do not block
# Uses grep -E (POSIX) not grep -P (Perl) for Windows Git Bash compatibility
if echo "$FILENAME" | grep -qE '[A-Z[:space:]-]'; then
    WARNINGS="$WARNINGS\n  NAMING: $FILE_PATH must be lowercase with underscores (got: $FILENAME)"
fi

# BLOCKING: Check JSON validity for data files
# Invalid JSON will break runtime loading -- this is a build-breaking error
if echo "$FILE_PATH" | grep -qE '(^|/)assets/data/.*\.json$'; then
    if [ -f "$FILE_PATH" ]; then
        # Find a working Python command
        PYTHON_CMD=""
        for cmd in python python3 py; do
            if command -v "$cmd" >/dev/null 2>&1; then
                PYTHON_CMD="$cmd"
                break
            fi
        done

        if [ -n "$PYTHON_CMD" ]; then
            if ! "$PYTHON_CMD" -m json.tool "$FILE_PATH" > /dev/null 2>&1; then
                ERRORS="$ERRORS\n  FORMAT: $FILE_PATH is not valid JSON — fix syntax errors before continuing"
            fi
        fi
    fi
fi

# Report warnings (advisory -- non-blocking)
if [ -n "$WARNINGS" ]; then
    echo -e "=== Asset Validation: Warnings ===$WARNINGS\n==================================\n(Warnings are advisory. Fix before final commit.)" >&2
fi

# Report errors and surface feedback if any build-breaking issues are found.
if [ -n "$ERRORS" ]; then
    echo -e "=== Asset Validation: ERRORS ===$ERRORS\n================================\nFix these errors before the next build or commit." >&2
    exit 2
fi

exit 0
