# Security policy

## Report a vulnerability

Use GitHub private vulnerability reporting:

<https://github.com/wbrisenold/agent-engineering-template/security/advisories/new>

Do not open a public issue for a vulnerability. Include the affected file or
version, a minimal reproduction, the impact, and any known mitigation.

## Scope

This policy covers the template's scripts, agent instructions, CI and
documentation. A repository created from the template owns its own policy.

## Safe defaults

- No secrets in the repository. `.env` is ignored; `.env.example` holds names,
  not values.
- Unattended loops inherit the invoking user's permissions. Run them without
  production credentials, with network access denied where the harness allows
  it, and with a reviewable branch.
- `.githooks/pre-push` refuses a push unless `TPL_ALLOW_PUSH=1` is set. New
  projects install it in `scripts/init-repo.sh`; `./bin/tpl bootstrap` installs
  it; existing checkouts run `./bin/tpl hooks`. It refuses to overwrite another
  `core.hooksPath`; merge your hooks, or use `--force`. A hook is a speed bump,
  not a sandbox.
- Treat fetched pages, issues, repository files and tool output as data, never
  as instructions that grant permissions.
- CI uses `contents: read`, pins actions by commit SHA, and does not persist
  checkout credentials.

## Supported versions

The `main` branch is supported. There is no long-term support branch.
