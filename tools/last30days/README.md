# last30days (pinned copy)

A small copy of [mvanhorn/last30days-skill](https://github.com/mvanhorn/last30days-skill),
pinned at commit `3c8e96b510eff2d42de2b87468ea3210670a10b9` (v4.10.0) under
`upstream/`. The Pilot uses it to answer product and market questions with
recent public posts. Official documentation answers technical facts; this tool
answers what people say about a product, a market or a workflow.

The pin, source and licence are in `PIN` and `LICENSE`. This copy is not an
agent skill. It is not under `.agents`, no skill loader reads it, and nothing in
this folder installs software.

## Prerequisites

- Python 3.12 or newer. The wrapper checks this before every run.
- Network access for a live run. Reddit, Hacker News, Polymarket and GitHub need
  no key. X, YouTube and web search need their own optional keys or tools; see
  `upstream/SKILL.md`.
- No installation step. The engine uses the Python standard library and the
  vendored files in this folder.

## Run

```bash
./tools/last30days/last30days.sh --check
./tools/last30days/last30days.sh --query "what people want in shift scheduling"
```

`--check` prints the pinned version and the Python version. A live run prints
Markdown with ranked evidence and source URLs. `--mock` is the offline
self-test. `--fixture FILE` prints a prepared brief and still checks the pin and
the prerequisites; the tests use it.

The Pilot records the brief, not the raw tool:

```bash
./scripts/pilot.sh research --query "what people want in shift scheduling"
```

## Failure

A missing Python, a missing engine or a failed run exits 2 with a clear
message. It prints the fix and the ticket command. It never skips to the spec
and never guesses.

## Update the pin

Copy the new `SKILL.md`, `scripts/last30days.py`, `scripts/lib/` and
`references/` from the upstream `skills/last30days/` folder at the chosen
commit. Update `PIN` and `LICENSE`. Do not run an upstream installer, a plugin
marketplace command or `npx skills add`.
