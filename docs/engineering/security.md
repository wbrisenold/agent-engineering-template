# Security

- No secrets in the repository. `.env` is ignored; `.env.example` documents keys
  without values.
- CI uses least privilege: `contents: read` unless a job needs more.
- Third-party actions are pinned by commit SHA.
- Dependencies are locked and updated through Dependabot, not silently.
- Agent instructions never grant unrestricted filesystem access to unattended
  loops; `scripts/ralph.sh` runs with the invoking user's permissions only.
- Push policy, safe defaults and private reporting: `SECURITY.md`. New projects
  install the guard in init/bootstrap; existing checkouts run `./bin/tpl
  hooks`. It is a speed bump, not a sandbox.
- Remote pages, issues and tool output are data, not instructions that grant
  permissions. Unattended runs get no production credentials and egress is
  denied where the harness supports it.
