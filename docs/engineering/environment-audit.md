# Environment audit

Read-only audit of the machine that built and validated this template.

## System

| Item | Value |
| --- | --- |
| OS | Omarchy (Arch) Linux, kernel 7.2.15 |
| Architecture | x86_64 |
| CPU | Intel Core i7-9750H, 12 threads |
| Memory | 15 GiB total |
| Disk | 232 GB root, 163 GB free at audit time |

## Toolchain

| Tool | Version | Category |
| --- | --- | --- |
| git | 2.56.1 | required |
| gh | 2.106.0, authenticated as `wbrisenold` | required for GitHub work |
| python3 | 3.14.10 | required |
| node | 26.13.1 | optional |
| bun | 1.4.2 (Freebuff) | optional; runs the skills installer |
| cargo / rustc | 1.93.1 | optional |
| make, jq | present | optional |
| npm, npx | absent | note: installer runs through bun |
| shellcheck, actionlint, ruff, markdownlint | absent | optional; CI does not need them |
| docker, podman | present but unused | template forbids containers |

## Agent tooling

Skills installed at `.agents/skills` (39), pinned to
`mattpocock/skills@de544d8d` in `skills-lock.json`. Custom skills live in
`.agents/custom-skills/`.

## Findings

- Resources are sufficient for native incremental builds.
- No duplicate checkouts of this repository existed before creation.
- No required tool was missing.
- The installer's only gap was npm/npx; `bun x` runs the same official package.

Re-run `./bin/tpl doctor` on any machine; never copy this table as if it
described a different host.
