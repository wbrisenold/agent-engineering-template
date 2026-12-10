# Cleanup

Space is cheap; rebuild time is not. Keep warm caches, remove junk.

## Safe routine (default)

`./bin/tpl clean` removes only ignored build output, and only inside a Git
checkout, where "ignored" can be confirmed: `target/`, `dist/`,
`build/`, `out/` and similar, each confirmed ignored by Git first.

`scripts/cleanup.sh --report` lists candidate directories with sizes and says
which are protected.

## Explicitly authorized

`scripts/cleanup.sh --apply <path>` deletes one named path after printing it.
There is no recursive sweep of the home directory.

## Protected, never removed by routine cleanup

`AGENTS.md`, `GLOSSARY.md`, skill directories and `SKILL.md` files, ADRs,
approved specs, `docs/automation/progress.md`, lockfiles, active dependency
directories, warm build caches, current binaries, uncommitted work, user files.

## Record

Report reclaimed space when measurable (`du -sh` before and after). Do not run
cleanup during a download or a build.

## RepoClean

`repoclean --path . --report --findings` lists candidates with reasons. Read the
report; do not pass `--confirm` in this template. Apply only changes you have
verified are ignored by Git and are not warm caches. If RepoClean reports every
file as untracked, check `git config --get extensions.worktreeConfig`; its Go
Git reader cannot open a checkout with that option set.
