#!/usr/bin/env bash
# Remove the extra layers from a derived project. The gate skips an absent layer.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1

force=0
yes=0
for arg in "$@"; do
  case "$arg" in
    --yes|-y) yes=1 ;;
    --force) force=1 ;;
    help|-h|--help)
      cat <<'TXT'
usage: core-profile.sh [--yes] [--force]

Remove the roles, evals, upstream research, SDK note, tmux helper and
Context Mode engine from a derived project. Also remove the links and
sections that point to them. The template checkout refuses the command
unless you pass --force.
TXT
      exit 0
      ;;
    *) printf 'unknown option: %s\n' "$arg" >&2; exit 2 ;;
  esac
done

if grep -qF '## Create a project from it' README.md 2>/dev/null && [ "$force" -eq 0 ]; then
  printf 'This is the template checkout. Run this in a derived project, or pass --force.\n' >&2
  exit 2
fi

paths=(
  .agents/roles
  .claude
  .codex
  docs/agents/hooks.md
  docs/agents/roles.md
  docs/agents/evaluation.md
  docs/agents/upstream-capabilities.md
  docs/agents/sdk-adapter.md
  docs/agents/context-mode.md
  docs/adr/0003-context-mode-as-context-engine.md
  evals
  scripts/agent-role.sh
  scripts/check-roles.py
  scripts/agent-eval.sh
  scripts/check-sdk-contract.py
  scripts/tmux-agent.sh
  scripts/context-mode.sh
  scripts/skill-hooks.sh
  tests/agent-role.sh
  tests/agent-eval.sh
  tests/tmux-agent.sh
  tests/context-mode.sh
  tests/skill-hooks.sh
  tests/README.md
  licenses/context-mode-Elastic-2.0.txt
  licenses/claude-code-infrastructure-showcase-MIT.txt
  docs/engineering/validation.md
  docs/engineering/readiness.md
)

present=()
for path in "${paths[@]}"; do
  [ -e "$path" ] && present+=("$path")
done
if [ "${#present[@]}" -eq 0 ]; then
  printf 'core profile already applied\n'
  exit 0
fi
if [ "$yes" -eq 0 ]; then
  printf 'Core profile will remove:\n'
  printf '  %s\n' "${present[@]}"
  printf 'Run again with --yes to remove these files and their references.\n'
  exit 2
fi
for path in "${present[@]}"; do
  rm -rf -- "$path"
done

python3 - "$root" <<'PY'
import os
import re
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve()
os.chdir(root)


def read(path):
    file = root / path
    return file.read_text(encoding="utf-8") if file.is_file() else None


def write(path, text):
    (root / path).write_text(text, encoding="utf-8")


def drop_section(path, heading, replacement=""):
    text = read(path)
    if text is None:
        return
    lines = text.splitlines(keepends=True)
    out = []
    i = 0
    found = False
    while i < len(lines):
        if lines[i].strip() == heading:
            found = True
            if replacement:
                out.append(replacement.rstrip("\n") + "\n\n")
            i += 1
            while i < len(lines) and not lines[i].startswith("## "):
                i += 1
            continue
        out.append(lines[i])
        i += 1
    if found:
        write(path, "".join(out))


def drop_bullet(path, needle):
    text = read(path)
    if text is None:
        return
    out = []
    skipping = False
    for line in text.splitlines(keepends=True):
        if not skipping and re.match(r"^\s*[-*] ", line) and needle in line:
            skipping = True
            continue
        if skipping:
            if not line.strip():
                skipping = False
                out.append(line)
                continue
            if line.startswith("  ") or line.startswith("\t"):
                continue
            skipping = False
        out.append(line)
    write(path, "".join(out))


def drop_paragraph(path, needle):
    text = read(path)
    if text is None:
        return
    out = []
    skipping = False
    for line in text.splitlines(keepends=True):
        if not skipping and needle in line and not line.lstrip().startswith("#"):
            skipping = True
            continue
        if skipping:
            if not line.strip():
                skipping = False
                out.append(line)
            continue
        out.append(line)
    write(path, "".join(out))


def replace_paragraph(path, needle, new_text):
    text = read(path)
    if text is None:
        return
    lines = text.splitlines(keepends=True)
    out = []
    replacing = False
    done = False
    for line in lines:
        if not replacing and not done and needle in line:
            replacing = True
            done = True
            out.append(new_text.rstrip("\n") + "\n")
            continue
        if replacing:
            if not line.strip():
                replacing = False
                out.append(line)
            continue
        out.append(line)
    if done:
        write(path, "".join(out))


def drop_table_rows(path, needles):
    text = read(path)
    if text is None:
        return
    out = [
        line
        for line in text.splitlines(keepends=True)
        if not (line.lstrip().startswith("|") and any(n in line for n in needles))
    ]
    write(path, "".join(out))


def drop_lines(path, needles):
    text = read(path)
    if text is None:
        return
    out = [line for line in text.splitlines(keepends=True) if not any(n in line for n in needles)]
    write(path, "".join(out))


def replace(path, old, new):
    text = read(path)
    if text is None or old not in text:
        return
    write(path, text.replace(old, new))


# README: remove the extra-layer bullets and the matching prose.
for needle in (
    "**Roles**",
    "**Evals**",
    "**SDK adapter**",
    "**TUI sessions**",
    "**Upstream**",
    "**Context Mode**",
):
    drop_bullet("README.md", needle)
drop_paragraph("README.md", "The candid assessment")
replace_paragraph(
    "README.md",
    "- **Status:**",
    "- **Status:** core profile. The extra layers are removed; `./bin/tpl check`\n"
    "  checks the core.",
)
replace_paragraph(
    "README.md",
    "The core is the instruction file",
    "The core is the instruction file, the command interface, the gate,\n"
    "initialization, the issue workflow and the push guard. This project removed\n"
    "the extra layers with `./bin/tpl core --yes`. The core is what remains.",
)
replace(
    "README.md",
    "A derived project can drop the roles, evals, Freebuff inventory, SDK note,\n"
    "tmux helper and Context Mode engine. Run:",
    "This project uses the core profile. It has no roles, evals, Freebuff\n"
    "inventory, SDK note, tmux helper or Context Mode engine. To apply it to\n"
    "another project, run:",
)
replace("README.md", "secrets and eval isolation", "secrets and trust")
drop_paragraph("README.md", "They are part of the scaffold, not a menu.")
replace_paragraph(
    "README.md",
    "This template adapts engineering ideas from",
    "This template adapts engineering ideas from\n"
    "[Freebuff](https://github.com/CodebuffAI/freebuff) (Apache-2.0, Copyright\n"
    "CodebuffAI). The 26 Matt Pocock skills are MIT, Ponytail is MIT and Caveman\n"
    "is Apache-2.0. The full credit and licence record is in\n"
    "[`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md).",
)
replace(
    "README.md",
    "docs/agents/           issue tracker, audit, context, roles, evals, security, SDK adapter",
    "docs/agents/           issue tracker, audit, context, routing, security",
)
replace(
    "README.md",
    "docs/engineering/      workflow, standards, build, gates, cleanup, validation",
    "docs/engineering/      workflow, standards, build, gates, cleanup",
)
replace(
    "README.md",
    "scripts/               validate, init, skills, cleanup, ralph, checkpoint, roles, evals",
    "scripts/               validate, init, skills, cleanup, ralph, checkpoint",
)
drop_lines(
    "README.md",
    (
        "evals/                 isolated agent eval scenarios",
        ".agents/roles/         model-neutral role prompts",
    ),
)

# AGENTS: remove the role, eval and SDK paragraphs; keep capabilities and trust.
drop_paragraph("AGENTS.md", "`.agents/roles/` holds prompt contracts")
drop_paragraph("AGENTS.md", "`./bin/tpl eval` runs")
drop_paragraph("AGENTS.md", "The optional Codebuff SDK adapter")
drop_paragraph("AGENTS.md", "When `./bin/tpl context status` reports")
drop_lines(
    "AGENTS.md",
    (
        "| `./bin/tpl role` |",
        "| `./bin/tpl eval` |",
        "| `./bin/tpl context` |",
    ),
)
replace(
    "AGENTS.md",
    "Do not load executable agents, MCP servers or provider code from a clone.\n"
    "`.agents/roles/` and `.agents/custom-skills/` are Markdown only. Installed\n"
    "vendor skills may contain YAML metadata or shell templates; keep them\n"
    "non-executable and never auto-run them. The SDK trust rules are in\n"
    "`docs/agents/security.md`; a repository `.agents` module executes on import.",
    "Do not load executable agents, MCP servers or provider code from a clone.\n"
    "`.agents/custom-skills/` is Markdown only. Installed vendor skills may\n"
    "contain YAML metadata or shell templates; keep them non-executable and never\n"
    "auto-run them. A repository `.agents` module executes on import; the trust\n"
    "rules are in `docs/agents/security.md`.",
)
replace("AGENTS.md", "sequential role passes", "sequential passes")
drop_paragraph("AGENTS.md", "Upstream agent concepts")
drop_lines(
    "bin/tpl",
    (
        "  role           list",
        "  context        report",
        "  eval           run",
    ),
)

# Docs index: drop the two template-only pages; keep the core profile row.
drop_table_rows(
    "docs/README.md",
    ("engineering/readiness.md", "engineering/validation.md"),
)

# Security: remove the role, eval and SDK surface.
replace(
    "docs/agents/security.md",
    "`.agents/roles/` and `.agents/custom-skills/`",
    "`.agents/custom-skills/`",
)
replace("docs/agents/security.md", "The executor role validates", "The agent validates")
replace(
    "docs/agents/security.md",
    "The template is Markdown, shell and Git.",
    "This repository is Markdown, shell and Git.",
)
replace("docs/agents/security.md", "The template needs none.", "This repository needs none.")
replace(
    "docs/agents/security.md",
    "rejects code extensions under the template-owned role and custom-skill\n  directories.",
    "rejects code extensions under the custom-skill directory.",
)
drop_bullet("docs/agents/security.md", "Evals start in a temporary repository")
replace(
    "docs/agents/security.md",
    "The librarian and researcher roles inspect remote sources read-only.",
    "Remote research inspects sources read-only.",
)
replace(
    "docs/agents/security.md",
    "Keep secrets and credentials in the harness or environment, never in a role, skill,",
    "Keep secrets and credentials in the harness or environment, never in a skill,",
)
replace(
    "docs/agents/security.md",
    "the template-owned role and custom-skill directories",
    "the custom-skill directory",
)
drop_section("docs/agents/security.md", "## SDK harness")

# Remove references to the validation and readiness docs the core deletes.
for prefix in ("Template", "Repository"):
    replace(
        "AGENTS.md",
        "- {} status and outstanding requirements:\n  `docs/engineering/validation.md`.".format(prefix),
        "- Status: `./bin/tpl check`.",
    )
replace(
    "CONTRIBUTING.md",
    "Template changes must leave `docs/engineering/validation.md` accurate.",
    "Changes must leave `./bin/tpl check` green.",
)
replace(
    "docs/engineering/quality-gates.md",
    "- Docs and `docs/engineering/validation.md` updated.",
    "- Docs updated.",
)
replace(
    "docs/engineering/workflow.md",
    "- `docs/engineering/validation.md` still describes the truth.",
    "- The document the change invalidated is updated.",
)
replace(
    "docs/agents/audit.md",
    "- docs, `docs/engineering/validation.md` and the ticket are accurate;",
    "- docs and the ticket are accurate;",
)
replace(
    "README.md",
    "run `./bin/tpl check`, update\n  `docs/engineering/validation.md`, push.",
    "run `./bin/tpl check`, push.",
)

# Compatibility: roles and tmux are gone; the capability probe stays.
drop_section("docs/automation/agent-compatibility.md", "## Roles and capability probe")
drop_section("docs/automation/agent-compatibility.md", "## Optional TUI sessions")
replace(
    "docs/automation/agent-compatibility.md",
    "Roles run as separate passes",
    "Sequential passes",
)

# Context management: the engine is gone; the budget and checkpoint stay.
drop_section("docs/agents/context-management.md", "## Evidence routing")

# Policy: remove the Context Mode section and its RTK ownership rule.
drop_section("docs/engineering/agent-policy.md", "## Context Mode: large evidence")
drop_bullet("docs/engineering/agent-policy.md", "- Ownership: Context Mode")
replace(
    "docs/engineering/agent-policy.md",
    "./bin/tpl context status",
    "./bin/tpl capabilities",
)

# Beginner guide: drop the extra-layer rows and commands.
drop_table_rows("docs/beginner-guide.md", ("| Roles |", "| Evals |"))
replace(
    "docs/beginner-guide.md",
    "- **MCP**: a standard way to give an agent extra local tools. Context Mode uses\n"
    "  it. It is optional.",
    "- **MCP**: a standard way to give an agent extra local tools. The template\n"
    "  needs none.",
)
drop_lines("docs/beginner-guide.md", ("`./bin/tpl context status`",))
replace(
    "docs/beginner-guide.md",
    "Run `./bin/tpl capabilities` and `./bin/tpl context status`. These report\n"
    "what the session can do. Nothing is assumed.",
    "Run `./bin/tpl capabilities`. It reports what the session can do. Nothing is\n"
    "assumed.",
)
drop_bullet("docs/beginner-guide.md", "context-mode.md")

# Quality gate docs: drop the checks for absent layers.
for needle in (
    "- C29:",
    "- C31:",
    "- C32:",
    "- C34:",
    "- C36:",
    "- C37:",
    "- C38:",
    "- C39-C47",
):
    drop_bullet("docs/engineering/quality-gates.md", needle)
replace(
    "docs/engineering/quality-gates.md",
    "- C26: the four new skills and four docs exist.",
    "- C26: the audit, context, discovery and orchestration skills and their docs exist.",
)

# Notices: keep a short Freebuff credit; drop the SDK and Context Mode entries.
drop_section(
    "THIRD_PARTY_NOTICES.md",
    "## Freebuff and Codebuff SDK",
    "## Freebuff\n\n"
    "- Source: <https://github.com/CodebuffAI/freebuff>\n"
    "- Licence: Apache-2.0, Copyright CodebuffAI\n"
    "- Use: engineering concepts adapted into Markdown and shell; no upstream\n"
    "  Freebuff files are vendored.",
)
drop_section("THIRD_PARTY_NOTICES.md", "## Context Mode")

# Remove links to files that no longer exist, except in vendor skills.
link_pattern = re.compile(r"(!?)\[([^\]]*)\]\(([^)\s]+)(?:\s+\"[^\"]*\")?\)")
for file in root.rglob("*.md"):
    rel = file.relative_to(root)
    if rel.parts[:2] == (".agents", "skills") or ".git" in rel.parts:
        continue
    text = file.read_text(encoding="utf-8")
    if "](" not in text:
        continue

    def clean(match):
        bang, label, target = match.group(1), match.group(2), match.group(3)
        if target.startswith(("http://", "https://", "mailto:", "tel:", "#")):
            return match.group(0)
        bare = target.split("#", 1)[0].split("?", 1)[0]
        if not bare:
            return match.group(0)
        resolved = (root / bare.lstrip("/")) if bare.startswith("/") else (file.parent / bare)
        try:
            resolved.resolve().relative_to(root)
        except ValueError:
            return match.group(0)
        if resolved.exists():
            return match.group(0)
        return "" if bang else label

    updated = link_pattern.sub(clean, text)
    if updated != text:
        file.write_text(updated, encoding="utf-8")
PY

printf 'core profile applied; run ./bin/tpl check\n'
