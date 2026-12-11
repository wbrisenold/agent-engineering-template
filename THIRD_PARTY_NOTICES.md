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

## Context Mode

- Source: <https://github.com/mksglu/context-mode>
- Release: `v2.2.12`, asset `context-mode.tar.gz`, sha256
  `7f3bf7064f717333ebda319ed21c43dd92afdd4dd76a1777594f76858d6e84d4`
- Licence: Elastic License 2.0, Copyright Mert Koseoglu
- Text: `licenses/context-mode-Elastic-2.0.txt`
- Use: installed by the user with `./bin/tpl context install --apply` and
  configured for one host at a time. **Not vendored**: no upstream source,
  bundle or archive is stored in this repository, and no upstream file is
  relicensed under MIT. The template only writes its own launcher, readme text
  and JSON entries.
- Limits: Elastic-2.0 restricts providing the software to others as a hosted
  or managed service. Installing and using it locally is what this template
  does. Do not copy its source into this repository.
- See `docs/adr/0003-context-mode-as-context-engine.md` and
  `docs/agents/context-mode.md`.

## Hindsight

Hindsight is an optional agent memory service from Hindsight AI
(`hindsightai/hindsight`). It is **not vendored**: no file from that repository
is copied here, and no image is pulled by this template.

- Licence: MIT
- Used as: an external MCP service over Streamable HTTP, wired by
  `./bin/tpl hindsight`
- Freebuff support: absent upstream. The template writes the HTTP entry the
  Freebuff CLI and SDK read and records the Desktop gap in
  `docs/agents/hindsight.md`.
- Upstream: <https://github.com/hindsightai/hindsight>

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
