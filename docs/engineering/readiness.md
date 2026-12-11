# Readiness

Last audit: 2026-12-11. This page is the honest scoreboard, not a sales page.

## Verdict

The engineering spine has more enforcement than the templates in
[competitors.md](competitors.md): a broad gate that prints its own count,
model-neutral roles, pinned skills, a Pilot with one state record, an
all-ticket Ralph, an isolated eval runner, and a trust boundary for `.agents`.
The public surface is not yet best-in-class. The template is **not ready for a
public 1.0**: G-04 (macOS CI unverified) is the only open P1. G-06 is Done
(small sample): a fresh Freebuff CLI session recorded the model and CLI
version. G-07 is Done (opt-in), not a default hook. It is a strong public beta
template candidate. The README now calls the repository a public template,
not a product, with community support and no response promise. Five Freebuff runs
are recorded, including one fresh CLI session
and two harder Desktop tasks; the sample is still small, not a broad
benchmark.

## Does it deserve to exist?

Yes, but not as a general-purpose product yet.

The job is real: an agent starts every repository from zero, and each
repository drifts. A tested, model-neutral core removes that repeat work. The
demo, the child gate, Linux CI and five recorded eval runs show that the core
works. The comparison in [competitors.md](competitors.md) shows that few
templates combine a real gate, model-neutral roles and a local trial.

What earns its place: the instruction file and its adapters, the command
interface, init and the demo, the issue workflow, the push guard and the eval
runner. What does not: the nine-role layer (no harness loads it
automatically; only a few roles map to a route), the Freebuff inventory and
the SDK note (research, not product), and the context engine (a Freebuff
workaround). They stay in the template because it demonstrates them; a
derived project can remove them with `./bin/tpl core --yes`, and C56 proves
the child still passes.

The cost is also real. The repository has hundreds of files and dozens of
documents, and the gate prints dozens of checks. Many of those checks prove
that the template's own documents and scripts agree. They do not prove that a
user ships software faster. A new project inherits all of it. The eval sample
is five small runs, not a benchmark. There is no release and no outside user
evidence.

So the honest verdict is: keep it as a full scaffold for repeated use by its
author or a small team that wants this exact spine. Do not sell it as a
minimal starter. The core profile now exists: `./bin/tpl core --yes` removes
the extra layers, and C56 proves a derived child still passes. The template
still ships the full scaffold by default; a project chooses the smaller shape.
G-11 is Done.

## Scorecard

| Dimension | Now | Best-in-class | Evidence |
| --- | --- | --- | --- |
| Quality gate and validation culture | Strong | Strong | `scripts/validate.sh` is the source; it prints the count |
| Model-neutral roles and audit | Strong | Strong | `.agents/roles/`, C32/C33, captured Ralph prompt |
| Context, checkpoint and resume | Strong | Strong | `scripts/checkpoint.sh`, Pilot record, C30 |
| Spec, tickets and Pilot | Strong | Unique | Pilot, concern flow, C48 |
| Autonomy and stop conditions | Strong | Strong | Every Ralph run uses a `ralph/*` review branch, C49; cost is harness-owned |
| Harness portability | Good | Strong | AGENTS.md plus seven pointer files, C50 |
| Security enforcement | Good | Strong | `SECURITY.md`, pre-push installed by init/bootstrap, C52; no sandbox |
| Evals | Good | Strong | Five scenarios, including the multi-file `bank-transfer` and the symptom-only `payment-retry`; fresh CLI 0.2.38 3/3, Desktop subagent 1/1 on each; two Desktop smoke runs; deterministic stub in CI |
| Onboarding and public trust | Good | Strong | Docs index, local demo, agent-task form; no published release |

## Competitor evidence

No single template is best on every axis. The strongest patterns are:

- **AGENTS.md** is the closest neutral entry point, but not every harness reads
  it. Claude Code needs `CLAUDE.md`; Copilot surfaces need
  `.github/copilot-instructions.md`; Cursor uses `.cursor/rules`; Gemini uses
  `GEMINI.md`; Aider uses `CONVENTIONS.md` with `--read`. Source:
  <https://agents.md/>, <https://code.claude.com/docs/en/memory>,
  <https://docs.github.com/en/copilot/concepts/prompting-and-context/custom-instructions>,
  <https://cursor.com/docs/context/rules>,
  <https://aider.chat/docs/usage/conventions.html>.
- **Durable state beats chat memory**: specs, plans, tickets and status files
  survive compaction. The Pilot checkpoint is the right shape.
- **Security is not a prompt**: Codex, Claude Code and Copilot use sandboxes,
  approvals, least privilege and MCP allowlists. Text rules are advisory.
  Source: <https://developers.openai.com/codex/agent-approvals-security>,
  <https://code.claude.com/docs/en/security>.
- **Executable gates beat instructions**: Aider repairs lint/test failures;
  Claude Code Stop hooks can block a turn until tests pass. Source:
  <https://aider.chat/docs/usage/lint-test.html>,
  <https://code.claude.com/docs/en/best-practices>.
- **Bounded loops need a `blocked` path** and a cap, not "loop until done".
  BMAD's one-iteration/`blocked` contract is the safest pattern. Source:
  <https://docs.bmad-method.org/reference/build-auto/>.
- **Hardened CI**: least-privilege token, actions pinned by SHA, no persisted
  checkout credentials, and a portable entry point. Source:
  <https://docs.github.com/en/actions/reference/security/secure-use>.
- **Evals need several tasks, stable fixtures and deterministic graders**.
  Source: <https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents>.

## Gaps

| ID | Priority | Gap | Evidence | Status |
| --- | --- | --- | --- | --- |
| G-01 | P0 | Docs claimed stale gate counts | `quality-gates.md`, `validation.md`; C51 now guards the claim | Done |
| G-02 | P0 | Harness entry points incomplete | Copilot, Cursor, Windsurf, Cline and Aider adapters added; C50 guards them | Done |
| G-03 | P0 | No public trust boundary | `SECURITY.md`, `CODEOWNERS`, pre-push installed by init/bootstrap, C52; referral link removed | Done |
| G-04 | P1 | CI was Linux-only and used GNU-only commands | macOS job; portable `realpath` and `sed`; checksummed actionlint | Implemented, CI unverified |
| G-05 | P1 | Ralph can move the current branch and has no cost cap | Every run creates a `ralph/*` review branch; `--branch` overrides; token cost is harness-owned and documented; C49 | Done |
| G-06 | P1 | No real model baseline | See [Real-agent baseline](#real-agent-baseline); fresh CLI 0.2.38 session, model DeepSeek V4.1 Flash Efficient (key `m-61c26317cc`, base `deepseek/deepseek-v4.1-flash`), 3/3; Desktop subagent `bank-transfer` 1/1 and `payment-retry` 1/1; two Desktop smoke runs; C34 stub | Done (small sample) |
| G-07 | P1 | Compaction/resume is manual | `scripts/session-start.sh`; opt-in hook examples in `docs/agents/hooks.md`; C53 | Done (opt-in) |
| G-08 | P1 | No local trial or demo | `scripts/demo.sh` starts a local child, the Pilot and the child gate; template-only checks skip; C54 | Done |
| G-09 | P1 | Manual task issue form is unstructured | `.github/ISSUE_TEMPLATE/agent-task.yml`; linked from the issue tracker; C55 | Done |
| G-10 | P2 | Missing public project files | No `CODE_OF_CONDUCT.md` or `CHANGELOG.md` | Open |
| G-11 | P2 | A derived project cannot remove the template's extra layers | `scripts/core-profile.sh` removes them and their references; the gate skips an absent layer; C56 builds a temp child, runs `./bin/tpl core --yes`, and passes the child gate | Done |

## Real-agent baseline

On 2026-12-11 Freebuff ran the three original scenarios three times, in fresh
Git copies each time. Runs 1-2 used the Freebuff Desktop agent, version 0.0.211,
in this session. Run 3 used a new Freebuff CLI 0.2.38 chat; it selected
"DeepSeek V4.1 Flash Efficient" (model key `m-61c26317cc`; base model
`deepseek/deepseek-v4.1-flash`; low reasoning). The UI showed the display name,
not the slug. Run 3 did not use the installed Desktop app. The Desktop thread
record shows `deepseek/deepseek-v4-flash` at ultra reasoning. A fresh Freebuff
Desktop 0.0.211 subagent then ran the harder `bank-transfer` scenario; it
passed 7/7 tests at run time in 15 s and changed two files. The strengthened
9-test check also accepts the same diff. A second Desktop subagent then ran
`payment-retry`, which gives only the symptom; it passed 4/4 hidden checks in
16 s and changed two files. The exact diffs and check output are in
[`evals/baselines/2026-12-11-freebuff.md`](../../evals/baselines/2026-12-11-freebuff.md):

| Run | Agent | Time | Result |
| --- | --- | --- | --- |
| 1 | Desktop 0.0.211 | 06:09:33–06:09:50Z (17 s) | 3/3 pass |
| 2 | Desktop 0.0.211 | 06:27:06–06:27:19Z (13 s) | 3/3 pass; same one-line diffs |
| 3 | CLI 0.2.38, fresh, DeepSeek V4.1 Flash Efficient | 06:58:25–06:58:44Z (19 s wall; UI 17 s) | 3/3 pass; same diffs |
| 4 | Desktop 0.0.211, fresh subagent | 07:13:59–07:14:14Z (15 s) | `bank-transfer` 1/1; 7/7 at run; recorded diff passes 9/9 |
| 5 | Desktop 0.0.211, fresh subagent | 12:05:22–12:05:38Z (16 s) | `payment-retry` 1/1; 4/4 hidden checks |

The first three runs changed one file and one line per scenario; runs 4 and 5
changed two files. Run 3 also passed 3/3; it sent one prompt for all three
tasks. The times include the agent's tool work and are not a benchmark. The
shell runner still has no built-in model; CI uses the deterministic stub. These
runs are a starting line, not a broad benchmark; run 3 is one fresh model
session on three one-line fixtures, run 4 adds one multi-file task, and run 5
adds one symptom-only task. G-06 is Done (small sample), not a claim that the
template is ready.

## Next pass

1. G-04: run the macOS CI job on GitHub and record the result.
2. G-06 is Done (small sample): repeat the baseline after the next skill,
   model or harness change; add a scenario when a failure would be an incident.

## What is already stronger than most

- The gate covers files, secrets, syntax, skills, licences, roles, evals,
  context, Pilot, Ralph, harness pointers and the trust boundary.
- The Pilot and concern flow make the start resumable and model-neutral.
- `.agents` is Markdown-only and non-executable; vendor skills are pinned.
- Ralph's all-ticket queue honors blockers, skips specs, refuses bad auth and
  malformed JSON, never closes a ticket after a no-op, and runs on a review branch.
- The eval suite has five scenarios, including a multi-file transfer and a
  symptom-only task; one fresh CLI session and two Desktop subagents recorded
  the model; CI still uses a stub.
- The validation page records known limits instead of claiming success.
