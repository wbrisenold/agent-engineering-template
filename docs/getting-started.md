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

Ask your agent: **initialize this repository**. It will:

1. read `AGENTS.md` and `docs/agents/`;
2. replace the template identity in `README.md` and `docs/agents/issue-tracker.md`;
3. ask which language and toolchain the project uses, then write
   `config/project.env`;
4. run `scripts/init-repo.sh` to create the five labels and enable issues;
5. run `./bin/tpl check`;
6. commit when you authorize it.

Manual equivalent:

```bash
cp config/project.env.example config/project.env
$EDITOR config/project.env       # set BUILD_CMD, TEST_CMD, ...
./bin/tpl bootstrap              # prerequisites, and RTK when missing
./scripts/init-repo.sh
./bin/tpl check
```

`bootstrap` also runs `scripts/rtk.sh ensure`, before and once after your
project command. On a new machine that installs RTK, through brew or winget
when available and otherwise into `~/.local/bin`, then prints the directory to
add to `PATH`. If the project command installs a prerequisite RTK needs, the
second attempt can succeed. If both fail, bootstrap still keeps the project
result and says RTK is unavailable.

## Optional: agent memory

Hindsight keeps facts across sessions. It is not required, and the template
works without it.

```bash
./bin/tpl hindsight serve --dry-run   # what it would start
./bin/tpl hindsight serve             # local model, no key
./bin/tpl hindsight setup --apply     # point Freebuff's CLI at it
./bin/tpl hindsight status
```

See `agents/hindsight.md` for the limits, including that Freebuff Desktop
cannot load the HTTP entry yet.

## 4. First slice

Pick one vertical slice through the product and implement it end to end before
adding more. Record the decision in `docs/adr/` when it constrains later work.
