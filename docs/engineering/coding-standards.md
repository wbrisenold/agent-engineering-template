# Coding standards

Rules apply to every language; the quality gate enforces what can be automated.

## Structure

- One responsibility per module; small, stable public interfaces.
- No circular dependencies. No dead code. No unused dependencies.
- No wrapper that only forwards a call.
- Dependencies need a reason; prefer the standard library first.

## Clarity

- Names say what a thing is or does. No abbreviations a new reader must decode.
- Errors are handled where they can be acted on; never swallowed silently.
- Comments explain why, not what. Keep them short and factual.
- Public behaviour gets a test; regressions get a test that names the bug.

## Safety

- No secrets in source, tests, fixtures or CI.
- Validate external input at the boundary.
- Destructive operations are explicit, confirmed and reversible where possible.

## Warnings

Treat first-party warnings as errors. A third-party warning that cannot be fixed
is documented in the pull request with cause, impact and follow-up.

## Agents

- Change the smallest surface that solves the problem.
- Run the gate before claiming done.
- Never weaken a check, delete a test or hide a failure to pass.
