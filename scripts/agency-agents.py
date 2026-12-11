#!/usr/bin/env python3
"""Install selected agency-agents as Freebuff project skills.

Reads the agency-agents Markdown directly. It does not run the checkout's
installer. Freebuff reads project skills from .agents/skills; it does not
document loading .claude/agents subagents.
"""
import argparse
import json
import re
import subprocess
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = "msitarzewski/agency-agents"
SOURCE_URL = "https://github.com/msitarzewski/agency-agents"


def slugify(text):
    text = re.sub(r"[^a-z0-9]+", "-", text.lower())
    return re.sub(r"-+", "-", text).strip("-")


def split_frontmatter(text):
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return None, text
    end = next((i for i in range(1, len(lines)) if lines[i].strip() == "---"), None)
    if end is None:
        return None, text
    fields = {}
    key = None
    for line in lines[1:end]:
        if not line.strip():
            continue
        if line[:1] in (" ", "\t") and key:
            fields[key] = (fields[key] + " " + line.strip()).strip()
            continue
        if ":" not in line:
            continue
        key, value = line.split(":", 1)
        key = key.strip()
        value = value.strip()
        if len(value) >= 2 and value[0] == value[-1] and value[0] in "'\"":
            quote = value[0]
            value = value[1:-1]
            if quote == "'":
                value = value.replace("''", "'")
            else:
                value = value.replace('\\"', '"').replace("\\\\", "\\")
        fields[key] = value
    body = "\n".join(lines[end + 1:]).lstrip("\n")
    return fields, body


def yaml_quote(value):
    return "'" + value.replace("'", "''") + "'"


def source_commit(source):
    try:
        return subprocess.check_output(
            ["git", "-C", str(source), "rev-parse", "HEAD"],
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
    except (OSError, subprocess.CalledProcessError):
        return "unknown"


def load_agents(source):
    try:
        data = json.loads((source / "divisions.json").read_text(encoding="utf-8"))
        divisions = list(data["divisions"])
    except (OSError, ValueError, KeyError) as error:
        raise SystemExit(f"Not an agency-agents checkout: {source} ({error})")
    agents = []
    by_slug = {}
    for division in divisions:
        directory = source / division
        if not directory.is_dir():
            continue
        for path in sorted(directory.rglob("*.md")):
            fields, body = split_frontmatter(path.read_text(encoding="utf-8"))
            if not fields:
                continue
            name = fields.get("name", "").strip()
            description = fields.get("description", "").strip()
            if not name or not description:
                continue
            slug = slugify(name)
            if not slug:
                continue
            if slug in by_slug:
                raise SystemExit(
                    f"Duplicate agency agent slug '{slug}': "
                    f"{by_slug[slug]['path']} and {path}"
                )
            rel = path.relative_to(source).as_posix()
            agent = {
                "name": name,
                "description": description,
                "slug": slug,
                "stem": path.stem,
                "path": rel,
                "body": body,
                "division": division,
            }
            by_slug[slug] = agent
            agents.append(agent)
    return divisions, agents


def resolve(agents, token):
    wanted = slugify(token)
    for agent in agents:
        if wanted in (agent["slug"], slugify(agent["stem"]), slugify(agent["name"])):
            return agent
    raise SystemExit(f"Unknown agency agent: {token}")


def main():
    parser = argparse.ArgumentParser(
        description="Install selected agency-agents as Freebuff project skills."
    )
    parser.add_argument("--source", required=True, help="local agency-agents checkout")
    parser.add_argument("--dest", default=".agents/skills", help="skill directory")
    parser.add_argument("--division", action="append", default=[], help="division, comma-separated")
    parser.add_argument("--agent", action="append", default=[], help="agent, comma-separated")
    parser.add_argument("--agents-file", help="file with one agent per line")
    parser.add_argument("--all", action="store_true", help="install the whole roster")
    parser.add_argument("--yes", "-y", action="store_true", help="confirm the copy")
    parser.add_argument("--dry-run", action="store_true", help="print the plan only")
    parser.add_argument("--force", action="store_true", help="replace an existing skill")
    args = parser.parse_args()

    source = Path(args.source).expanduser().resolve()
    dest = Path(args.dest).expanduser()
    if not dest.is_absolute():
        dest = (ROOT / dest).resolve()
    divisions, agents = load_agents(source)

    selected = []
    wanted_divisions = []
    for value in args.division:
        wanted_divisions.extend(part.strip() for part in value.split(",") if part.strip())
    for division in wanted_divisions:
        if division not in divisions:
            raise SystemExit(f"Unknown division: {division}")
        selected.extend(agent for agent in agents if agent["division"] == division)
    for value in args.agent:
        for token in (part.strip() for part in value.split(",") if part.strip()):
            selected.append(resolve(agents, token))
    if args.agents_file:
        try:
            lines = Path(args.agents_file).read_text(encoding="utf-8").splitlines()
        except OSError as error:
            raise SystemExit(f"Cannot read agents file: {error}")
        for line in lines:
            token = line.split("#", 1)[0].strip()
            if token:
                selected.append(resolve(agents, token))
    if args.all:
        selected = list(agents)
    if not selected:
        raise SystemExit("Select a division or agent, or pass --all.")

    unique = {}
    for agent in selected:
        unique[agent["slug"]] = agent
    selected = [unique[key] for key in sorted(unique)]

    if not args.dry_run and not args.yes:
        print("This copies MIT-licensed agency-agents into the skill directory.")
        print("Run again with --yes, or use --dry-run.")
        return 2

    print(f"source: {source} ({source_commit(source)[:12]})")
    print(f"target: {dest}")
    for agent in selected:
        print(f"  agency-{agent['slug']} <- {agent['path']}")
    if args.dry_run:
        return 0

    for agent in selected:
        target = dest / f"agency-{agent['slug']}"
        if target.exists() and not args.force:
            raise SystemExit(f"Target exists: {target} (use --force to replace it)")
        target.mkdir(parents=True, exist_ok=True)
        text = (
            "---\n"
            f"name: agency-{agent['slug']}\n"
            f"description: {yaml_quote(agent['description'])}\n"
            "---\n\n"
            f"<!-- Source: {SOURCE}/{agent['path']}; commit {source_commit(source)}. -->\n"
            f"{agent['body']}\n"
        )
        (target / "SKILL.md").write_text(text, encoding="utf-8")

    lock = {
        "source": SOURCE_URL,
        "commit": source_commit(source),
        "installed": sorted(
            path.name for path in dest.glob("agency-*") if (path / "SKILL.md").is_file()
        ),
        "updated": date.today().isoformat(),
    }
    (dest / "agency-agents.lock").write_text(
        json.dumps(lock, indent=2) + "\n", encoding="utf-8"
    )
    print(f"Freebuff reads {dest}. Start a new chat if the skill list was already loaded.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
