#!/usr/bin/env bash
# Wraps a plain-text context script in the JSON envelope Codex expects, so its
# output is injected into the model's context instead of being discarded.
#
# Usage: emit-context.sh <EventName> <script.sh>
#
# Codex hooks communicate over JSON on stdout. The studio context scripts were
# written to print human-readable text, so this adapter captures that text and
# republishes it as hookSpecificOutput.additionalContext.

set -u
EVENT="$1"; SCRIPT="$2"
PAYLOAD=$(cat)

OUTPUT=$(printf '%s' "$PAYLOAD" | bash "$SCRIPT" 2>/dev/null)
[ -z "$OUTPUT" ] && exit 0

if command -v python3 >/dev/null 2>&1; then
    EVENT="$EVENT" CONTEXT="$OUTPUT" python3 -c 'import json,os;print(json.dumps({"hookSpecificOutput":{"hookEventName":os.environ["EVENT"],"additionalContext":os.environ["CONTEXT"]}}))'
elif command -v jq >/dev/null 2>&1; then
    jq -n --arg e "$EVENT" --arg c "$OUTPUT" \
       '{hookSpecificOutput:{hookEventName:$e,additionalContext:$c}}'
else
    # No JSON encoder available — surface the text on stderr so it is at least
    # visible in the transcript, and stay silent on stdout.
    printf '%s\n' "$OUTPUT" >&2
fi
exit 0
