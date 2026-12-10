# Architecture

The template is a set of documents, scripts and skills, not an application.
It has four layers.

1. **Instructions** — `AGENTS.md` (canonical), `CLAUDE.md`, `GEMINI.md`
   (pointers), `docs/agents/` (tracker, labels, domain docs), `GLOSSARY.md`.
2. **Knowledge** — `docs/engineering/` (how we build), `docs/automation/` (how
   agents run unattended), `docs/adr/` (why decisions were made).
3. **Automation** — `bin/tpl` (one command interface), `scripts/` (audit,
   validate, init, skills, cleanup, ralph, launch), `config/project.env`
   (per-project toolchain).
4. **Verification** — `scripts/validate.sh` locally and
   `.github/workflows/validate.yml` remotely; both run identical checks.

## Principles

- **Deep modules.** Each script has one small interface and hides its detail;
  `bin/tpl` dispatches, it does not reimplement.
- **Single source.** Every fact lives once. Other documents link to it.
- **Language independence.** The core names capabilities; the project maps them
  to real commands in `config/project.env`.
- **Reversibility.** Nothing deletes dependencies or user files automatically.
- **Evidence over claims.** Status is a check ID that ran, not prose.

## Boundaries

- Projects created from the template own their code, deps, tests and history.
- This repository owns standards and automation. It never imports project code.
- Reference repositories are read-only unless explicitly authorized.
