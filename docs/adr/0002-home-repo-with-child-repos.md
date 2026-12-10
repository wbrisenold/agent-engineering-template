# ADR-0002: Home repo with child repositories

## Status

Accepted.

## Context

Several projects share standards and skills. One monorepo would couple their
builds, histories and issue trackers.

## Decision

This repository can act as a home repo. It records each participating
repository in `docs/engineering/repositories.md` with purpose, remote, canonical
path and entry points. Projects remain independent repositories.

## Consequences

- Shared skills live once, in this repository; projects install their own copy
  with the pinned installer.
- Cross-repository work needs explicit ordering and integration tests.
- The registry must be updated when a project is added or archived.
