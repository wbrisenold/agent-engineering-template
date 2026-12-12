# Getting started

## 1. Create the repository

Use **Use this template** on GitHub, or:

```bash
gh repo create <you>/<project> --template wbrisenold/agent-engineering-template --public --clone
cd <project>
```

## 2. Audit the machine

```bash
./bin/tpl doctor
```

This reports the operating system, cores, memory, disk, Git, GitHub CLI,
authentication, compilers, package managers, caches and agent skills. It never
prints secret values.

## 3. Initialize the project

Start with the [Pilot](agents/pilot.md). Say "hello" or "start", or ask your
agent: **initialize this repository**. It will:

1. read `AGENTS.md` and `docs/agents/`;
2. replace the template identity in `README.md` and `docs/agents/issue-tracker.md`;
3. ask which language and toolchain the project uses, then write
   `config/project.env`;
4. run `scripts/init-repo.sh` to rewrite the repository identity and, with
   `gh`, create the five labels and enable issues. Without `gh` it does the
   local edits and reports the GitHub steps as pending;
5. follow the `setup-matt-pocock-skills` skill once to complete the GitHub
   tracker, the label mapping and the domain docs;
6. run `./bin/tpl check`;
7. commit when you authorize it.

Manual equivalent:

```bash
cp config/project.env.example config/project.env
$EDITOR config/project.env       # set BUILD_CMD, TEST_CMD, ...
./bin/tpl bootstrap              # prerequisites, and RTK when missing
./scripts/init-repo.sh
# then follow the setup-matt-pocock-skills skill once
./bin/tpl check
```

Pass `--title "..."` and `--purpose "..."` to set the H1 and the registry
row. Pass `--repo OWNER/NAME` when the checkout has no GitHub origin remote.

## Blank option

For a first run with no template credits and an empty README:

```bash
./scripts/init-repo.sh --blank
```

It runs the core profile, removes the template guides and author's prose,
empties `README.md`, gives `LICENSE` a new copyright holder (the local Git
user, or the repository owner when that name is unset), and keeps the template
MIT, Freebuff Apache and skill licence notices. To apply it after init, run
`./bin/tpl blank --yes`.

`bootstrap` also runs `scripts/rtk.sh ensure`, before and once after your
project command. On a new machine that installs RTK, through brew or winget
when available and otherwise into `~/.local/bin`, then prints the directory to
add to `PATH`. If the project command installs a prerequisite RTK needs, the
second attempt can succeed. If both fail, bootstrap still keeps the project
result and says RTK is unavailable.

## 4. First slice

Pick one vertical slice through the product and implement it end to end before
adding more. Record the decision in `docs/adr/` when it constrains later work.
