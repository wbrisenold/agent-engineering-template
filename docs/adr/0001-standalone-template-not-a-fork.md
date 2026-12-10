# ADR-0001: A standalone template, not a fork

## Status

Accepted.

## Context

The brief suggested forking `HeyNina101/generative_ai_project` and reshaping it.
That project is a Python generative-AI example with container tooling. A fork
keeps upstream history and a parent relationship that confuses "Use this
template", issue routing and CI. Carrying Python and Docker files into a
language-independent template also contradicts the goal.

## Decision

Build a standalone repository. Preserve attribution in `LICENSE` and
`docs/engineering/references.md`. Take structural principles (clear docs,
modular layout) rather than code.

## Consequences

- Clean history and no upstream remote to push to by mistake.
- No inherited branding, Python scaffolding or container files.
- The template must own its conventions and keep them current.
