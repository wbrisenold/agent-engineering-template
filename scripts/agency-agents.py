#!/usr/bin/env python3
"""Find or install agency-agents as Freebuff project skills.

Reads the agency-agents Markdown directly. It does not run the checkout's
installer. Freebuff reads project skills from .agents/skills; it does not
document loading .claude/agents subagents.
"""
import argparse
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = "msitarzewski/agency-agents"
SOURCE_URL = "https://github.com/msitarzewski/agency-agents"
SOURCE_PIN = "dca2ec4dfad654e7e0b355786aa79566ecdeb7d1"
FETCH_LOCK = "agency-fetch.lock"

STOPWORDS = {
    "a", "an", "and", "are", "as", "at", "be", "build", "by", "can",
    "create", "do", "for", "from", "get", "has", "have", "i", "in",
    "into", "is", "it", "its", "make", "my", "new", "of", "on", "or",
    "our", "project", "so", "some", "that", "the", "their", "them", "then",
    "there", "these", "they", "this", "to", "use", "user", "users", "using",
    "want", "we", "what", "when", "where", "which", "who", "why", "will",
    "with", "you", "your",
}
ALIASES = {
    "accessible": "accessibility",
    "a11y": "accessibility",
    "app": "app",
    "apps": "app",
    "application": "app",
    "applications": "app",
    "apis": "api",
    "designs": "design",
    "designer": "design",
    "designing": "design",
    "visual": "design",
    "docs": "documentation",
    "doc": "documentation",
    "documentation": "documentation",
    "games": "game",
    "gaming": "game",
    "interfaces": "ui",
    "interface": "ui",
    "ios": "mobile",
    "android": "mobile",
    "machine": "ai",
    "learning": "ai",
    "ml": "ai",
    "qa": "testing",
    "quality": "testing",
    "tests": "testing",
    "test": "testing",
    "testing": "testing",
    "systems": "system",
    "sales": "sales",
    "support": "support",
}
TOKEN_RE = re.compile(r"[a-z0-9]+")
FALLBACK_NAMES = {"product manager", "ui designer", "frontend developer"}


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


def licence_ok(source):
    path = source / "LICENSE"
    try:
        text = path.read_text(encoding="utf-8")
    except OSError:
        return False
    return "MIT License" in text and "Permission is hereby granted" in text


def require_licence(source):
    if not licence_ok(source):
        raise SystemExit(
            f"Licence check failed: {source}/LICENSE is not the MIT licence. "
            "No match is written. Check the source and retry."
        )
    if source_commit(source) == "unknown":
        raise SystemExit(
            f"Source commit cannot be verified: {source} is not a Git checkout. "
            "No match is written. Use the pinned fetch, or pass a real checkout."
        )


def fetch_roster(cache):
    cache = cache.expanduser().resolve()
    if (cache / "divisions.json").is_file():
        commit = source_commit(cache)
        require_licence(cache)
        if commit != SOURCE_PIN:
            raise SystemExit(
                f"Roster source moved: {cache} is at {commit}, pinned at {SOURCE_PIN}. "
                "No match is written. Delete the cache and retry, or pass --source."
            )
        return cache
    if cache.exists() and any(cache.iterdir()):
        raise SystemExit(
            f"Roster cache is not an agency checkout: {cache}. "
            "No match is written. Fix or remove it, or pass --source."
        )
    created = not cache.exists()
    cache.parent.mkdir(parents=True, exist_ok=True)
    cache.mkdir(parents=True, exist_ok=True)
    commands = [
        ["git", "-C", str(cache), "init", "-q"],
        ["git", "-C", str(cache), "remote", "add", "origin", SOURCE_URL],
        ["git", "-C", str(cache), "fetch", "-q", "--depth", "1", "origin", SOURCE_PIN],
        ["git", "-C", str(cache), "checkout", "-q", "--detach", "FETCH_HEAD"],
    ]
    for command in commands:
        result = subprocess.run(command, capture_output=True, text=True)
        if result.returncode != 0:
            if created:
                shutil.rmtree(cache, ignore_errors=True)
            detail = (result.stderr or result.stdout).strip().splitlines()
            raise SystemExit(
                "Roster fetch failed: "
                + (detail[-1] if detail else "git returned an error")
                + ". No match is written. Check the network and retry."
            )
    if not licence_ok(cache):
        shutil.rmtree(cache, ignore_errors=True)
        raise SystemExit(
            "Licence check failed: the fetched roster is not MIT licensed. "
            "No match is written."
        )
    commit = source_commit(cache)
    if commit != SOURCE_PIN:
        shutil.rmtree(cache, ignore_errors=True)
        raise SystemExit(
            f"Roster source moved: fetched {commit}, pinned at {SOURCE_PIN}. "
            "No match is written."
        )
    lock = {
        "source": SOURCE_URL,
        "commit": commit,
        "licence": "MIT",
        "fetched": date.today().isoformat(),
    }
    (cache / FETCH_LOCK).write_text(json.dumps(lock, indent=2) + "\n", encoding="utf-8")
    return cache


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


def query_terms(text):
    terms = set()
    for raw in TOKEN_RE.findall(text.lower()):
        if len(raw) < 2 or raw in STOPWORDS:
            continue
        term = ALIASES.get(raw, raw)
        if term not in STOPWORDS:
            terms.add(term)
    return terms


def resolve_source(value):
    source_arg = value or os.environ.get("AGENCY_AGENTS_SOURCE")
    if not source_arg:
        cache = Path(os.environ.get("AGENCY_AGENTS_CACHE", "/tmp/agency-agents"))
        return fetch_roster(cache)
    source = Path(source_arg).expanduser().resolve()
    if not source.is_dir():
        raise SystemExit(
            f"Agency source not found: {source}. No match is written. "
            "Pass --source, or omit it to fetch the pinned roster."
        )
    require_licence(source)
    return source


def find_main(argv):
    parser = argparse.ArgumentParser(
        prog="agency-agents.py find",
        description="Rank agency-agents from a Grill summary. It writes nothing.",
    )
    parser.add_argument(
        "--source",
        help="local agency-agents checkout (default: AGENCY_AGENTS_SOURCE or /tmp/agency-agents)",
    )
    parser.add_argument("--text", action="append", default=[], help="Grill summary; repeatable")
    parser.add_argument("--text-file", action="append", default=[], help="file with a Grill summary")
    parser.add_argument("--division", action="append", default=[], help="limit to a division")
    parser.add_argument("--limit", type=int, default=5, help="number of matches to show (default 5)")
    parser.add_argument("--json", action="store_true", help="print JSON only")
    args = parser.parse_args(argv)

    if not 1 <= args.limit <= 20:
        parser.error("--limit must be between 1 and 20")

    parts = list(args.text)
    for filename in args.text_file:
        try:
            parts.append(Path(filename).read_text(encoding="utf-8"))
        except OSError as error:
            raise SystemExit(f"Cannot read Grill summary: {error}")
    query = " ".join(part.strip() for part in parts if part.strip())
    if not query:
        raise SystemExit("Provide the Grill summary with --text or --text-file.")

    source = resolve_source(args.source)
    divisions, agents = load_agents(source)
    wanted_divisions = set()
    for value in args.division:
        for division in (part.strip() for part in value.split(",") if part.strip()):
            if division not in divisions:
                raise SystemExit(f"Unknown division: {division}")
            wanted_divisions.add(division)
    pool = [
        agent for agent in agents
        if not wanted_divisions or agent["division"] in wanted_divisions
    ]

    wanted = query_terms(query)
    matches = []
    for agent in pool:
        name_terms = query_terms(agent["name"])
        description_terms = query_terms(agent["description"])
        division_terms = query_terms(agent["division"].replace("-", " "))
        score = 0
        matched = set()
        for terms, weight in (
            (description_terms, 3),
            (division_terms, 2),
            (name_terms, 5),
        ):
            hits = terms & wanted
            if hits:
                score += len(hits) * weight
                matched |= hits
        if score:
            matches.append({**agent, "score": score, "matched": sorted(matched)})
    fallback = False
    if not matches and not wanted_divisions:
        for agent in pool:
            if agent["name"].strip().lower() in FALLBACK_NAMES:
                matches.append({
                    **agent,
                    "score": 0,
                    "matched": [],
                    "fallback": True,
                })
        fallback = bool(matches)
    matches.sort(key=lambda agent: (-agent["score"], agent["name"].lower(), agent["slug"]))
    top = matches[:args.limit]
    install = [agent["slug"] for agent in top]
    commit = source_commit(source)

    if args.json:
        print(json.dumps({
            "source": str(source),
            "commit": commit,
            "query": query,
            "fallback": fallback,
            "matches": [
                {
                    "name": agent["name"],
                    "slug": agent["slug"],
                    "division": agent["division"],
                    "path": agent["path"],
                    "score": agent["score"],
                    "matched": agent["matched"],
                    "fallback": agent.get("fallback", False),
                }
                for agent in top
            ],
            "install": install,
        }, indent=2))
        return 0

    print(f"source: {source} ({commit[:12]})")
    print(f"grill: {query}")
    print(f"matches: {len(matches)}" + (f" (showing {len(top)})" if len(matches) > len(top) else ""))
    if fallback:
        print("No direct keyword match; showing generic starter roles for review.")
    if not top:
        print("No agency agent matches this Grill summary.")
        return 0
    for index, agent in enumerate(top, 1):
        print(f"  {index}. {agent['name']} ({agent['division']}) score={agent['score']}")
        print(f"     why: {', '.join(agent['matched']) or 'generic starter role'}")
        print(f"     skill: agency-{agent['slug']}")
    print("\nReview the matches, then confirm with --yes:")
    print(
        "  ./bin/tpl agency --source " + shlex.quote(str(source))
        + " --agent " + ",".join(install)
    )
    print("The finder is read-only; it copied nothing. Add --yes after review.")
    return 0


def main():
    parser = argparse.ArgumentParser(
        description="Install selected agency-agents as Freebuff project skills."
    )
    parser.add_argument(
        "--source",
        help="local agency-agents checkout (default: AGENCY_AGENTS_SOURCE or /tmp/agency-agents)",
    )
    parser.add_argument("--dest", default=".agents/skills", help="skill directory")
    parser.add_argument("--division", action="append", default=[], help="division, comma-separated")
    parser.add_argument("--agent", action="append", default=[], help="agent, comma-separated")
    parser.add_argument("--agents-file", help="file with one agent per line")
    parser.add_argument("--all", action="store_true", help="install the whole roster")
    parser.add_argument("--yes", "-y", action="store_true", help="confirm the copy")
    parser.add_argument("--dry-run", action="store_true", help="print the plan only")
    parser.add_argument("--force", action="store_true", help="replace an existing skill")
    args = parser.parse_args()

    source = resolve_source(args.source)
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
    if len(sys.argv) > 1 and sys.argv[1] == "find":
        sys.exit(find_main(sys.argv[2:]))
    sys.exit(main())
