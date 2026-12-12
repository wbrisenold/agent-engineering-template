# last30days (pinned fetch)

A pinned runner for [mvanhorn/last30days-skill](https://github.com/mvanhorn/last30days-skill).
The Pilot uses it to answer product and market questions with recent public
posts. Official documentation answers technical facts; this tool answers what
people say about a product, a market or a workflow.

The pin, source and licence are in `PIN` and `LICENSE`. The engine is fetched
at the pinned commit on first run into `tools/last30days/.cache/`, which Git
ignores. This copy is not an agent skill. It is not under `.agents`, no skill
loader reads it, and nothing in this folder installs software.

## Prerequisites

- Python 3.12 or newer. The wrapper checks this before every run.
- `git` and network access on the first run, to fetch the pinned engine.
- Network access for a live research run. Reddit, Hacker News, Polymarket and
  GitHub need no key. X, YouTube and web search need their own optional keys or
  tools; see the upstream `SKILL.md` after a fetch.

## Run

```bash
./tools/last30days/last30days.sh --check
./tools/last30days/last30days.sh --query "what people want in shift scheduling"
```

`--check` prints the pinned version, the Python version and whether the engine
is cached. It makes no network call. A live run fetches the engine if needed,
checks the commit and the MIT licence, then prints Markdown with ranked
evidence and source URLs. `--mock` is the engine's offline self-test.
`--fixture FILE` prints a prepared brief and needs no engine. It is a test
seam and needs `LAST30DAYS_ALLOW_FIXTURE=1`; the tests set it.

The Pilot records the brief, not the raw tool:

```bash
./scripts/pilot.sh research --query "what people want in shift scheduling"
```

## Failure

A missing Python, a failed fetch, a moved commit or a bad licence exits 2 with
a clear message. A moved or unverified fetch leaves no cache. It never skips to
the spec and never guesses.

## Update the pin

Change `PIN` to the new upstream commit and version, and replace `LICENSE` if
the upstream licence changed. Delete the local `.cache/` and run `--check` to
confirm the new pin. Do not run an upstream installer, a plugin marketplace
command or `npx skills add`.
