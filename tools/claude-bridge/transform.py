"""Bidirectional text transforms between the Codex-native sources and the
generated Claude Code tree.

The Codex layout is the source of truth:

    AGENTS.md, */AGENTS.md      project instructions
    .agents/skills/<n>/SKILL.md skills
    .agents/docs, .agents/rules shared reference docs
    .codex/agents/*.toml        subagents
    .codex/hooks.json           lifecycle hooks

`build.py` renders that into `.claude/` for Claude Code users. `migrate.py`
(one-shot) went the other way when the repo was converted.

Every rule below is a literal (claude, codex) pair applied in order for
claude->codex and in reverse order for codex->claude, so the mapping is
round-trippable. Add new rules to PAIRS only -- never to one direction.
"""

import re

# Ordered most-specific first. (claude_side, codex_side)
PAIRS = [
    # --- paths -------------------------------------------------------------
    (".claude/docs/templates/", ".agents/templates/"),
    (".claude/docs/CLAUDE-local-template.md", ".agents/docs/AGENTS-local-template.md"),
    (".claude/skills/", ".agents/skills/"),
    (".claude/agents/", ".codex/agents/"),
    (".claude/agent-memory/", ".agents/memory/"),
    (".claude/hooks/", ".codex/hooks/"),
    (".claude/rules/", ".agents/rules/"),
    (".claude/docs/", ".agents/docs/"),
    (".claude/settings.json", ".codex/config.toml"),
    (".claude/statusline.sh", ".codex/statusline.sh"),
    (".claude/", ".agents/"),  # generic fallback; the specific rules above win
    # --- instruction file --------------------------------------------------
    ("CLAUDE.md", "AGENTS.md"),
    # --- delegation --------------------------------------------------------
    ("as **parallel subagents** via Task", "as **parallel subagents**"),
    ("via Task in parallel", "in parallel, one subagent each"),
    ("via Task", "via a subagent"),
    ("the Task tool", "the subagent tool"),
    ("Task tool", "subagent tool"),
    ("`subagent_type:", "`subagent:"),  # always backticked in the corpus
    # --- tools -------------------------------------------------------------
    # --- product names -----------------------------------------------------
    ("Claude Code", "Codex CLI"),
    ("Claude", "Codex"),
    ("`AskUserQuestion`", "a **numbered-choice question**"),
    ("AskUserQuestion", "a numbered-choice question"),
    ("`TodoWrite`", "the **plan tool**"),
    ("TodoWrite", "the plan tool"),
    ("the Read tool", "the file-read tool"),
    ("Write/Edit tools", "the apply_patch tool"),
    ("the Write tool", "the file-write tool"),
    ("the Edit tool", "the apply_patch tool"),
    ("the Bash tool", "the shell tool"),
]


# Literals that must survive both directions untouched (project name, paths).
PROTECTED = [
    "Claude Code Game Studios",
    "claude-bridge",
    "CLAUDE-local-template",
]


def _apply(text, src, dst):
    for i, lit in enumerate(PROTECTED):
        text = text.replace(lit, f"\x00{i}\x00")
    # Longest source string first, so specific rules win over the generic
    # prefixes they contain regardless of declaration order.
    for pair in sorted(PAIRS, key=lambda p: len(p[src]), reverse=True):
        text = text.replace(pair[src], pair[dst])
    for i, lit in enumerate(PROTECTED):
        text = text.replace(f"\x00{i}\x00", lit)
    return text


def _rewrite_invocations(text, skills, to_codex):
    """`/skill-name` <-> `$skill-name`, restricted to real skill names so that
    path fragments like design/gdd are never touched."""
    if not skills:
        return text
    names = "|".join(sorted((re.escape(s) for s in skills), key=len, reverse=True))
    if to_codex:
        # `/skill arg` -> `$skill arg`
        text = re.sub(r"`/(" + names + r")((?:\s[^`]*)?)`", r"`$\1\2`", text)
        # bare /skill in prose; the lookbehind keeps path fragments intact
        return re.sub(r"(?<![\w/`$])/(" + names + r")\b", r"$\1", text)
    text = re.sub(r"`\$(" + names + r")((?:\s[^`]*)?)`", r"`/\1\2`", text)
    return re.sub(r"(?<![\w/`$])\$(" + names + r")\b", r"/\1", text)


def _shell_escape(text, skills, escape):
    """Codex invokes skills as `$name`, which a shell would expand as a
    variable. Inside .sh sources the `$` is backslash-escaped; comments are left
    alone because the shell never expands them."""
    if not skills:
        return text
    names = "|".join(sorted((re.escape(s) for s in skills), key=len, reverse=True))
    pattern = (r"(?<!\\)\$(" + names + r")\b") if escape else (r"\\\$(" + names + r")\b")
    repl = r"\\$\1" if escape else r"$\1"
    out = []
    for line in text.split("\n"):
        out.append(line if line.lstrip().startswith("#") else re.sub(pattern, repl, line))
    return "\n".join(out)


def claude_to_codex(text, skills=(), shell=False):
    text = _apply(text, 0, 1)
    text = _rewrite_invocations(text, skills, to_codex=True)
    return _shell_escape(text, skills, escape=True) if shell else text


def codex_to_claude(text, skills=(), shell=False):
    if shell:
        text = _shell_escape(text, skills, escape=False)
    text = _apply(text, 1, 0)
    return _rewrite_invocations(text, skills, to_codex=False)
