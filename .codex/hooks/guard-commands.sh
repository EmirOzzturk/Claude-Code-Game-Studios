#!/usr/bin/env bash
# PreToolUse (shell) — the Codex port of the old settings.json permissions.deny
# list. Codex has no declarative deny list; blocking is done here instead.
#
# Emits the documented PreToolUse hookSpecificOutput deny response for
# destructive or secret-leaking commands. Everything else exits silently.

INPUT=$(cat)

if command -v jq >/dev/null 2>&1; then
    COMMAND=$(printf '%s' "$INPUT" | jq -r '.tool_input.command // .tool_input.cmd // empty')
else
    COMMAND=$(printf '%s' "$INPUT" | grep -oE '"(command|cmd)"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed 's/.*:[[:space:]]*"//;s/"$//')
fi
[ -z "$COMMAND" ] && exit 0

deny() {
    if command -v python3 >/dev/null 2>&1; then
        REASON="$1" python3 -c 'import json,os;print(json.dumps({"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":os.environ["REASON"]}}))'
    else
        printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"%s"}}\n' "$1"
    fi
    exit 0
}

case "$COMMAND" in
    *"rm -rf"*)             deny "Blocked: recursive force delete. Remove specific paths instead." ;;
    *"git push --force"*|*"git push -f "*) deny "Blocked: force push. Use --force-with-lease after review." ;;
    *"git reset --hard"*)   deny "Blocked: hard reset discards uncommitted work. Stash or commit first." ;;
    *"git clean -f"*)       deny "Blocked: git clean -f deletes untracked files irreversibly." ;;
    sudo\ *|*" sudo "*)     deny "Blocked: sudo is not permitted in this workspace." ;;
    *"chmod 777"*)          deny "Blocked: chmod 777. Use least-privilege permissions." ;;
esac

# Secret files: block reads and writes regardless of the tool used.
if printf '%s' "$COMMAND" | grep -qE '(^|[[:space:];|&])(cat|less|more|head|tail|type)[[:space:]]+[^|;&]*\.env'; then
    deny "Blocked: reading .env files. Ask the user for the value you need."
fi
if printf '%s' "$COMMAND" | grep -qE '>[[:space:]]*[^|;&]*\.env'; then
    deny "Blocked: writing to .env files."
fi

exit 0
