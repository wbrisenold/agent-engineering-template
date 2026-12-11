# Competitor matrix

As of 2026-12-11. This is a documentary comparison of living docs, not a
hands-on benchmark. Symbols: **Yes**, **Partial**, **No**. No single template
wins on every row.

| Capability | This template | Codex | Claude Code | Copilot | Cursor | Gemini CLI | Aider | Spec Kit | BMAD |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Canonical instructions + adapters | AGENTS.md + 7 pointers | AGENTS.md | CLAUDE.md; AGENTS.md fallback | repo/path instructions; AGENTS | .cursor/rules; AGENTS | GEMINI.md; AGENTS config | CONVENTIONS.md via `--read` | 40+ integrations | installer + skills |
| First good task path | Pilot + init + gate | `/init` | `/init`; imports | drop-in file | drop-in rule | context file | one file + flag | CLI + constitution | npx installer |
| Durable state / resume | checkpoint + Pilot | resume | sessions + compaction | CLI resume | resume + checkpoints | sessions + checkpoints | history restore | specs/plans/tasks | plans/status |
| Roles / isolated review | 9 markdown roles; fallback | subagents | subagents | custom agents | task hooks | subagents | architect/editor | phases | 6 roles |
| Executable gate | blocking gate | best practices + CI | Stop hooks | review/hooks | hooks | hooks | auto test repair | clarify/analyze gates | tests + QA |
| Security boundary | policy + opt-in hook | OS sandbox, approvals | sandbox + permissions | firewall + sandbox | best-effort | policy, off by default | Docker only | no shell sandbox | host permissions |
| Bounded autonomy | Ralph caps + no-op fail | exec + approvals | goals + Stop limit | automations | cloud automations | loop detection | `--yes`, no cap | YAML + human gates | one iteration, blocked |
| Hardened cross-platform CI | 2-OS matrix | official Action | Action/headless | native | cloud | sandbox matrix | no Action | sh/ps/py | no CI |

## What to copy, what to avoid

Copy: one canonical source with generated/guarded adapters; durable artifacts
outside the chat; a real exit-code gate; least privilege and explicit trust;
bounded loops with a `blocked` state; SHA-pinned CI actions.

Avoid: treating instructions as enforcement; duplicating rules across adapters
until they drift; auto-approving MCP or repository hooks; open-ended loops
without a cap; moving action tags without a checksum or lockfile.

## Sources

- AGENTS.md: <https://agents.md/>
- Codex: <https://developers.openai.com/codex/guides/agents-md>, <https://developers.openai.com/codex/agent-approvals-security>
- Claude Code: <https://code.claude.com/docs/en/memory>, <https://code.claude.com/docs/en/security>, <https://code.claude.com/docs/en/best-practices>
- Copilot: <https://docs.github.com/en/copilot/concepts/prompting-and-context/custom-instructions>, <https://docs.github.com/en/copilot/concepts/security-governance-and-network-settings/about-cloud-and-local-sandboxes>
- Cursor: <https://cursor.com/docs/context/rules>, <https://cursor.com/docs/agent/security>
- Gemini CLI: <https://github.com/google-gemini/gemini-cli/blob/main/docs/cli/gemini-md.md>, <https://geminicli.com/docs/cli/sandbox>
- Aider: <https://aider.chat/docs/usage/conventions.html>, <https://aider.chat/docs/usage/lint-test.html>
- Spec Kit: <https://github.github.com/spec-kit/quickstart.html>, <https://github.github.com/spec-kit/workflows/overview.html>
- BMAD: <https://docs.bmad-method.org/reference/build-auto/>, <https://docs.bmad-method.org/reference/testing>
- GitHub Actions security: <https://docs.github.com/en/actions/reference/security/secure-use>
- Evals: <https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents>
