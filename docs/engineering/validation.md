# Validation

Status of every template requirement, with the check that proves it. Checks are
numbered in `scripts/validate.sh`; `./bin/tpl check` runs them all. A row is
**Verified** when its check passed on a commit that contains the code it
describes, or when the command in its evidence returns the stated result.

Last local run: 2026-12-11, Linux x86_64: `./bin/tpl check` passed; the script
prints the current count. Linters: `shellcheck` and `actionlint` are not
installed on this verification host. CI runs `shellcheck` and a checksummed
`actionlint` on Linux. The workflow declares a Linux and macOS matrix; the
macOS job has not run yet, so it is not evidence (G-04).

## Requirement status

| Requirement | Status | Evidence |
| --- | --- | --- |
| Canonical checkout, no duplicates | Verified | `docs/engineering/repositories.md`; one directory on disk |
| Canonical `AGENTS.md`, harness pointers | Verified | C02, C14 |
| Repository-specific skill config | Verified | C03 (`docs/agents/`) |
| Installed skills, pinned | Verified | C10; 28 skills: 26 from `mattpocock/skills@de544d8d`, `ponytail` from `DietrichGebert/ponytail@2f9ecb8a`, `caveman` from `JuliusBrussee/caveman@c5fea1e0` |
| Custom skills have the required shape | Verified | C11: each `SKILL.md` has a name, a description and the five required sections |
| GitHub Issues and triage labels | Verified | `scripts/init-repo.sh` ran twice, second run exit 0 and no tree change; labels listed by `gh label list` |
| Workflow documented | Verified | `docs/engineering/workflow.md` |
| Home repo registry | Verified | `docs/engineering/repositories.md`, ADR-0002 |
| Environment audit | Verified | `scripts/doctor.sh`, `docs/engineering/environment-audit.md` |
| Warm build command interface | Verified | C17 (`tests/smoke-build.sh`: build, run, test, clean, release on a real C program) |
| Language tool selection | Verified | `config/project.env.example`, `docs/engineering/build-strategy.md` |
| Ralph loop, no containers | Verified | C16; `--iterations 0` exits 0, `--iterations abc` exits 2, ticket selection uses `gh` |
| Ralph all-ticket queue | Verified | C49: every run uses a `ralph/*` review branch and `--branch` overrides it; `--all` drains two tickets through a stub agent and a fake `gh`; specs are skipped, blockers are honored, excludes and the `--all`/`--ticket` conflict are refused; a no-op agent, an unauthenticated `gh`, malformed JSON and a missing `blockedBy` fail loudly |
| Harness entry points | Verified | C50: `AGENTS.md` plus seven short pointers for Claude, Gemini, Copilot, Cursor, Windsurf, Cline and Aider; each names `AGENTS.md`, adds no rules, and the Cursor/Windsurf frontmatter is checked |
| Doc truth guard | Verified | C51: `scripts/validate.sh` is the source of truth; quality-gates, validation and readiness carry no current-count claim; README, `AGENTS.md` and docs carry no referral or tracking parameter |
| Trust boundary | Verified | C52: `SECURITY.md`, `CODEOWNERS`, an executable pre-push guard that refuses and allows by environment, and an installer that refuses to overwrite a custom hooks path and accepts `--force` |
| Readiness audit | Verified | `docs/engineering/readiness.md`: competitor sources, scorecard and open P1 gaps |
| Session-start recovery | Verified | C53: a Pilot record wins, a normal checkpoint is checked, an empty state says so, and the script writes nothing |
| Local demo | Verified | C54: `scripts/demo.sh` copies the template, starts the Pilot with a placeholder origin and runs the child gate; template-only C46/C47/C48/C54 skip; no GitHub writes, no push |
| Core profile | Verified | C56: a temp child runs init, `./bin/tpl core --yes` and the child gate; the removed layers skip, and the role, eval and context commands refuse |
| Blank profile | Verified | C57: two temp children (init `--blank`, and init then `./bin/tpl blank`); README and docs/README are empty, the template guides and author are gone, LICENSE names the project owner, and the template MIT, Freebuff Apache and skill licence notices remain |
| Agency agents for Freebuff | Verified | C58: a fixture agency checkout proves selection and consent checks, direct conversion to a real `SKILL.md`, a source-commit lock, no source-installer execution, no `.claude/agents` directory, and a read-only Grill finder that ranks matches, filters by division, falls back to starter roles, uses the shared source resolver, refuses empty text, and prints no consent pre-filled |
| Session-start hook | Verified | C60: `tests/session-hook.sh` proves scoped install, foreign-hook preservation, idempotence, exact removal, and a fail-open wrapper for a failing or slow status command |
| Skill activation hooks | Verified | C59: `tests/skill-hooks.sh` proves the four lifecycle hooks merge into Claude, Codex and Freebuff configs, preserve unrelated and Context Mode hooks, are idempotent, remove only their own entries, refuse invalid JSON and fail open without Node. A manual smoke on 2026-12-11 suggested `to-spec` for a spec prompt; guard, tracker and post-tool hooks exited 0. The four active hooks are the intended scope; the showcase Stop hooks are not installed. |
| Agent task form | Verified | C55: `agent-task.yml` carries context, acceptance criteria, blocked-by, likely files and verification |
| Cleanup protects warm caches and secrets | Verified | C18 (`.env` refused, ignored `build/` removed) |
| Launch latest build | Verified | C17: `open` builds then runs the just-built binary |
| Idempotent new-project init | Verified | `scripts/init-repo.sh` ran twice on the live repository, no diff |
| Initialize flow includes the setup skill | Verified | C46: `AGENTS.md`, `README.md`, `docs/getting-started.md` and `docs/beginner-guide.md` name `setup-matt-pocock-skills`; the skill keeps `CLAUDE.md` a pointer of 20 lines or fewer |
| Local-first init without `gh` | Verified | Temp copy with a failing `gh`: `scripts/init-repo.sh` rewrote every identity reference, exited 0 and reported labels pending; the C47 patterns found the old slug before init and none after |
| Template creation steps removed | Verified | Temp copy: after init, `README.md`, `docs/getting-started.md` and `docs/beginner-guide.md` have clone steps, not the template button or `--template` command |
| No template identity in a derived repository | Template checkout only | C47 fails when the old slug, title, bare name, template issue text or a self-template phrase survives. A derived gate skips C47, so the child is not checked; `scripts/init-repo.sh` does the rewrite |
| Pilot start, status and resume | Verified | C48: 26 start phrases accepted, 14 normal requests rejected, a fresh child starts and records phase setup, a second start resumes, a stale file is named, an old checkpoint without the new fields stays valid, the template is refused, a lost record recovers, the grill next action asks what kind of project this is and what the user wants to make, `phase spec` is refused without a finder result, a missing source keeps phase grill, a no-confirm run copies nothing, and `--yes` installs a match and advances |
| Pilot drift gate | Verified | C61: `tests/pilot-drift.sh` passes on a fresh tree with no Pilot record and fails on a missing phase, an extra phase, a missing trigger word, a missing Pilot entry point, a missing start-doc link and a missing manual setup path |
| One seven-phase path | Verified | C65: `tests/path.sh` runs the README command sequence in a child repository from setup through retro; the final phase is `done` |
| Public-template positioning | Verified | C64: static checks prove the README says public template, keeps the full scaffold as the default, names Discussions and Issues with no response promise, lists the seven-phase path with no fast route, and has no 1.0 tag |
| Harness detection | Verified | C63: `tests/harness.sh` proves flag, `AGENT_HARNESS` and marker precedence, an ambiguous directory-only case, a declined install that writes nothing, a consented install that writes the matching hook, and no restart or kill |
| Pinned research tool | Verified | C62: `tests/research.sh` proves the pinned last30days copy, MIT licence, wrapper and prerequisites; a fixture brief passes; a missing engine and a failed run fail visibly; no `.agents` skill or installer is used |
| One concern flow | Verified | C48: `./bin/tpl concern` records the concern, sets the phase, and prints Grill With Docs → To Spec → To Tickets → Implement → Retro in order; a fresh project finishes setup first |
| GitHub Actions valid | Linux verified | C12; run 48708918601 passed on Linux. The two-OS matrix is in the working tree and has not run; macOS is G-04 |
| No container workflow | Verified | C05 |
| No secrets in tree | Verified | C06 |
| Default policy in every session and Ralph run | Verified | C19: policy doc names the three tools, `AGENTS.md` names it, a sandbox run captures the Ralph prompt with all three, both skills installed and pinned |
| Ralph fails loudly | Verified | C21: three failed iterations exit 1 |
| Bootstrap installs RTK | Verified | C24: fake install through `./bin/tpl bootstrap`, retry after the project step, foreign `rtk` left untouched, project failure still exits non-zero |
| RTK hook installed | Verified | C25: named Codex hook, detection from fake `HOME` (Claude and Codex), and bootstrap installing the Gemini hook |
| RTK installed when missing | Verified | C23: fixture install writes a usable `rtk`, warns when its directory is off PATH, refuses a foreign `rtk`, and a missing install exits non-zero; real v1.3.0 install on Linux with checksum verification |
| Third-party licence texts | Verified | C22: `THIRD_PARTY_NOTICES.md` and the Matt Pocock, Ponytail and Caveman licence files present; C29: Freebuff attribution |
| Per-prompt audit | Verified | C26, C27: audit doc and skill exist, `AGENTS.md` names them, captured Ralph prompt loads them |
| Context management and recovery | Verified | C30: `tests/checkpoint.sh` proves write, read, required next action, stale HEAD/file warning and rejected input; Ralph writes it at each iteration boundary |
| Skill routing | Verified | C28: routes cover bug, feature, refactor, build, research, launch, autonomous and review work |
| Capability levels and truthful claims | Verified | C28: Native, Portable and Minimum documented; compatibility forbids claims that did not happen |
| Upstream capability inventory | Verified | C29: Freebuff commit `5a66e51f`, Apache-2.0, 120 files inventoried, adopted/deferred/excluded decisions recorded |
| Discovery and orchestration | Verified | C26; skills define search-first discovery and one-writer orchestration |
| Ralph inherits the upgrade | Verified | C27: captured prompt loads audit, routing, context and discovery; C19 keeps the policy |
| Documentation matches behaviour | Verified | C31: README, validation and quality gates describe the implemented capabilities and checks |
| Model-neutral roles | Verified | C32: nine role prompts have valid frontmatter, no `model:` key and no provider binding; `scripts/agent-role.sh check` passes |
| Capability probe | Verified | C33: JSON is valid, `AGENT_CAPABILITY_LEVEL=minimum` is honoured, an invalid level exits non-zero |
| Portable agent evaluation | Verified | C34: five scenarios (`bug-fix`, `feature-slice`, `build-failure`, `bank-transfer`, `payment-retry`); a stub agent runs in an isolated fixture, writes a result and fails a failing agent |
| Real-agent eval baseline | Verified (small sample) | Freebuff, five runs on 2026-12-11; run 3 was a fresh CLI 0.2.38 chat with model DeepSeek V4.1 Flash Efficient (key `m-61c26317cc`, base `deepseek/deepseek-v4.1-flash`); run 4 was a fresh Desktop 0.0.211 subagent on the multi-file `bank-transfer` (7/7 at run, 15 s; the recorded diff passes 9/9 current tests); run 5 was a fresh Desktop 0.0.211 subagent on the symptom-only `payment-retry` (4/4 hidden checks, 16 s); installed Desktop 0.0.211 was not used by run 3; exact diffs and checks in `evals/baselines/2026-12-11-freebuff.md`; shell runner has no built-in model |
| Agent security boundary | Verified | C35: no executable files or MCP config under `.agents/`; security doc covers trust, MCP, secrets and eval isolation |
| Whole upstream tree reviewed | Verified | C36: inventory covers `agents/` 120, `docs/` 2, `evals/` 50, `packages/` 276 and `scripts/` 19 (7 helpers + 12-file viewer) |
| Role contract enforcement | Verified | C32 `tests/agent-role.sh`: missing section, indented provider binding and missing field all fail |
| Optional TUI sessions | Verified | C37: `tests/tmux-agent.sh` proves namespacing, bracketed paste, capture and list against a fake tmux |
| Codebuff SDK adapter | Verified | C38 `scripts/check-sdk-contract.py`: 9 role rows match the role pack, read-only roles have no write tools, SDK pinned 0.10.7 |
| Upstream credits and support | Verified | C38: `THIRD_PARTY_NOTICES.md` and README name the Apache-2.0 credit, paid plans, advertisers and Discord; no unofficial donation link |
| No actionable lint findings | Verified in CI | CI runs `shellcheck -S style -x bin/tpl scripts/*.sh` and `actionlint` on Linux; neither is installed on the verification host. The checksummed actionlint step has not run yet |
| Context Mode entry point | Verified | C39: `./bin/tpl context` help and status JSON are valid; `tests/context-mode.sh` passes 18 fixtures |
| RTK and Context Mode do not double-filter | Verified | C40: with Context Mode hooks `configured`, `scripts/rtk.sh hook` makes no `rtk init` call and prints the reason |
| Context Mode licence and provenance | Verified | C41: Elastic-2.0 text in `licenses/`, notices name version 2.2.12 and its licence, no upstream bundle in the tree |
| Context Mode in instructions and policy | Verified | C42: `AGENTS.md`, README, agent policy, context skill, context doc and context-manager role name the tools |
| No machine-specific paths | Verified | C43: no `/home/ken`, `/opt/Freebuff` or `gnome-libsecret` anywhere in the tree |
| Capability probe reports Context Mode | Verified | C44: `agent-capabilities.sh --json` carries `context_mode` with a readiness value |
| Template flag enabled | Verified | `gh repo view --json isTemplate` returns true |
| Public repository | Verified | `gh repo view --json visibility` returns PUBLIC |

## Scenario coverage

The upgrade's ten required scenarios are covered at the level the template can
prove offline. "Contract" means the gate checks the docs and prompts that
route the scenario; it does not prove a model followed them.

| # | Scenario | Evidence | Type |
| --- | --- | --- | --- |
| 1 | Simple request | C28 routing table starts with a light audit; no expensive route | Contract |
| 2 | Complex multi-file feature | C28 routes feature work through spec, tickets, implement and review | Contract |
| 3 | Failed build | C21 proves Ralph fails loudly; routing doc names the build-failure route | Partial |
| 4 | Bug investigation | C26 discovery skill; C28 bug route names diagnosis and regression tests | Contract |
| 5 | Compaction or handoff | C30 `tests/checkpoint.sh`: write, read, stale warning, rejected input | Real script |
| 6 | Ralph iteration | C27 captures a real Ralph prompt with audit and context instructions | Simulated agent, real script |
| 7 | Harness without subagents | C28 compatibility names Portable and Minimum; orchestration skill defines both | Contract |
| 8 | Review finds a missing requirement | Audit post-execution checklist and `code-review` route | Contract |
| 9 | Open the latest build | C17 smoke test drives `build` and `open` on a real C program | Real build |
| 10 | Cross-repository research | Routing and upstream docs require remote-first, cited, read-only research | Not exercised offline |
| 11 | Model-neutral role use | C32 validates the role contract; `./bin/tpl role show reviewer` prints one | Contract |
| 12 | Harness eval | C34 runs the real runner and a stub agent through a fixture and check | Real script, stub agent |
| 13 | TUI harness | C37 runs the optional tmux helper against a fake tmux; the real tmux binary is not needed | Real script, fake tmux |
| 14 | SDK harness adapter | C38 checks the documented mapping; no SDK run is claimed | Documentation contract |

CI runs no model. The model runs are manual and recorded in the baseline. The
deterministic tests here are the checkpoint script, the captured Ralph prompt,
the smoke build and the gate.

## Known limitations

- Skills are installed with the official installer through `bun x` because
  this machine has no `npm`/`npx`. The command is recorded in
  `scripts/skills.sh`; on machines with `npx` the same package runs unchanged.
- Fourteen upstream skills unrelated to software engineering (course authoring,
  TypeScript-specific setup, writing drafts, misc) were not installed. The lock
  records exactly what is installed; `scripts/skills.sh install` restores it.
- Skills live once, in `.agents/skills/`. No harness-native skill directory is
  created, so no `/skill` commands exist out of the box; a harness reads
  `SKILL.md`. `docs/automation/agent-compatibility.md` says how to symlink it.
- The template has no language toolchain of its own. `build`, `test`, `lint`,
  `format` and `typecheck` delegate to `config/project.env`; until a project
  fills it they report "not configured" and the gate still passes. C17 proves
  the interface with a C program, not with every language.
- C17 needs a C compiler; without one it prints `skip` and passes, so a machine
  with no compiler is not evidence of a build.
- CI proves the template's own checks on Linux. It does not prove a future
  project's application builds.
- RTK auto-install is proven with a fixture installer (C23) and was exercised
  for real on the verification host: v1.3.0, checksum verified, `rtk gain` and
  `rtk git status` ran. CI never downloads RTK; the gate stays offline. A
  failed install falls back to raw output, so the policy never blocks work.
- RepoClean reports every file as untracked when a checkout sets
  `extensions.worktreeConfig`; this repository does not.
- Audit and context are instructions with contract tests, not a runtime. The
  checks prove the files are wired and the checkpoint behaves; they do not
  measure whether a model follows every checklist item.
- The context budget is a conservative planning number. No token counter or
  context-window API is used, and the template never claims to change a
  model's window.
- The orchestration test did not run a native subagent; it is a doc-contract
  test. Real work must label a sequential review `self-review`.
- The Freebuff inventory lists all 120 agent files at the pinned commit, plus
  the 2 docs, 50 eval files, 276 package files and 19 script files inspected.
  Model-specific variants were grouped by capability. No upstream code was
  copied or executed. Browser automation, the librarian clone flow and the
  tmux runner are deferred and optional.
- Evals prove the runner and five real fixtures with a stub agent. The
  Freebuff baseline has five runs, including one fresh CLI session and two
  harder Desktop tasks; CI does not run a model, and five runs on small
  fixtures do not measure a model's general quality.
- Eval isolation is a temporary checkout, not an OS sandbox. The runner
  redacts common secret patterns but cannot stop an agent from reading absolute
  paths or the environment. Do not run untrusted agents.
- The capability probe reports declared tools, not detected subagents. A
  harness must set `AGENT_SUBAGENTS=1` truthfully; the gate cannot verify it.
- C27 and C30 are simulated agent-contract tests: they run real scripts with a
  captured prompt, not a model. They prove wiring, not judgement.
- The SDK adapter is documentation, not an installed or executed dependency.
  C38 proves the mapping and credit text, not an SDK run. Install the SDK and
  run a model to verify behaviour.
- Freebuff has no official donation page as of 2026-12-10. The template links
  its official paid plans, advertisers and community instead of inventing a
  donation URL.
- The Freebuff Context Mode route ran on 2026-12-11. A Freebuff Desktop
  session loaded the `context-mode` server, `ctx_execute` returned `ok`, all
  twelve `ctx_doctor` checks passed (including the hook round trip and
  double-fire), and a `Read` of a 21,843-byte file was stopped with the exact
  `ctx_execute` call. The shape that ran is the shape `setup --harness freebuff`
  now writes: a `sh -c` wrapper that `cd`s to the project for the server, and
  `hook --agent claude-code` for the hooks. Hook approval survival after a
  restart and the credential store are still `not-tested`.
- The Freebuff hook matcher is the owner-reported set
  (`Bash|Read|Grep|Edit|Write`). Upstream 2.2.12 ships a Codex matcher of
  `Bash|apply_patch|mcp__context_mode__ctx_.*`. The difference is documented, not
  hidden.
- Context Mode is Elastic-2.0 and is never vendored. Installation is opt-in,
  needs Node 24.15 with `node:sqlite`, and a failed install leaves the fallback
  intact.
- No launcher rewrite and no keyring repair are automated. A credential-store
  fault is reported, never bypassed.

## Run log

| Date | Where | Result |
| --- | --- | --- |
| 2026-12-10 | local, Linux x86_64 | 25 passed, 0 failed; shellcheck and actionlint clean |
| 2026-12-10 | GitHub Actions 48625524777 | success, with shellcheck and actionlint |
| 2026-12-10 | local, Linux x86_64 | 31 passed, 0 failed; audit/context upgrade |
| 2026-12-10 | GitHub Actions 48630255869 | success at `4b3656b3`, with shellcheck and actionlint |
| 2026-12-10 | GitHub Actions 48631560306 | success at `4c11a9d4`, checkpoint hardening |
| 2026-12-10 | local, Linux x86_64 | 37 passed, 0 failed; role contract, secrets scan, eval redaction and optional tmux |
| 2026-12-10 | local, Linux x86_64 | 38 passed, 0 failed; SDK adapter, credits and support |
| 2026-12-10 | GitHub Actions 48633722462 | success at `de45871`, with shellcheck and actionlint |
| 2026-12-10 | GitHub Actions 48635360275 | success at `9e6cd7b`, 37 checks plus both linters |
| 2026-12-10 | GitHub Actions 48636923508 | success at `1449287`, 38 checks plus both linters |
| 2026-12-10 | GitHub Actions 48638203229 | success at `c8cf262`, SDK contract and credit gate |
| 2026-12-10 | local, Linux x86_64 | 44 passed, 0 failed; Context Mode entry point, merge, RTK ownership, licence and docs |
| 2026-12-11 | Freebuff Desktop, Linux x86_64 | Context Mode route ran: nine `ctx_*` tools, `ctx_execute` returned `ok`, twelve `ctx_doctor` checks passed, one read hook fired |
| 2026-12-11 | Freebuff Desktop 0.0.211, Linux x86_64 | Eval baseline recorded; see `evals/baselines/2026-12-11-freebuff.md` |
| 2026-12-11 | Freebuff Desktop 0.0.211, Linux x86_64 | Second eval baseline recorded; see `evals/baselines/2026-12-11-freebuff.md` |
| 2026-12-11 | Freebuff CLI 0.2.38, Linux x86_64 | Fresh-session eval baseline; model DeepSeek V4.1 Flash Efficient (key `m-61c26317cc`), low reasoning; 3/3; see `evals/baselines/2026-12-11-freebuff.md` |
| 2026-12-11 | Freebuff Desktop 0.0.211 subagent, Linux x86_64 | Harder `bank-transfer` baseline; 7/7 at run, 9/9 current check, two files changed, 15 s; see `evals/baselines/2026-12-11-freebuff.md` |
| 2026-12-11 | Freebuff Desktop 0.0.211 subagent, Linux x86_64 | Symptom-only `payment-retry` baseline; 4/4 hidden checks, two files changed, 16 s; see `evals/baselines/2026-12-11-freebuff.md` |
| 2026-12-11 | local, Linux x86_64 | 45 passed, 0 failed; Context Mode `setup` now writes the verified wrapper and `claude-code` hooks |
| 2026-12-11 | GitHub Actions 48708484242 | success at `57fa8aa`, Context Mode route and docs |
| 2026-12-11 | local, Linux x86_64 | readiness pass: truth, harness and trust; the count is printed by the script |

`./bin/tpl check` prints `N checks passed, 0 failed` and exits non-zero on any
failure. The GitHub workflow runs the same script on every push and pull
request, then `shellcheck` and `actionlint`.
