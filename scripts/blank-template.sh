#!/usr/bin/env bash
# First-run blank profile: remove template credits and empty the README.
# Keeps the licence notices that the retained material requires.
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
usage: blank-template.sh [--yes] [--force]

Turn a derived project into a blank project:
  - run the core profile (remove roles, evals, research, SDK note, tmux, Context Mode)
  - remove the template guides, competitor and reference pages, the environment
    audit and the ADRs
  - empty README.md and docs/README.md
  - remove the template author from the project licence and prose
  - keep the template MIT, Freebuff Apache and skill licence notices

The template checkout refuses the command unless you pass --force.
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

plan="scripts/core-profile.sh
docs/beginner-guide.md
docs/getting-started.md
docs/engineering/competitors.md
docs/engineering/references.md
docs/engineering/environment-audit.md
docs/adr/*.md"
if [ "$yes" -eq 0 ]; then
  printf 'Blank profile will remove or empty:\n'
  printf '  %s\n' "$plan"
  printf '  README.md\n  docs/README.md\n  the template credit prose and licence attribution\n'
  printf 'Run again with --yes to apply it.\n'
  exit 2
fi

if [ -x scripts/core-profile.sh ]; then
  if [ "$force" -eq 1 ]; then
    scripts/core-profile.sh --yes --force
  else
    scripts/core-profile.sh --yes
  fi
fi
rm -rf -- docs/beginner-guide.md docs/getting-started.md \
  docs/engineering/competitors.md docs/engineering/references.md \
  docs/engineering/environment-audit.md
if [ -d docs/adr ]; then
  find docs/adr -type f -name '*.md' -delete
fi

remote=$(git remote get-url origin 2>/dev/null || true)
slug=""
case "$remote" in
  https://github.com/*) slug=${remote#https://github.com/} ;;
  git@github.com:*) slug=${remote#git@github.com:} ;;
  ssh://git@github.com/*) slug=${remote#ssh://git@github.com/} ;;
esac
slug=${slug%%.git}
slug=${slug%/}
owner=${slug%%/*}
holder=$(git config user.name 2>/dev/null || true)
[ -n "$holder" ] || holder="$owner"
[ -n "$holder" ] || holder="the repository owner"

python3 - "$root" "$holder" "$slug" <<'PY'
import datetime
import os
import re
import sys
from pathlib import Path

root = Path(sys.argv[1]).resolve()
holder = sys.argv[2].strip() or "the repository owner"
slug = sys.argv[3].strip()
owner = slug.split("/")[0] if slug else ""
os.chdir(root)


def read(path):
    file = root / path
    return file.read_text(encoding="utf-8") if file.is_file() else None


def write(path, text):
    file = root / path
    file.parent.mkdir(parents=True, exist_ok=True)
    file.write_text(text, encoding="utf-8")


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


def replace(path, old, new):
    text = read(path)
    if text is None or old not in text:
        return
    write(path, text.replace(old, new))


# Preserve the template MIT notice, then give the project its own licence.
original_license = read("LICENSE")
if original_license and "Wilkens Brisenold" in original_license:
    write("licenses/template-MIT.txt", original_license)
apache = read("licenses/caveman-Apache-2.0.txt")
if apache:
    write("licenses/freebuff-Apache-2.0.txt", apache)
write(
    "LICENSE",
    f"""MIT License

Copyright (c) {datetime.date.today().year} {holder}

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
""",
)

# No README content and no template guides.
write("README.md", "")
write("docs/README.md", "")

# Legal notices for the template, the adapted security material and the skills.
write(
    "THIRD_PARTY_NOTICES.md",
    """# Third-party notices

This project was created from `agent-engineering-template` and includes skills
under `.agents/skills/`. Their licences:

## Template

- Source: <https://github.com/wbrisenold/agent-engineering-template>
- Licence: MIT, Copyright (c) 2026 Wilkens Brisenold
- Text: `licenses/template-MIT.txt`
- Use: project structure and methodology; no source code copied.

## HeyNina101

- Source: <https://github.com/HeyNina101/generative_ai_project>
- Licence: MIT
- Use: structure and methodology informed the template; no source code copied.

## Ponytail

- Licence: MIT
- Text: `licenses/ponytail-MIT.txt`

## Caveman

- Licence: Apache-2.0
- Text: `licenses/caveman-Apache-2.0.txt`

## Matt Pocock skills

- Licence: MIT
- Text: `licenses/mattpocock-MIT.txt`

## Agency Agents

- Licence: MIT, Copyright (c) 2025 AgentLand Contributors
- Text: `licenses/agency-agents-MIT.txt`
- Use: the optional `./bin/tpl agency` command; no agents are installed.

## Freebuff

- Source: <https://github.com/CodebuffAI/freebuff>
- Licence: Apache-2.0, Copyright CodebuffAI
- Text: `licenses/freebuff-Apache-2.0.txt`
- Use: engineering concepts adapted into Markdown and shell; no upstream
  Freebuff files are vendored. The security boundary adapts ideas from the
  Freebuff repository.
""",
)

# Make the canonical files describe this repository, not the template.
replace(
    "AGENTS.md",
    """A reusable, local-first template for building software with AI coding agents.
It carries engineering standards, agent instructions, skills, scripts and
quality gates. It is not an application. Each project created from it owns its
own source, dependencies, tests, history and issue tracker.""",
    """A local-first repository for building software with AI coding agents. It
carries engineering standards, agent instructions, skills, scripts and quality
gates. It owns its source, dependencies, tests, history and issue tracker.""",
)
replace("CONTRIBUTING.md", "Open a pull request with the template.", "Open a pull request.")
replace(
    "CONTRIBUTING.md",
    "Template changes must leave `docs/engineering/validation.md` accurate.",
    "Changes must leave `./bin/tpl check` green.",
)
replace(
    "SECURITY.md",
    "This policy covers the template's scripts, agent instructions, CI and\ndocumentation. A repository created from the template owns its own policy.",
    "This policy covers this repository's scripts, agent instructions, CI and\ndocumentation.",
)
security_url = (
    "https://github.com/" + slug + "/security/advisories/new"
    if slug
    else "https://github.com/OWNER/REPO/security/advisories/new"
)
replace(
    "SECURITY.md",
    "https://github.com/wbrisenold/agent-engineering-template/security/advisories/new",
    security_url,
)
replace(
    "docs/engineering/architecture.md",
    "The template is a set of documents, scripts and skills, not an application.",
    "This repository is a set of documents, scripts and skills, not an application.",
)
replace(
    "docs/engineering/architecture.md",
    "Projects created from the template own their code, deps, tests and history.",
    "Downstream projects own their code, deps, tests and history.",
)
replace(
    "docs/engineering/testing.md",
    "The template's own gate checks",
    "This repository's own gate checks",
)
replace(
    "docs/agents/security.md",
    "The template is Markdown, shell and Git.",
    "This repository is Markdown, shell and Git.",
)
replace("docs/agents/security.md", "The template needs none.", "This repository needs none.")
replace(
    "docs/agents/security.md",
    "rejects code extensions under the template-owned role and custom-skill\ndirectories.",
    "rejects code extensions under the custom-skill directory.",
)

# Keep the skills, but remove the template's source-name credit.
replace(
    "AGENTS.md",
    "Skills are installed once, at `.agents/skills/`, from the sources pinned in\n"
    "`skills-lock.json` (`mattpocock/skills`, plus the `ponytail` and `caveman`\n"
    "policy skills). Repository-specific skills live in",
    "Skills are installed once, at `.agents/skills/`, and pinned in\n"
    "`skills-lock.json`. Repository-specific skills live in",
)

# Remove the remaining upstream credit paragraph.
drop_paragraph("docs/agents/security.md", "The upstream Freebuff documentation")

# Remove links to files that the blank profile deleted.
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

# The repository owner, not the template author, owns the new project.
if owner:
    replace("CODEOWNERS", "@wbrisenold", "@" + owner)
PY

printf 'blank profile applied; run ./bin/tpl check\n'
