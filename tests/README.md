# Tests

Project tests live here, named for the behaviour they protect. Keep fixtures
small; never add secrets or personal data.

`smoke-build.sh` is the template's own end-to-end test: it copies the
repository to a temporary directory, adds a small C program, and drives
`build`, `open`, `test`, `clean` and `build-release` through `bin/tpl`. Check
C17 runs it on every `./bin/tpl check`. It needs a C compiler and prints
`skip` without one.

Template checks do not live here: they are `scripts/validate.sh`, run by
`./bin/tpl check` and CI.
