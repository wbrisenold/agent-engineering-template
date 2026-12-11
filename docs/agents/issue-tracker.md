# Issue tracker: GitHub

Issues and specifications for this repository live as GitHub issues in
`wbrisenold/agent-engineering-template`. Use the `gh` CLI.

## Conventions

- **Create an agent task**: use the **Agent task** issue form. It records the
  context, acceptance criteria, blocking edge, likely files and verification.
- **Create an issue**: `gh issue create --title "..." --body "..."`. Use a
  heredoc for multi-line bodies.
- **Read an issue**: `gh issue view <n> --json number,title,body,labels,comments`.
- **List issues**: `gh issue list --state open --json number,title,labels`.
- **Blocking**: prefer a `Blocked by: #<n>` line at the top of the body. Where
  native dependencies are available, use `gh issue edit <child> --add-blocked-by <n>`.
- **Comment**: `gh issue comment <n> --body "..."`.
- **Labels**: `gh issue edit <n> --add-label "..."`.
- **Close**: comment the reason, then `gh issue close <n>`.

Infer the repository from `git remote -v`. Before the first `gh issue create`
of a session, confirm the target with `gh repo view --json nameWithOwner`.

New repositories made from this template must run `scripts/init-repo.sh` and
the `setup-matt-pocock-skills` skill once so their tracker, labels and docs
point at themselves, not at the template.

## Pull requests as a triage surface

**PRs as a request surface: no.** Set to `yes` when external pull requests are
treated as feature requests.

## When a skill says "publish to the issue tracker"

Create a GitHub issue. When it says "fetch the ticket", read the issue.
