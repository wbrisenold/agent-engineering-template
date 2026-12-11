#!/usr/bin/env bash
# Point a new project at itself. Local identity first; GitHub labels after.
# Works without gh: the local edits still run, and the GitHub steps stay pending.
# Idempotent: safe to run again; existing values are kept.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1

enable_template=0
blank=0
repo_arg=""
title_arg=""
purpose="Project repository"
while [ "$#" -gt 0 ]; do
  case "$1" in
    --enable-template) enable_template=1; shift ;;
    --blank) blank=1; shift ;;
    --repo)
      [ "$#" -ge 2 ] || { printf '%s needs a value\n' "$1" >&2; exit 2; }
      repo_arg=$2; shift 2 ;;
    --title)
      [ "$#" -ge 2 ] || { printf '%s needs a value\n' "$1" >&2; exit 2; }
      title_arg=$2; shift 2 ;;
    --purpose)
      [ "$#" -ge 2 ] || { printf '%s needs a value\n' "$1" >&2; exit 2; }
      purpose=$2; shift 2 ;;
    -h|--help)
      printf 'Usage: %s [--repo OWNER/NAME] [--title TITLE] [--purpose TEXT] [--blank] [--enable-template]\n' "${0##*/}"
      exit 0 ;;
    *)
      printf 'unknown option: %s\n' "$1" >&2; exit 2 ;;
  esac
done
case "$purpose" in
  *'|'*) printf 'the purpose must not contain a pipe\n' >&2; exit 2 ;;
esac
if [ "$blank" -eq 1 ] && [ "$enable_template" -eq 1 ]; then
  printf '%s\n' '--blank and --enable-template cannot be used together.' >&2
  exit 2
fi

if [ -x scripts/harness.sh ]; then
  if harness_line=$(scripts/harness.sh detect 2>/dev/null); then
    printf 'Harness: %s\n' "$harness_line"
  else
    printf 'Harness: ambiguous; ask the user to pick Freebuff, Claude Code or Codex, then run ./bin/tpl harness setup.\n'
  fi
fi

old_slug=wbrisenold/agent-engineering-template
old_title="Agent Engineering Template"
old_name=agent-engineering-template

remote_repo() {
  local remote=$1 path
  case "$remote" in
    https://github.com/*) path=${remote#https://github.com/} ;;
    git@github.com:*) path=${remote#git@github.com:} ;;
    ssh://git@github.com/*) path=${remote#ssh://git@github.com/} ;;
    *) return 1 ;;
  esac
  path=${path%.git}
  path=${path%/}
  printf '%s' "$path"
}

title_from_name() {
  local n=$1 word first out=""
  while [ "${n#-}" != "$n" ]; do n=${n#-}; done
  local words=()
  IFS='-' read -r -a words <<< "$n"
  for word in "${words[@]}"; do
    case "$word" in
      devops) word=DevOps ;;
      ai) word=AI ;;
      api) word=API ;;
      cli) word=CLI ;;
      ci) word=CI ;;
      mcp) word=MCP ;;
      sdk) word=SDK ;;
      ui) word=UI ;;
      *)
        first=$(printf '%s' "${word:0:1}" | tr '[:lower:]' '[:upper:]')
        word="${first}${word:1}" ;;
    esac
    out="${out:+$out }$word"
  done
  printf '%s' "$out"
}

# Read the remote first. It is local and quick; gh is only a fallback.
gh_ready=0
repo=$repo_arg
if [ -z "$repo" ]; then
  remote=$(git remote get-url origin 2>/dev/null || true)
  repo=$(remote_repo "$remote" 2>/dev/null || true)
fi
if [ -z "$repo" ] && command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  gh_ready=1
  repo=$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)
fi
if [ -z "$repo" ]; then
  printf 'No GitHub repository found. Add an origin remote or pass --repo OWNER/NAME.\n' >&2
  exit 1
fi

owner=${repo%%/*}
name=${repo#*/}
if [ -z "$owner" ] || [ -z "$name" ] || [ "$name" = "$repo" ]; then
  printf 'Invalid repository: %s. Use OWNER/NAME.\n' "$repo" >&2
  exit 2
fi
case "$owner$name" in
  *[!A-Za-z0-9._-]*)
    printf 'Invalid repository: %s. Use OWNER/NAME with letters, digits, dot, dash or underscore.\n' "$repo" >&2
    exit 2 ;;
esac

title=${title_arg:-$(title_from_name "$name")}
printf 'Repository: %s\n' "$repo"
printf 'Title: %s\n' "$title"

if [ "$repo" = "$old_slug" ]; then
  printf 'This is the template repository; the identity is unchanged.\n'
else
  python3 - "$repo" "$title" "$name" "$purpose" "$root" "$enable_template" \
    "$old_slug" "$old_title" "$old_name" <<'PY'
import os
import pathlib
import subprocess
import sys

(repo, title, name, purpose, root, enable_template,
 old_slug, old_title, old_name) = sys.argv[1:10]
root = pathlib.Path(os.path.realpath(root))
skip = {"scripts/init-repo.sh", "scripts/validate.sh", "scripts/blank-template.sh"}

try:
    out = subprocess.check_output(["git", "-C", str(root), "ls-files", "-z"])
except subprocess.CalledProcessError:
    sys.exit("not a git checkout")
files = [part.decode() for part in out.split(b"\0") if part]

edits = {}
if enable_template == "0":
    edits["README.md"] = [
        ("""## Create a project from it

1. GitHub → **Use this template** → **Create a new repository**.
2. Clone the new repository into its canonical path.
3. Start an agent and say: **initialize this repository**.
4. The agent runs `scripts/init-repo.sh`, then follows the
   `setup-matt-pocock-skills` skill once to complete the tracker, the five
   triage labels and the domain docs. It runs `./bin/tpl check` last.

Initialization is idempotent; running it twice changes nothing that exists.
""",
         """## Run it

1. Clone this repository into its canonical path.
2. Run `./bin/tpl bootstrap` once for prerequisites.
3. Start an agent with `AGENTS.md` as its instructions. Run
   `./bin/tpl check` for the quality gate.
"""),
        ("This template makes the setup explicit",
         "This repository makes the setup explicit"),
        ("The template can be the control repository",
         "This repository can be the control repository"),
        ("## Update the template and skills",
         "## Update this repository and skills"),
        ("- Template docs and scripts:",
         "- Repository docs and scripts:"),
    ]
    edits["CODEOWNERS"] = [("@wbrisenold", "@" + repo.split("/")[0])]
    edits["docs/getting-started.md"] = [(
        """## 1. Create the repository

Use **Use this template** on GitHub, or:

```bash
gh repo create <you>/<project> --template wbrisenold/agent-engineering-template --public --clone
cd <project>
```
""",
        """## 1. Clone the repository

```bash
git clone https://github.com/{}.git
cd {}
```
""".format(repo, name))]
    edits["docs/beginner-guide.md"] = [
        ("""## 2. Make your own repository

A repository is a folder that Git tracks, with its full history. Do **not**
copy this template with a plain `git clone`.

A clone keeps the link to this repository. Your first push would then land in
the wrong place, and the setup script would edit this repository instead of
yours.

Use the template button instead:

1. Open <https://github.com/wbrisenold/agent-engineering-template>.
2. Press **Use this template**, then **Create a new repository**.
3. Name it, for example `sleep-tracker`. Choose private if you are unsure.
4. Clone **your** new repository to your computer.

Or do the same with the GitHub command line tool:

```bash
gh repo create <you>/sleep-tracker --template wbrisenold/agent-engineering-template --private --clone
cd sleep-tracker
```
""",
         """## 2. Get the repository

A repository is a folder that Git tracks, with its full history.

Clone this repository:

```bash
git clone https://github.com/{}.git
cd {}
```
         """.format(repo, name)),
        ("It supports this template.", "It supports this repository."),
        ("| Plain clone, then rename the folder | Your first push goes to this template | Use **Use this template** |\n", ""),
    ]
    edits["AGENTS.md"] = [
        ("- Template status and outstanding requirements:",
         "- Repository status and outstanding requirements:"),
    ]
    edits["docs/agents/issue-tracker.md"] = [(
        """New repositories made from this template must run `scripts/init-repo.sh` and
the `setup-matt-pocock-skills` skill once so their tracker, labels and docs
point at themselves, not at the template.
""",
        """The initialize flow runs `scripts/init-repo.sh` and the
`setup-matt-pocock-skills` skill once, so the tracker, labels and docs point at
this repository.
""")]

changed = []

def read_text(path):
    try:
        data = path.read_bytes()
    except OSError:
        return None
    if b"\0" in data[:8192]:
        return None
    try:
        return data.decode("utf-8")
    except UnicodeDecodeError:
        return None

for rel in files:
    if rel in skip or rel.startswith(".agents/"):
        continue
    path = root / rel
    text = read_text(path)
    if text is None:
        continue
    updated = text
    for old, replacement in edits.get(rel, []):
        updated = updated.replace(old, replacement)
    updated = updated.replace(old_slug, repo).replace(old_title, title)
    updated = updated.replace("This affects the template itself",
                              "This affects this repository")
    if enable_template == "0":
        updated = updated.replace("This template", "This repository")
        updated = updated.replace("this template", "this repository")
    if rel in ("scripts/context-mode.sh", "docs/agents/context-mode.md"):
        updated = updated.replace(old_name, name)
    if updated != text:
        path.write_text(updated)
        changed.append(rel)

registry = root / "docs/engineering/repositories.md"
if registry.exists():
    text = registry.read_text()
    home = str(pathlib.Path.home())
    display = "~" + str(root)[len(home):] if str(root).startswith(home + "/") else str(root)
    row = "| {} | managed | {} | github.com/{} | `{}` | `./bin/tpl check` |".format(
        name, purpose, repo, display)
    lines = text.splitlines()
    replaced = False
    for index, line in enumerate(lines):
        if line.startswith("| {} |".format(old_name)) or line.startswith("| {} |".format(name)):
            lines[index] = row
            replaced = True
            break
    if not replaced:
        for index, line in enumerate(lines):
            if line.startswith("| --- |"):
                lines.insert(index + 1, row)
                replaced = True
                break
    if replaced:
        updated = "\n".join(lines) + "\n"
        if updated != text:
            registry.write_text(updated)
            if "docs/engineering/repositories.md" not in changed:
                changed.append("docs/engineering/repositories.md")

offenders = []
for rel in files:
    if rel in skip or rel.startswith(".agents/"):
        continue
    text = read_text(root / rel)
    if text is None:
        continue
    if enable_template == "0" and ("this template" in text or "This template" in text):
        offenders.append("{}: template self-reference".format(rel))
        continue
    for label, needle in (
        ("old repository", old_slug),
        ("old title", old_title),
        ("old name", old_name),
        ("template issue text", "This affects the template itself"),
    ):
        if needle in text:
            offenders.append("{}: {}".format(rel, label))
            break

leftovers = {}
if enable_template == "0":
    leftovers = {
        "README.md": [
            "## Create a project from it", "Use this template", "--template ",
            "This template makes", "The template can be", "Update the template",
            "Template docs and scripts", "supports this template",
        ],
        "docs/getting-started.md": [
            "## 1. Create the repository", "Use this template", "--template ",
        ],
        "docs/beginner-guide.md": [
            "## 2. Make your own repository", "Use this template", "--template ",
            "supports this template",
        ],
        "AGENTS.md": ["Template status"],
        "docs/agents/issue-tracker.md": ["made from this template"],
    }
for rel, needles in leftovers.items():
    text = read_text(root / rel)
    if text is None:
        continue
    for needle in needles:
        if needle in text:
            offenders.append("{}: {!r}".format(rel, needle))
            break

if offenders:
    print("Identity is incomplete:", file=sys.stderr)
    for item in offenders:
        print("  " + item, file=sys.stderr)
    print("Fix these files, then run this script again.", file=sys.stderr)
    sys.exit(1)

print("Identity updated in {} file(s).".format(len(changed)))
for rel in changed:
    print("  " + rel)
PY
fi

if [ -x scripts/install-hooks.sh ] && [ -x .githooks/pre-push ]; then
  scripts/install-hooks.sh >/dev/null 2>&1 || printf 'warning: push guard not installed\n' >&2
fi

if [ "$blank" -eq 1 ]; then
  "$root/scripts/blank-template.sh" --yes
fi

if [ "$gh_ready" -eq 0 ] && command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
  gh_ready=1
fi
if [ "$gh_ready" -eq 0 ]; then
  printf '\nPending: labels and issues need gh.\n'
  [ "$enable_template" -eq 1 ] && printf 'The template flag is also pending.\n'
  printf 'Local identity is done. Run after login: gh auth login && %s\n' "$0"
  exit 0
fi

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

printf 'Done. Verify with: gh repo view %s --json nameWithOwner,isTemplate,visibility\n' "$repo"
printf 'Next: read .agents/skills/setup-matt-pocock-skills/SKILL.md and follow it once.\n'
