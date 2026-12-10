#!/usr/bin/env bash
# Point a new project at itself: issues, labels, optional template flag.
# Idempotent: safe to run again; existing values are kept.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
enable_template=0
[ "${1:-}" = "--enable-template" ] && enable_template=1

command -v gh >/dev/null 2>&1 || { printf 'gh is required\n' >&2; exit 1; }
gh auth status >/dev/null 2>&1 || { printf 'gh is not authenticated\n' >&2; exit 1; }
repo=$(gh repo view --json nameWithOwner -q .nameWithOwner) || { printf 'no GitHub remote here\n' >&2; exit 1; }
printf 'Repository: %s\n' "$repo"

create_label() {
  local name=$1 color=$2 desc=$3
  gh label create "$name" --color "$color" --description "$desc" --force >/dev/null
  printf '  label %s\n' "$name"
}
create_label needs-triage f9d0c4 "Maintainer must evaluate this issue"
create_label needs-info d4c5f9 "Waiting on the reporter for information"
create_label ready-for-agent 0e8a16 "Fully specified, ready for an agent"
create_label ready-for-human 1d76db "Needs a human to implement"
create_label wontfix ffffff "Will not be actioned"

gh repo edit "$repo" --enable-issues >/dev/null
printf '  issues enabled\n'

if [ "$enable_template" -eq 1 ]; then
  gh api -X PATCH "repos/$repo" -F is_template=true >/dev/null
  printf '  template flag on\n'
fi

# Point the tracker docs at this repository when it is not the template.
if [ "$repo" != "wbrisenold/agent-engineering-template" ]; then
  python3 - "$repo" <<'PY'
import pathlib, sys
repo = sys.argv[1]
title = " ".join(word.capitalize() for word in repo.split("/")[1].split("-"))
for name in ("README.md", "AGENTS.md", "CONTRIBUTING.md",
             "docs/agents/issue-tracker.md", "docs/getting-started.md"):
    path = pathlib.Path(name)
    if not path.exists():
        continue
    text = path.read_text()
    updated = text.replace("wbrisenold/agent-engineering-template", repo)
    if name == "README.md":
        updated = updated.replace("# Agent Engineering Template", f"# {title}", 1)
    if updated != text:
        path.write_text(updated)
        print(f"  identity updated in {name}")
PY
fi

printf 'Done. Verify with: gh repo view %s --json nameWithOwner,isTemplate,visibility\n' "$repo"
