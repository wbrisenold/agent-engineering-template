# Testing

Test behaviour at the smallest level that can fail for the right reason.

- **Unit**: pure logic, fast, no I/O.
- **Integration**: real boundaries (files, processes, HTTP stubs).
- **End-to-end**: one per critical journey; slow, run before release.
- **Regression**: every fixed bug gets a test named for the symptom.

## Rules

- A test must fail when the behaviour breaks; delete tests that cannot.
- No sleeps as synchronisation; wait for the condition.
- Fixtures are small and readable; no secrets or personal data.
- Flaky tests are fixed or removed, never retried until green.

## Running

`./bin/tpl test` runs `TEST_CMD`. Projects may add `TEST_FAST_CMD` for the loop
and keep the full suite for the gate.
