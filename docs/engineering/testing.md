# Testing

Test behaviour at the smallest level that can fail for the right reason.

- **Unit**: pure logic, fast, no I/O.
- **Integration**: real boundaries (files, processes, HTTP stubs).
- **End-to-end**: one per critical journey; slow, run before release.
- **Regression**: every fixed bug gets a test named for the symptom.

## Test value bar

A test earns its place only when its failure would mean a real incident:
money, access, data loss, security, a contract with another system, or logic
with real branching. Do not test appearance, static copy, source text or mocks
talking to themselves. Prefer one test at the lowest level that reproduces a
bug. Tests that cannot fail for the right reason are deleted, not updated until
green.

The template's own gate checks are contract guards for instruction files,
prompts and scripts. They are not an exception to the behaviour rule: each has a
named failure class and no test asserts only that a sentence exists when a
script can prove the behaviour.

## Rules

- A test must fail when the behaviour breaks; delete tests that cannot.
- No sleeps as synchronisation; wait for the condition.
- Fixtures are small and readable; no secrets or personal data.
- Flaky tests are fixed or removed, never retried until green.

## Running

`./bin/tpl test` runs `TEST_CMD`. Projects may add `TEST_FAST_CMD` for the loop
and keep the full suite for the gate.
