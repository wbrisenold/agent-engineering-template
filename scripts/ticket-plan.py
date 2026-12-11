#!/usr/bin/env python3
"""Parse, validate and write a Pilot ticket plan.

Input headings look like `## 01 Add the shift view`. Every ticket needs
`### What to build`, `### Acceptance criteria` and `### Blocked by`.
"""

import argparse
import json
import re
import sys
from pathlib import Path


def fail(message):
    print(message, file=sys.stderr)
    return 2


def section(body, name):
    match = re.search(
        rf"(?ms)^###[ \t]+{re.escape(name)}[ \t]*$\n(.*?)(?=^###[ \t]+|\Z)",
        body,
    )
    return match.group(1).strip() if match else ""


def parse(text):
    matches = list(re.finditer(r"(?m)^##[ \t]+(\d{2})[ \t]+(.+?)[ \t]*$", text))
    tickets = []
    for index, match in enumerate(matches):
        ticket_id, title = match.groups()
        end = matches[index + 1].start() if index + 1 < len(matches) else len(text)
        body = text[match.end():end]
        what = section(body, "What to build")
        acceptance = section(body, "Acceptance criteria")
        blocked = section(body, "Blocked by")
        if not what:
            raise ValueError(f"ticket {ticket_id} has no What to build")
        if not acceptance:
            raise ValueError(f"ticket {ticket_id} has no Acceptance criteria")
        if not re.search(r"(?m)^[-*][ \t]+\S", acceptance):
            raise ValueError(f"ticket {ticket_id} has no acceptance bullets")
        blockers = []
        for line in blocked.splitlines():
            value = re.sub(r"^[-*][ \t]*", "", line).strip()
            if not value or value.lower() == "none":
                continue
            for item in re.split(r"[,\s]+", value):
                if item:
                    blockers.append(item.lstrip("#"))
        tickets.append(
            {
                "id": ticket_id,
                "title": title.strip(),
                "what": what,
                "acceptance": acceptance,
                "blocked_by": blockers,
            }
        )
    if not tickets:
        raise ValueError("no tickets found; use headings like ## 01 Title")
    seen = set()
    for ticket in tickets:
        if ticket["id"] in seen:
            raise ValueError(f"duplicate ticket id: {ticket['id']}")
        seen.add(ticket["id"])
    for ticket in tickets:
        for blocker in ticket["blocked_by"]:
            if blocker not in seen:
                raise ValueError(
                    f"ticket {ticket['id']} is blocked by unknown ticket {blocker}"
                )
            if blocker == ticket["id"]:
                raise ValueError(f"ticket {ticket['id']} blocks itself")
    return tickets


def order_tickets(tickets):
    by_id = {ticket["id"]: ticket for ticket in tickets}
    state = {}
    order = []

    def visit(ticket_id):
        if state.get(ticket_id) == 1:
            raise ValueError(f"cycle detected at ticket {ticket_id}")
        if state.get(ticket_id) == 2:
            return
        state[ticket_id] = 1
        for blocker in by_id[ticket_id]["blocked_by"]:
            visit(blocker)
        state[ticket_id] = 2
        order.append(ticket_id)

    for ticket in tickets:
        visit(ticket["id"])
    return order


def slug(title):
    value = re.sub(r"[^a-z0-9]+", "-", title.lower()).strip("-")
    return value or "ticket"


def write_plan(tickets, order, out_dir):
    out_dir.mkdir(parents=True, exist_ok=True)
    by_id = {ticket["id"]: ticket for ticket in tickets}
    written = []
    for ticket_id in order:
        ticket = by_id[ticket_id]
        path = out_dir / f"{ticket_id}-{slug(ticket['title'])}.md"
        blockers = ticket["blocked_by"] or ["none"]
        path.write_text(
            "\n".join(
                [
                    f"# {ticket_id} {ticket['title']}",
                    "",
                    "## What to build",
                    "",
                    ticket["what"],
                    "",
                    "## Acceptance criteria",
                    "",
                    ticket["acceptance"],
                    "",
                    "## Blocked by",
                    "",
                    *[f"- {blocker}" for blocker in blockers],
                    "",
                ]
            ),
            encoding="utf-8",
        )
        ticket["file"] = str(path)
        ticket["issue"] = ""
        written.append(ticket)
    frontier = [
        ticket["id"] for ticket in tickets if not ticket["blocked_by"]
    ]
    plan = {
        "tickets": written,
        "order": order,
        "frontier": frontier,
    }
    (out_dir / "plan.json").write_text(
        json.dumps(plan, indent=2) + "\n", encoding="utf-8"
    )
    return plan


def main():
    parser = argparse.ArgumentParser()
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--text")
    source.add_argument("--file", type=Path)
    parser.add_argument("--out", type=Path, default=Path("docs/automation/tickets"))
    args = parser.parse_args()
    try:
        text = args.text if args.text is not None else args.file.read_text(encoding="utf-8")
        tickets = parse(text)
        order = order_tickets(tickets)
        plan = write_plan(tickets, order, args.out)
    except (OSError, ValueError) as error:
        return fail(str(error))
    print(json.dumps(plan, indent=2))
    return 0


if __name__ == "__main__":
    sys.exit(main())
