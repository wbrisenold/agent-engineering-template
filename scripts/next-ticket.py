#!/usr/bin/env python3
"""Print the next startable ticket number from `gh issue list` JSON.

A startable ticket is open, labelled ready-for-agent by the caller, has no
open blocker, is not excluded, and is not an umbrella spec titled `Spec:`.
The lowest number wins, so the queue is deterministic.
"""

import json
import sys


def fail(message):
    print(message, file=sys.stderr)
    return 2


def main():
    exclude = set()
    args = sys.argv[1:]
    i = 0
    while i < len(args):
        if args[i] != "--exclude" or i + 1 >= len(args):
            return fail("usage: next-ticket.py [--exclude N[,N]]")
        for part in args[i + 1].split(","):
            if not part:
                continue
            try:
                exclude.add(int(part))
            except ValueError:
                return fail("--exclude takes ticket numbers")
        i += 2

    try:
        issues = json.load(sys.stdin)
    except json.JSONDecodeError:
        return fail("cannot read issue JSON")
    if not isinstance(issues, list):
        return fail("issue JSON must be a list")

    ready = []
    blocked = []
    for issue in issues:
        if not isinstance(issue, dict) or "number" not in issue:
            continue
        if str(issue.get("title", "")).strip().lower().startswith("spec:"):
            print(
                f"skip: #{issue['number']} is a spec, not a ticket",
                file=sys.stderr,
            )
            continue
        if issue["number"] in exclude:
            continue
        if "blockedBy" not in issue:
            return fail(f"issue #{issue['number']} has no blockedBy field")
        blocked_by = issue["blockedBy"]
        if not isinstance(blocked_by, dict) or not isinstance(
            blocked_by.get("nodes"), list
        ):
            return fail(f"issue #{issue['number']} has an invalid blockedBy field")
        open_blockers = [
            node for node in blocked_by["nodes"]
            if isinstance(node, dict) and node.get("state") == "OPEN"
        ]
        if open_blockers:
            blocked.append((issue, open_blockers))
            continue
        ready.append(issue["number"])

    if ready:
        print(min(ready))
        return 0
    if not blocked:
        return 0
    for issue, blockers in sorted(blocked, key=lambda pair: pair[0]["number"]):
        human = any(
            str(blocker.get("title", "")).strip().lower().startswith("human:")
            for blocker in blockers
        )
        parts = []
        for blocker in blockers:
            number = blocker.get("number")
            title = str(blocker.get("title", "")).strip()
            if number is None:
                parts.append("an unnamed open blocker")
                continue
            suffix = f" {title}" if title else ""
            parts.append(f"#{number}{suffix} (open)")
        label = "needs a human" if human else "blocked"
        print(
            f"blocked: #{issue['number']} {issue.get('title', '')} "
            f"({label} by {', '.join(parts)})",
            file=sys.stderr,
        )
    print("the ready queue is all blocked; no ticket can start", file=sys.stderr)
    return 3


if __name__ == "__main__":
    sys.exit(main())
