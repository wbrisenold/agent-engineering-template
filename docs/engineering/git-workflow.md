# Git and GitHub workflow

## Remote

`origin` is the project repository. Never push to a remote you were not asked
to push to. `upstream`, when present, stays read-only.

## Commits

- Atomic: one intent per commit.
- Message: a short imperative summary, then why. No generated attribution
  unless the project asks for it.
- Never commit secrets, dependency directories, caches or build output.
- Never force-push shared branches.

## Branches and pull requests

- Branch from `main`; keep it short-lived.
- Pull request body: what changed, why, how it was verified, risks, issue link.
- Required checks must pass before merge.
- Review against the ticket and `docs/engineering/coding-standards.md`.

## Before every push

1. `git status` and `git diff` reviewed.
2. `./bin/tpl check` passed.
3. Remote and branch confirmed.
4. Commit message explains the why.

## Issues

GitHub Issues is the tracker. Labels and commands:
`docs/agents/issue-tracker.md` and `docs/agents/triage-labels.md`.
