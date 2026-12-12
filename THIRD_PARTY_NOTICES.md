# Third-party notices

This template vendors upstream skills under `.agents/skills/`. Their pins and
licences are recorded below; full licence texts are in `licenses/`.

## Ponytail

- Source: <https://github.com/DietrichGebert/ponytail>
- Installed: `.agents/skills/ponytail/SKILL.md`, commit `2f9ecb8af28c4a9382bf2004710a1b1078dc1ffb`
- Licence: MIT, Copyright (c) 2026 DietrichGebert
- Text: `licenses/ponytail-MIT.txt`

## Caveman

- Source: <https://github.com/JuliusBrussee/caveman>
- Installed: `.agents/skills/caveman/`, commit `c5fea1e0b4f1a619f1c92f0ca5faa78d746bff97`
- Licence: Apache-2.0, Copyright Julius Brussee
- Text: `licenses/caveman-Apache-2.0.txt`

## Matt Pocock skills

- Source: <https://github.com/mattpocock/skills>
- Installed: 26 skills under `.agents/skills/`, pinned in `skills-lock.json`
  at commit `de544d8daf3a6da0c6e55fee8b0c136bef0b1b8e`
- Licence: MIT, Copyright (c) 2026 Matt Pocock
- Text: `licenses/mattpocock-MIT.txt`
- Use: the engineering, productivity and review skills copied by
  `scripts/skills.sh`; the template does not modify their `SKILL.md` files.

## Agency Agents (optional)

- Source: <https://github.com/msitarzewski/agency-agents>
- Licence: MIT, Copyright (c) 2025 AgentLand Contributors
- Text: `licenses/agency-agents-MIT.txt`
- Use: `./bin/tpl agency` copies selected agent files from a local checkout
  into `.agents/skills` as Freebuff skills. No agency agents are vendored by
  default.

## RTK

RTK is referenced by `docs/engineering/agent-policy.md` and is not vendored.
`scripts/rtk.sh` downloads the official release when RTK is missing and the
user or agent asks for it. Its CLI is Apache-2.0; the bundled engine is
BUSL-1.1. See <https://github.com/rtk-ai/rtk>.

## Freebuff and Codebuff SDK

- Source: <https://github.com/CodebuffAI/freebuff>
- SDK: <https://github.com/CodebuffAI/freebuff/tree/main/sdk>
- Package: <https://www.npmjs.com/package/@codebuff/sdk>
- Commit inspected: `5a66e51fde20223f0e9192326a0711ac7d1688e0`
- Licence: Apache-2.0, Copyright CodebuffAI
- Use: engineering concepts adapted into Markdown and shell; no upstream
  Freebuff files are vendored; the tmux helper adapts the bracketed-paste sequence. The SDK is an optional harness, not a
  dependency. See `docs/agents/upstream-capabilities.md` and
  `docs/agents/sdk-adapter.md`.
- Credits: the agent roles, eval rubric, context rules, security boundary and
  tmux helper adapt ideas from the Freebuff repository. The template does not
  claim authorship of those ideas.

## Claude Code Infrastructure Showcase

- Source: <https://github.com/diet103/claude-code-infrastructure-showcase>
- Source commit: `07f75ce3c301259e857343596e7883b8ce5a9f50`
- Installed: the four essential hooks under `.claude/hooks/` and the Codex
  adapter at `.codex/hooks/_codex-adapter.sh`
- Licence: MIT, Copyright (c) 2025 Claude Code Infrastructure Contributors
- Text: `licenses/claude-code-infrastructure-showcase-MIT.txt`
- Use: adapted as the optional skill-activation hooks. The optional Stop hooks
  are not included. The hook runtime is installed from npm; this repository
  vendors the MIT hook source and does not download it at run time.
- See `docs/agents/hooks.md`.

## Context Mode

- Source: <https://github.com/mksglu/context-mode>
- Version used: `2.2.12`
- Licence: Elastic License 2.0, Copyright Mert Koseoglu
- Text: `licenses/context-mode-Elastic-2.0.txt`
- Use: installed by the user from npm (`npm i -g context-mode`) and configured
  for Freebuff by `./bin/tpl context setup --apply`. **Not vendored**: no
  upstream source, bundle or archive is stored in this repository, and no
  upstream file is relicensed under MIT. The template only writes JSON entries
  in `~/.agents/`.
- Limits: Elastic-2.0 restricts providing the software to others as a hosted
  or managed service. Installing and using it locally is what this template
  does. Do not copy its source into this repository.
- See `docs/adr/0003-context-mode-as-context-engine.md` and
  `docs/agents/context-mode.md`.

## last30days (pinned copy)

- Source: <https://github.com/mvanhorn/last30days-skill>
- Fetched at first use into `tools/last30days/.cache/`, pinned in
  `tools/last30days/PIN` at commit
  `3c8e96b510eff2d42de2b87468ea3210670a10b9` (v4.10.0)
- Licence: MIT, Copyright (c) 2026 Matt Van Horn
- Text: `tools/last30days/LICENSE`
- Use: `./scripts/pilot.sh research` runs the pinned engine through
  `tools/last30days/last30days.sh` to write a source-cited brief. The wrapper
  fetches the engine at the pin, checks the commit and the MIT licence, and
  keeps a local cache under `tools/`, not `.agents`, so no skill loader reads
  it. No installer runs. The cache is ignored by Git.

## Support the upstream projects

Freebuff is free and ad-funded. On 2026-12-10 it had no official donation page;
these are its official support paths, not third-party donation links:

- Website: <https://freebuff.com>
- Optional paid plans: <https://freebuff.com/plans>
- Advertise and fund free access: <https://freebuff.com/advertisers>
- Community and support: <https://discord.gg/yXG3w7wxfs>
- Codebuff API keys: <https://www.codebuff.com/api-keys>

Do not add an unofficial donation link. If Freebuff publishes one, record it
here with the date checked.
