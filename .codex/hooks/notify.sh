#!/usr/bin/env bash
# PermissionRequest hook — fires when Codex pauses for your approval.
#
# Codex has no Notification event; PermissionRequest is the equivalent moment
# (the agent is blocked and wants the human). Sends a desktop notification on
# macOS, Linux and Windows, and is a silent no-op anywhere else.
#
# Observe-only: never writes a decision to stdout, so approval flow is unchanged.

INPUT=$(cat)

if command -v jq >/dev/null 2>&1; then
  MESSAGE=$(printf '%s' "$INPUT" | jq -r '.tool_input.description // .permission_request.description // .message // .reason // .tool_name // empty' 2>/dev/null)
fi
if [ -z "${MESSAGE:-}" ]; then
  MESSAGE=$(printf '%s' "$INPUT" | grep -oE '"(description|message|reason|tool_name)"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed 's/.*:[[:space:]]*"//;s/"$//')
fi
[ -z "$MESSAGE" ] && MESSAGE="Codex needs your attention"
MESSAGE=$(printf '%s' "$MESSAGE" | head -c 200)

TITLE="Claude Code Game Studios"

case "$(uname -s 2>/dev/null)" in
  Darwin)
    if command -v osascript >/dev/null 2>&1; then
      SAFE=$(printf '%s' "$MESSAGE" | sed 's/"/\\"/g')
      osascript -e "display notification \"$SAFE\" with title \"$TITLE\"" >/dev/null 2>&1
    fi
    ;;
  Linux)
    command -v notify-send >/dev/null 2>&1 && notify-send "$TITLE" "$MESSAGE" >/dev/null 2>&1
    ;;
  MINGW*|MSYS*|CYGWIN*)
    if command -v powershell.exe >/dev/null 2>&1; then
      SAFE=$(printf '%s' "$MESSAGE" | sed "s/'/''/g")
      powershell.exe -NonInteractive -WindowStyle Hidden -Command "
        Add-Type -AssemblyName System.Windows.Forms
        \$n = New-Object System.Windows.Forms.NotifyIcon
        \$n.Icon = [System.Drawing.SystemIcons]::Information
        \$n.Visible = \$true
        \$n.ShowBalloonTip(5000, '$TITLE', '$SAFE', 'Info')
        Start-Sleep -Seconds 5
        \$n.Dispose()" >/dev/null 2>&1
    fi
    ;;
esac

exit 0
