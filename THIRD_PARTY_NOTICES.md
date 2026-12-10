# Third-party notices

This template vendors two upstream skills under `.agents/skills/`. Their
licence texts are copied verbatim into `licenses/`.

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

## RTK

RTK is referenced by `docs/engineering/agent-policy.md` and is not vendored.
`scripts/rtk.sh` downloads the official release when RTK is missing and the
user or agent asks for it. Its CLI is Apache-2.0; the bundled engine is
BUSL-1.1. See <https://github.com/rtk-ai/rtk>.

## Freebuff

- Source: <https://github.com/CodebuffAI/freebuff>
- Commit inspected: `5a66e51fde20223f0e9192326a0711ac7d1688e0`
- Licence: Apache-2.0, Copyright CodebuffAI
- Use: engineering concepts adapted into Markdown and shell; no upstream
  source code is copied or executed. See `docs/agents/upstream-capabilities.md`.
