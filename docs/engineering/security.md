# Security

- No secrets in the repository. `.env` is ignored; `.env.example` documents keys
  without values.
- CI uses least privilege: `contents: read` unless a job needs more.
- Third-party actions are pinned by commit SHA.
- Dependencies are locked and updated through Dependabot, not silently.
- Agent instructions never grant unrestricted filesystem access to unattended
  loops; `scripts/ralph.sh` runs with the invoking user's permissions only.
- Report a vulnerability privately to the maintainer, not in a public issue.
