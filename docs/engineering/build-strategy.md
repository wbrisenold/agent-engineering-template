# Build strategy

Native, local, incremental. No containers.

## Commands

`bin/tpl` reads `config/project.env`. Empty commands are reported, not faked.

| Key | Command | Notes |
| --- | --- | --- |
| `BOOTSTRAP_CMD` | one-time dependency install | reproducible lockfiles |
| `BUILD_CMD` | warm build | incremental by default |
| `BUILD_CLEAN_CMD` | clean build | only when warm cannot work |
| `BUILD_RELEASE_CMD` | release build | optimized artefacts |
| `RUN_CMD` | launch | starts the app detached |
| `TEST_CMD` | tests | fast subsets first |
| `LINT_CMD` | linters | warnings fail |
| `FORMAT_CMD` | formatter | check mode in CI |
| `TYPECHECK_CMD` | static types | where the language has them |

## Cache map

| Language | Warm state | Invalidated by |
| --- | --- | --- |
| Rust | `target/` | toolchain change, `Cargo.toml` feature change, `cargo clean` |
| Node | `node_modules/`, build cache | lockfile or engine change |
| Python | `.venv/`, `__pycache__` | dependency file change |
| Go | module and build cache | toolchain or `go.mod` change |
| C/C++ | object files, compiler cache | flags, headers, toolchain |
| Swift | `.build/` | package resolution, toolchain |

A clean build is required only when a stale cache produces a failure that
survives a correct rebuild, or when the toolchain changed incompatibly. Say
which cache was suspected and why.

## Launch ("open the app")

1. Find the canonical checkout.
2. Build warm. If it fails, fix the error; do not fall back to an old build.
3. Stop only the instance running the stale build.
4. Start the new build detached, log to a temporary file.
5. Confirm the process is alive; report the command, the log path and the
   result. If launch is impossible here, give the exact command and say it was
   not run.

`scripts/launch.sh` implements these steps for `RUN_CMD`.
