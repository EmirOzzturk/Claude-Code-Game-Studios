# Setup Requirements

This template needs a few tools for full functionality. Every hook fails
gracefully when a tool is missing — nothing breaks, you just lose validation.

## Required

| Tool | Purpose | Install |
| ---- | ---- | ---- |
| **Git** | Version control, branch management | [git-scm.com](https://git-scm.com/) |
| **Codex CLI** | The agent runtime | `npm install -g @openai/codex` |

## Recommended

| Tool | Used By | Purpose | Install |
| ---- | ---- | ---- | ---- |
| **jq** | Hooks (8 of 13) | JSON payload parsing | See below |
| **Python 3** | Hooks (5 of 13) | JSON validation, and encoding hook output | [python.org](https://www.python.org/) |
| **Bash** | All hooks | Shell script execution | Native on macOS/Linux |

Python 3 matters more here than under Claude Code: `lib/emit-context.sh` uses it
to JSON-encode context output, falling back to `jq`. With neither installed,
session-start context is printed to stderr instead of entering the model's
context.

### Installing jq

**macOS**: `brew install jq`

**Linux**:
```
sudo apt install jq     # Debian/Ubuntu
sudo dnf install jq     # Fedora
sudo pacman -S jq       # Arch
```

## Enabling hooks

Current Codex releases enable hooks by default. For older clients, add the
canonical feature flag to `~/.codex/config.toml`:

```toml
[features]
hooks = true
```

Then run `/hooks` inside Codex to review and trust the project's definitions.

## Platform Notes

### macOS / Linux
Bash is native. Install `jq` and `python3` for full hook support.

### Windows
**Codex hooks do not run on Windows.** Everything else works — skills,
subagents, `AGENTS.md`, the sandbox — but the 13 validation and context hooks
stay silent. Two options if you need them:

- Run Codex under WSL2, where the hooks work normally.
- Or use the generated Claude Code tree (`.claude/`), where the equivalent hooks
  are supported on Windows. See `docs/CODEX-SETUP.md`.

## Verifying Your Setup

```bash
codex --version
git --version
bash --version
jq --version           # optional
python3 --version      # optional
```

Inside Codex, `/status` shows the effective merged configuration and `/hooks`
shows which hooks are loaded and trusted.

## What Happens Without Optional Tools

| Missing Tool | Effect |
| ---- | ---- |
| **jq** | Commit validation, push protection, asset validation and the audit hooks skip their checks. Commits and pushes still work. |
| **Python 3** | JSON data-file validation is skipped, and hook context output falls back to `jq`. |
| **Both** | Hooks exit 0 without validating, and session context is printed to stderr rather than injected. You are flying without safety nets. |
