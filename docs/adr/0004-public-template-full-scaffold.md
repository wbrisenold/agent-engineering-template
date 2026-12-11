# ADR-0004: A public template with a full scaffold

## Status

Accepted. The maintainer answered the Grill questions on 2026-12-11.

## Context

The README calls the repository a public beta of a personal scaffold. The
readiness page says it is not ready for a public 1.0. The maintainer wants a
public template that other people use, with the full scaffold on by default,
one path for beginners and solo developers, and Freebuff, Claude Code and Codex
as the first-class harnesses. The repository must not pretend to be a supported
product.

## Decision

1. This is a public template, not a product. The GitHub template is the
   distribution. There is no release tag and no 1.0 claim. Support is community
   support through GitHub Discussions and Issues, with no response promise.
2. The full scaffold is the default. The core profile remains an explicit trim
   for a derived project. External agency agents stay opt-in.
3. One path serves both the beginner and the solo developer. The path starts
   with the beginner guide. An experienced user may skip the beginner
   explanation, but the same intensive Grill applies. There is no second fast
   route.
4. All seven phases stay: setup, grill, spec, tickets, implement, review and
   retro.
5. Freebuff is the default documentation and demo path. Claude Code and Codex
   are also first-class. The other adapters stay best effort. OpenInterpreter
   is an optional fourth harness, not a hook installer.
6. The first public milestone is a clean project that starts the Pilot and
   Grill. The adoption proof is one checked change in an outside user's
   repository.

## Consequences

- The README status changes from "public beta of a personal scaffold" to
  "public template". The internal readiness scorecard stays.
- The full scaffold keeps its size and cost. The core profile remains the
  documented way to trim it.
- Three harnesses need the first-class test path. OpenInterpreter adds an
  optional compatibility row, not a default dependency.
- Community support creates no response obligation. Security reports still
  follow `SECURITY.md`.
- There is no release version promise. A changelog remains optional.
