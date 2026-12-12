#!/usr/bin/env bash
# The template's own quality gate. Same script runs locally and in CI.
set -uo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
tmpdir=$(mktemp -d) || exit 1
trap 'rm -rf "$tmpdir"' EXIT
pass=0
fail=0
skipped=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }
skip() { printf 'skip %s\n' "$1"; skipped=$((skipped + 1)); }

# A template checkout carries the full scaffold. A derived project may run the
# core profile, which removes optional layers; the checks for an absent layer
# then skip instead of failing.
is_template=0
grep -qF '## Create a project from it' README.md 2>/dev/null && is_template=1

# C01 required files
missing=0
for f in AGENTS.md README.md LICENSE GLOSSARY.md CONTRIBUTING.md \
  docs/agents/issue-tracker.md docs/agents/triage-labels.md docs/agents/domain.md \
  docs/agents/audit.md docs/agents/context-management.md docs/agents/routing.md \
  docs/agents/security.md docs/engineering/workflow.md \
  docs/automation/ralph.md bin/tpl scripts/validate.sh scripts/checkpoint.sh \
  scripts/agent-capabilities.sh scripts/next-ticket.py \
  tests/checkpoint.sh tests/ralph-all.sh tests/session-start.sh \
  tests/core-profile.sh tests/blank-template.sh scripts/blank-template.sh \
  tests/agency-agents.sh scripts/agency-agents.py \
  scripts/session-start.sh scripts/demo.sh \
  .github/ISSUE_TEMPLATE/agent-task.yml \
  SECURITY.md CODEOWNERS docs/README.md skills-lock.json; do
  [ -f "$f" ] || { printf '     missing %s\n' "$f"; missing=1; }
done
if [ -d .claude ]; then
  for f in tests/skill-hooks.sh scripts/skill-hooks.sh \
    .claude/settings.json .claude/skills/skill-rules.json .codex/hooks.json \
    docs/agents/hooks.md; do
    [ -f "$f" ] || { printf '     missing %s\n' "$f"; missing=1; }
  done
fi
if [ "$missing" -eq 0 ]; then ok "C01 required files"; else bad "C01 required files"; fi

# C02 AGENTS.md carries the required sections
sections=0
for s in "## Commands" "## Agent skills" "### Issue tracker" "### Triage labels" "### Domain docs" "open the app" "## Audit every prompt" "## Context and recovery" "## Agent capabilities" "## Skill routing and orchestration"; do
  grep -qF "$s" AGENTS.md || { printf '     no %s\n' "$s"; sections=1; }
done
if [ "$sections" -eq 0 ]; then ok "C02 AGENTS.md sections"; else bad "C02 AGENTS.md sections"; fi

# C03 skill configuration present
if [ -f docs/agents/issue-tracker.md ] && [ -f docs/agents/domain.md ] && [ -f docs/agents/triage-labels.md ]; then
  ok "C03 skill configuration"
else
  bad "C03 skill configuration"
fi

# C04 relative links resolve
if python3 scripts/check-links.py >/tmp/tpl-links.log 2>&1; then
  ok "C04 relative links"
else
  printf '     %s\n' "$(head -5 "$tmpdir/links.log")"
  bad "C04 relative links"
fi

# C05 no container files
if find . -path ./.git -prune -o \( -iname 'Dockerfile*' -o -iname 'docker-compose*' -o -name '.devcontainer' \) -print | grep -q .; then
  bad "C05 no container files"
else
  ok "C05 no container files"
fi

# C06 no secrets in the tree
if grep -rInE '(ghp_[A-Za-z0-9]{30,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY|sk-[A-Za-z0-9]{24,})' \
  --exclude-dir=.git . >/tmp/tpl-secrets.log 2>&1 && [ -s /tmp/tpl-secrets.log ]; then
  printf '     %s\n' "$(head -3 "$tmpdir/secrets.log")"
  bad "C06 no secrets"
else
  ok "C06 no secrets"
fi

# C07 scripts are executable
notexec=0
for f in bin/tpl scripts/*.sh tests/*.sh evals/scenarios/*/check.sh; do
  [ -e "$f" ] || continue
  [ -x "$f" ] || { printf '     not executable: %s\n' "$f"; notexec=1; }
done
if [ "$notexec" -eq 0 ]; then ok "C07 executable bits"; else bad "C07 executable bits"; fi

# C08 shell syntax
shellbad=0
for f in bin/tpl scripts/*.sh tests/*.sh evals/scenarios/*/check.sh; do
  [ -e "$f" ] || continue
  bash -n "$f" || shellbad=1
done
if [ "$shellbad" -eq 0 ]; then ok "C08 shell syntax"; else bad "C08 shell syntax"; fi

# C09 Python syntax
py_files=()
for f in scripts/*.py; do
  [ -f "$f" ] && py_files+=("$f")
done
if [ "${#py_files[@]}" -eq 0 ] || python3 -m py_compile "${py_files[@]}" >/dev/null 2>&1; then
  rm -rf scripts/__pycache__
  ok "C09 Python syntax"
else
  bad "C09 Python syntax"
fi

# C10 skills installed and pinned
if [ -f skills-lock.json ] && python3 - <<'PY' >/dev/null 2>&1 && [ "$(find .agents/skills -name SKILL.md 2>/dev/null | wc -l)" -ge 10 ]; then
import json, sys
lock = json.load(open("skills-lock.json"))
skills = lock.get("skills", {})
assert len(skills) >= 10, "too few pinned skills"
assert all(len(s.get("commit", "")) >= 7 for s in skills.values()), "missing commit"
PY
  ok "C10 skills installed and pinned"
else
  bad "C10 skills installed and pinned"
fi

# C11 custom skills have the required shape
custom=0
for f in .agents/custom-skills/*/SKILL.md; do
  [ -f "$f" ] || { custom=1; printf '     no custom skills\n'; break; }
  for s in "name:" "description:" "## When to use" "## Procedure" "## Verification" "## Failure handling" "## Safety"; do
    grep -qF "$s" "$f" || { printf '     %s lacks %s\n' "$f" "$s"; custom=1; }
  done
done
if [ "$custom" -eq 0 ]; then ok "C11 custom skills"; else bad "C11 custom skills"; fi

# C12 workflow present and container-free
if [ -f .github/workflows/validate.yml ] && grep -q 'runs-on:' .github/workflows/validate.yml \
  && ! grep -qE '^[[:space:]]*container:' .github/workflows/validate.yml; then
  ok "C12 workflow"
else
  bad "C12 workflow"
fi

# C13 ignored artefacts
if grep -q '^target/$' .gitignore && grep -q '^node_modules/$' .gitignore && grep -q '^\.env$' .gitignore; then
  ok "C13 ignored artefacts"
else
  bad "C13 ignored artefacts"
fi

# C14 harness files stay pointers
if [ "$(wc -l < CLAUDE.md)" -le 20 ] && [ "$(wc -l < GEMINI.md)" -le 20 ] \
  && grep -q 'AGENTS.md' CLAUDE.md && grep -q 'AGENTS.md' GEMINI.md; then
  ok "C14 harness pointers"
else
  bad "C14 harness pointers"
fi

# C15 command interface answers
if ./bin/tpl status >/dev/null 2>&1; then
  ok "C15 command interface"
else
  bad "C15 command interface"
fi

# C16 Ralph cannot push or merge
if ! grep -qE 'git[[:space:]]+push|gh[[:space:]]+pr[[:space:]]+merge|git[[:space:]]+reset[[:space:]]+--hard' scripts/ralph.sh; then
  ok "C16 Ralph safety"
else
  bad "C16 Ralph safety"
fi

# C17 native build smoke test
if tests/smoke-build.sh >"$tmpdir/smoke.log" 2>&1; then
  ok "C17 native build smoke"
else
  printf '     %s\n' "$(head -10 "$tmpdir/smoke.log")"
  bad "C17 native build smoke"
fi

# C18 cleanup refuses protected paths and removes ignored artefacts
if (
  set -e
  sandbox="$tmpdir/cleanup"
  mkdir -p "$sandbox/scripts" "$sandbox/build"
  cp scripts/cleanup.sh "$sandbox/scripts/cleanup.sh"
  cd "$sandbox" || exit 1
  git init -q
  printf 'build/\n' > .gitignore
  printf 'secret\n' > .env
  touch build/out
  if ./scripts/cleanup.sh --apply .env >/dev/null 2>&1; then exit 1; fi
  [ -f .env ] || exit 1
  ./scripts/cleanup.sh --apply build >/dev/null
  [ ! -e build ] || exit 1
) >"$tmpdir/cleanup.log" 2>&1; then
  ok "C18 cleanup safety"
else
  printf '     %s\n' "$(head -6 "$tmpdir/cleanup.log")"
  bad "C18 cleanup safety"
fi

# C19 default policy named in every session and every Ralph run
policy_problems=0
[ -f docs/engineering/agent-policy.md ] || policy_problems=$((policy_problems + 1))
for needle in "rtk-ai/rtk" "DietrichGebert/ponytail" "JuliusBrussee/caveman"; do
  grep -q "$needle" docs/engineering/agent-policy.md || policy_problems=$((policy_problems + 1))
done
grep -q 'docs/engineering/agent-policy.md' AGENTS.md || policy_problems=$((policy_problems + 1))
if (
  set -e
  sandbox="$tmpdir/policy"
  mkdir -p "$sandbox/scripts"
  cp scripts/ralph.sh scripts/rtk.sh "$sandbox/scripts/"
  cd "$sandbox" || exit 1
  git init -q
  printf 'seed\n' > seed.txt
  git add -A
  git -c user.name=t -c user.email=t@t commit -qm seed
  RTK_INSTALL_DIR="$sandbox/bin" RTK_INSTALLER_URL="file://$root/tests/rtk-fake-installer.sh" \
    ./scripts/ralph.sh --agent cat --iterations 1 --ticket 0 > "$tmpdir/prompt.log" 2>&1
  grep -q 'docs/engineering/agent-policy.md' "$tmpdir/prompt.log" || exit 1
  grep -q '.agents/skills/ponytail/SKILL.md' "$tmpdir/prompt.log" || exit 1
  grep -q '.agents/skills/caveman/SKILL.md' "$tmpdir/prompt.log" || exit 1
  grep -q 'RTK is available at' "$tmpdir/prompt.log"
); then :; else policy_problems=$((policy_problems + 1)); fi
if [ ! -f .agents/skills/ponytail/SKILL.md ] || [ ! -f .agents/skills/caveman/SKILL.md ]; then
  policy_problems=$((policy_problems + 1))
fi
python3 - <<'EOF' || policy_problems=$((policy_problems + 1))
import json, sys
skills = json.load(open("skills-lock.json"))["skills"]
ok = (skills.get("ponytail", {}).get("source") == "DietrichGebert/ponytail"
      and skills.get("caveman", {}).get("source") == "JuliusBrussee/caveman")
sys.exit(0 if ok else 1)
EOF
if [ "$policy_problems" -eq 0 ]; then
  ok "C19 default policy"
else
  bad "C19 default policy"
fi

# C20 Ralph refuses a dirty working tree
if (
  set -e
  sandbox="$tmpdir/ralph"
  mkdir -p "$sandbox/scripts"
  cp scripts/ralph.sh "$sandbox/scripts/ralph.sh"
  cd "$sandbox" || exit 1
  git init -q
  printf 'x\n' > dirty.txt
  if ./scripts/ralph.sh --agent true --iterations 1 >"$tmpdir/ralph.log" 2>&1; then
    exit 1
  fi
  grep -q 'working tree is dirty' "$tmpdir/ralph.log"
) ; then
  ok "C20 Ralph clean tree"
else
  printf '     %s\n' "$(head -4 "$tmpdir/ralph.log" 2>/dev/null)"
  bad "C20 Ralph clean tree"
fi

# C21 Ralph fails loudly
if (
  set -e
  sandbox="$tmpdir/ralph-fail"
  mkdir -p "$sandbox/scripts"
  cp scripts/ralph.sh scripts/rtk.sh "$sandbox/scripts/"
  cd "$sandbox" || exit 1
  git init -q
  printf 'seed\n' > seed.txt
  git add -A
  git -c user.name=t -c user.email=t@t commit -qm seed
  if RTK_INSTALL_DIR="$sandbox/bin" RTK_INSTALLER_URL="file://$root/tests/rtk-fake-installer.sh" \
    ./scripts/ralph.sh --agent false --iterations 3 --ticket 0 > "$tmpdir/ralph-fail.log" 2>&1; then
    exit 1
  fi
  grep -q 'three consecutive failures' "$tmpdir/ralph-fail.log"
); then
  ok "C21 Ralph exit status"
else
  printf '     %s\n' "$(head -4 "$tmpdir/ralph-fail.log" 2>/dev/null)"
  bad "C21 Ralph exit status"
fi

# C22 third-party licence texts
if [ -s licenses/ponytail-MIT.txt ] && [ -s licenses/caveman-Apache-2.0.txt ] \
  && [ -s licenses/mattpocock-MIT.txt ] \
  && grep -q 'MIT License' licenses/ponytail-MIT.txt \
  && grep -q 'Apache License' licenses/caveman-Apache-2.0.txt \
  && grep -q 'MIT License' licenses/mattpocock-MIT.txt \
  && grep -q 'Ponytail' THIRD_PARTY_NOTICES.md \
  && grep -q 'Caveman' THIRD_PARTY_NOTICES.md \
  && grep -q 'Matt Pocock' THIRD_PARTY_NOTICES.md; then
  ok "C22 licence texts"
else
  bad "C22 licence texts"
fi

# C23 RTK installs when missing and refuses to replace a foreign rtk
if (
  set -e
  sandbox="$tmpdir/rtk"
  mkdir -p "$sandbox/bin"
  env PATH=/usr/bin:/bin RTK_INSTALL_DIR="$sandbox/bin" \
    RTK_INSTALLER_URL="file://$root/tests/rtk-fake-installer.sh" \
    ./scripts/rtk.sh ensure > "$tmpdir/rtk.log" 2>&1
  grep -q 'rtk usable' "$tmpdir/rtk.log" || exit 1
  grep -q '^RTK_DIR=' "$tmpdir/rtk.log" || exit 1
  grep -q 'rtk is not on PATH' "$tmpdir/rtk.log" || exit 1
  rtk_dir=$(sed -n 's/^RTK_DIR=//p' "$tmpdir/rtk.log" | head -1)
  env PATH="$rtk_dir:/usr/bin:/bin" rtk gain >/dev/null || exit 1
  env PATH=/usr/bin:/bin ./scripts/rtk.sh check > "$tmpdir/rtk-check.log" 2>&1 && exit 1
  mkdir -p "$sandbox/foreign"
  printf '#!/bin/sh\nexit 1\n' > "$sandbox/foreign/rtk"
  chmod +x "$sandbox/foreign/rtk"
  if env PATH="$sandbox/foreign:/usr/bin:/bin" RTK_INSTALL_DIR="$sandbox/other" \
    RTK_INSTALLER_URL="file://$root/tests/rtk-fake-installer.sh" \
    ./scripts/rtk.sh ensure > "$tmpdir/rtk-foreign.log" 2>&1; then
    exit 1
  fi
  grep -q 'refusing' "$tmpdir/rtk-foreign.log" || exit 1
  [ ! -e "$sandbox/other/rtk" ] || exit 1
); then
  ok "C23 RTK auto-install"
else
  printf '     %s\n' "$(head -4 "$tmpdir/rtk.log" 2>/dev/null)"
  bad "C23 RTK auto-install"
fi

# C24 bootstrap installs RTK, retries after the project step, keeps exit status
if (
  sandbox="$tmpdir/bootstrap"
  mkdir -p "$sandbox/bin" "$sandbox/scripts" "$sandbox/config" "$sandbox/late"
  cp bin/tpl "$sandbox/bin/tpl"
  cp scripts/rtk.sh "$sandbox/scripts/rtk.sh"
  cd "$sandbox" || exit 1

  printf 'BOOTSTRAP_CMD="true"\n' > "$sandbox/config/project.env"
  env PATH=/usr/bin:/bin RTK_INSTALL_DIR="$sandbox/rtk" \
    RTK_INSTALLER_URL="file://$root/tests/rtk-fake-installer.sh" \
    ./bin/tpl bootstrap > "$tmpdir/bootstrap.log" 2>&1 || exit 1
  grep -q 'rtk usable' "$tmpdir/bootstrap.log" || exit 1
  grep -q 'rtk ready' "$tmpdir/bootstrap.log" || exit 1
  [ -e "$sandbox/rtk/rtk" ] || exit 1

  env PATH=/usr/bin:/bin RTK_INSTALL_DIR="$sandbox/missing" \
    RTK_INSTALLER_URL="file://$tmpdir/absent" \
    ./bin/tpl bootstrap > "$tmpdir/bootstrap-soft.log" 2>&1 || exit 1
  grep -q 'rtk unavailable' "$tmpdir/bootstrap-soft.log" || exit 1

  printf 'BOOTSTRAP_CMD="sh %s"\n' "$root/tests/rtk-fake-installer.sh" > "$sandbox/config/project.env"
  env PATH="$sandbox/late:/usr/bin:/bin" RTK_INSTALL_DIR="$sandbox/late" \
    RTK_INSTALLER_URL="file://$tmpdir/absent" \
    ./bin/tpl bootstrap > "$tmpdir/bootstrap-retry.log" 2>&1 || exit 1
  grep -q 'rtk ready' "$tmpdir/bootstrap-retry.log" || exit 1
  [ -e "$sandbox/late/rtk" ] || exit 1

  printf 'BOOTSTRAP_CMD="true"\n' > "$sandbox/config/project.env"
  mkdir -p "$sandbox/foreign"
  printf '#!/bin/sh\nexit 1\n' > "$sandbox/foreign/rtk"
  chmod +x "$sandbox/foreign/rtk"
  env PATH="$sandbox/foreign:/usr/bin:/bin" RTK_INSTALL_DIR="$sandbox/other" \
    RTK_INSTALLER_URL="file://$root/tests/rtk-fake-installer.sh" \
    ./bin/tpl bootstrap > "$tmpdir/bootstrap-foreign.log" 2>&1 || exit 1
  grep -q 'left untouched' "$tmpdir/bootstrap-foreign.log" || exit 1
  [ ! -e "$sandbox/other/rtk" ] || exit 1

  printf 'BOOTSTRAP_CMD="false"\n' > "$sandbox/config/project.env"
  if env PATH=/usr/bin:/bin RTK_INSTALL_DIR="$sandbox/rtk2" \
    RTK_INSTALLER_URL="file://$root/tests/rtk-fake-installer.sh" \
    ./bin/tpl bootstrap > "$tmpdir/bootstrap-fail.log" 2>&1; then
    exit 1
  fi
  true
); then
  ok "C24 bootstrap installs RTK"
else
  printf '     %s\n' "$(head -4 "$tmpdir/bootstrap.log" 2>/dev/null)"
  bad "C24 bootstrap installs RTK"
fi

# C25 RTK hook installs for a named or detected harness, and from bootstrap
if (
  sandbox="$tmpdir/hook"
  mkdir -p "$sandbox/bin" "$sandbox/scripts" "$sandbox/config"
  cp scripts/rtk.sh "$sandbox/scripts/rtk.sh"
  cp bin/tpl "$sandbox/bin/tpl"
  cat > "$sandbox/bin/rtk" <<'RTK'
#!/bin/sh
case "${1:-}" in
  gain) exit 0 ;;
  --version) echo "rtk fixture" ;;
  init) printf '%s\n' "$*" >> "$RTK_HOOK_LOG" ;;
  *) exit 0 ;;
esac
RTK
  chmod +x "$sandbox/bin/rtk"
  printf 'BOOTSTRAP_CMD="true"\n' > "$sandbox/config/project.env"
  mkdir -p "$sandbox/home-repo"
  PATH="$sandbox/bin:/usr/bin:/bin" HOME="$sandbox/home-repo" RTK_HOOK_LOG="$tmpdir/hook.log" \
    ./scripts/rtk.sh hook codex > "$tmpdir/hook-codex.log" 2>&1 || exit 1
  grep -q -- 'init -g --codex' "$tmpdir/hook.log" || exit 1
  : > "$tmpdir/hook.log"
  env RTK_AGENT=claude HOME="$sandbox/home-repo" RTK_HOOK_LOG="$tmpdir/hook.log" PATH="$sandbox/bin:/usr/bin:/bin" \
    ./scripts/rtk.sh hook > "$tmpdir/hook-auto.log" 2>&1 || exit 1
  grep -q -- 'init -g --hook-only --auto-patch' "$tmpdir/hook.log" || exit 1
  : > "$tmpdir/hook.log"
  mkdir -p "$sandbox/home-codex/.codex"
  env -u RTK_AGENT HOME="$sandbox/home-codex" RTK_HOOK_LOG="$tmpdir/hook.log" \
    PATH="$sandbox/bin:/usr/bin:/bin" ./scripts/rtk.sh hook > "$tmpdir/hook-detect-codex.log" 2>&1 || exit 1
  grep -q -- 'init -g --codex' "$tmpdir/hook.log" || exit 1
  : > "$tmpdir/hook.log"
  mkdir -p "$sandbox/home-claude/.claude"
  env -u RTK_AGENT HOME="$sandbox/home-claude" RTK_HOOK_LOG="$tmpdir/hook.log" \
    PATH="$sandbox/bin:/usr/bin:/bin" ./scripts/rtk.sh hook > "$tmpdir/hook-detect-claude.log" 2>&1 || exit 1
  grep -q -- 'init -g --hook-only --auto-patch' "$tmpdir/hook.log" || exit 1
  cd "$sandbox" || exit 1
  env RTK_AGENT=gemini RTK_HOOK_LOG="$tmpdir/hook-bootstrap.log" PATH="$sandbox/bin:/usr/bin:/bin" \
    ./bin/tpl bootstrap > "$tmpdir/bootstrap-hook.log" 2>&1 || exit 1
  grep -q 'rtk hook installed' "$tmpdir/bootstrap-hook.log" || exit 1
  grep -q -- 'init -g --gemini --auto-patch' "$tmpdir/hook-bootstrap.log" || exit 1
  true
); then
  ok "C25 RTK hook"
else
  printf '     %s\n' "$(head -4 "$tmpdir/hook-codex.log" 2>/dev/null)"
  bad "C25 RTK hook"
fi


# C26 agent-intelligence capabilities exist
missing_cap=0
for f in .agents/custom-skills/audit/SKILL.md \
  .agents/custom-skills/context-management/SKILL.md \
  .agents/custom-skills/codebase-discovery/SKILL.md \
  .agents/custom-skills/orchestration/SKILL.md \
  docs/agents/audit.md docs/agents/context-management.md \
  docs/agents/routing.md docs/agents/security.md \
  scripts/agent-capabilities.sh; do
  [ -e "$f" ] || { printf '     missing %s\n' "$f"; missing_cap=1; }
done
if [ "$missing_cap" -eq 0 ]; then ok "C26 agent capabilities"; else bad "C26 agent capabilities"; fi

# C27 audit and context load in AGENTS.md and in a captured Ralph prompt
audit_problems=0
for needle in docs/agents/audit.md .agents/custom-skills/audit/SKILL.md \
  docs/agents/context-management.md .agents/custom-skills/context-management/SKILL.md; do
  grep -qF "$needle" AGENTS.md || audit_problems=$((audit_problems + 1))
done
if (
  set -e
  sandbox="$tmpdir/audit-prompt"
  mkdir -p "$sandbox/scripts" "$sandbox/docs/automation"
  cp scripts/ralph.sh scripts/rtk.sh scripts/checkpoint.sh "$sandbox/scripts/"
  cd "$sandbox" || exit 1
  git init -q
  printf 'seed\n' > seed.txt
  printf '# Progress\n' > docs/automation/progress.md
  printf 'docs/automation/state.md\n' > .gitignore
  git add -A
  git -c user.name=t -c user.email=t@t commit -qm seed
  RTK_INSTALL_DIR="$tmpdir/rtk-audit" RTK_INSTALLER_URL="file://$root/tests/rtk-fake-installer.sh" \
    ./scripts/ralph.sh --agent cat --iterations 1 --ticket 0 > "$tmpdir/audit-prompt.log" 2>&1
  for needle in 'docs/agents/audit.md' 'docs/agents/routing.md' \
    'docs/agents/context-management.md' '.agents/custom-skills/audit/SKILL.md' \
    '.agents/custom-skills/context-management/SKILL.md' \
    '.agents/custom-skills/codebase-discovery/SKILL.md' \
    'pre-execution audit' 'post-execution audit'; do
    grep -qF "$needle" "$tmpdir/audit-prompt.log" || exit 1
  done
  grep -q '^Issue: 0$' docs/automation/state.md
); then :; else audit_problems=$((audit_problems + 1)); fi
if [ "$audit_problems" -eq 0 ]; then ok "C27 audit in AGENTS and Ralph"; else bad "C27 audit in AGENTS and Ralph"; fi

# C28 routing table and three compatibility levels
route_problems=0
for needle in Bug Feature Refactor "Build failure" Research "Open the app" "Long autonomous task" "Code review" diagnosing-bugs code-review; do
  grep -qF "$needle" docs/agents/routing.md || route_problems=$((route_problems + 1))
done
for needle in Native Portable Minimum "model" "harness" "Never claim"; do
  grep -qF "$needle" docs/automation/agent-compatibility.md || route_problems=$((route_problems + 1))
done
if [ "$route_problems" -eq 0 ]; then ok "C28 routing and compatibility"; else bad "C28 routing and compatibility"; fi

# C29 upstream inventory pins the source and licence
if [ ! -f docs/agents/upstream-capabilities.md ]; then
  skip "C29 upstream inventory (removed)"
else
upstream_problems=0
for needle in 5a66e51fde20223f0e9192326a0711ac7d1688e0 Apache-2.0 "120" \
  "context-pruner" "file-explorer" "reviewer" "basher" "researcher" "librarian" \
  "browser-use" "No upstream Freebuff files are vendored"; do
  grep -qF "$needle" docs/agents/upstream-capabilities.md || upstream_problems=$((upstream_problems + 1))
done
grep -qF "5a66e51fde20223f0e9192326a0711ac7d1688e0" THIRD_PARTY_NOTICES.md || upstream_problems=$((upstream_problems + 1))
grep -qF "Apache-2.0" THIRD_PARTY_NOTICES.md || upstream_problems=$((upstream_problems + 1))
if [ "$upstream_problems" -eq 0 ]; then ok "C29 upstream inventory"; else bad "C29 upstream inventory"; fi
fi

# C30 checkpoint contract and context preservation
context_problems=0
if ! tests/checkpoint.sh >"$tmpdir/checkpoint.log" 2>&1; then
  context_problems=$((context_problems + 1))
fi
for needle in "user request" "unresolved" "errors" "next action" "state.md" \
  "never changes the model's real context window"; do
  grep -qF "$needle" docs/agents/context-management.md || context_problems=$((context_problems + 1))
done
grep -qF "docs/automation/state.md" .gitignore || context_problems=$((context_problems + 1))
if [ "$context_problems" -eq 0 ]; then ok "C30 context and checkpoint"; else bad "C30 context and checkpoint"; fi

# C31 docs describe the implemented capabilities
if [ "$is_template" -eq 0 ] || [ ! -f docs/engineering/validation.md ]; then
  skip "C31 capability docs (core profile)"
else
docs_problems=0
for needle in "Agent intelligence" "Audit" "Context" "Routing" "Compatibility" "Upstream"; do
  grep -qF "$needle" README.md || docs_problems=$((docs_problems + 1))
done
for needle in "C26" "C27" "C28" "C29" "C30" "C31" "C32" "C33" "C34" "C35" "C36" "C37" "C38" "upstream" "checkpoint"; do
  grep -qiF "$needle" docs/engineering/validation.md || docs_problems=$((docs_problems + 1))
done
if [ "$docs_problems" -eq 0 ]; then ok "C31 capability docs"; else bad "C31 capability docs"; fi
fi

# C32 model-neutral role contract, including negative fixtures
if [ ! -d .agents/roles ]; then
  skip "C32 model-neutral roles (removed)"
elif tests/agent-role.sh >"$tmpdir/roles.log" 2>&1; then
  ok "C32 model-neutral roles"
else
  printf '     %s\n' "$(head -5 "$tmpdir/roles.log")"
  bad "C32 model-neutral roles"
fi

# C33 capability probe is valid JSON and respects explicit levels
cap_problems=0
scripts/agent-capabilities.sh --json >"$tmpdir/cap.json" 2>&1 || cap_problems=1
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["level"] in ("native","portable","minimum"); assert "budget_tokens" in d["context"]' "$tmpdir/cap.json" || cap_problems=1
AGENT_CAPABILITY_LEVEL=minimum scripts/agent-capabilities.sh --json >"$tmpdir/cap-min.json" 2>&1 || cap_problems=1
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["level"] == "minimum"' "$tmpdir/cap-min.json" || cap_problems=1
AGENT_CAPABILITY_LEVEL=native AGENT_SUBAGENTS=0 scripts/agent-capabilities.sh --json >"$tmpdir/cap-native.json" 2>&1 || cap_problems=1
python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); assert d["subagents"] is False' "$tmpdir/cap-native.json" || cap_problems=1
if AGENT_CAPABILITY_LEVEL=bogus scripts/agent-capabilities.sh --json >/dev/null 2>&1; then cap_problems=1; fi
if TPL_CONTEXT_BUDGET='1"' scripts/agent-capabilities.sh --json >/dev/null 2>&1; then cap_problems=1; fi
if TPL_CONTEXT_BUDGET=-1 scripts/agent-capabilities.sh --json >/dev/null 2>&1; then cap_problems=1; fi
if TPL_CONTEXT_BUDGET=1000 TPL_CONTEXT_COMPACT=2000 scripts/agent-capabilities.sh --json >/dev/null 2>&1; then cap_problems=1; fi
if [ "$cap_problems" -eq 0 ]; then ok "C33 capability probe"; else bad "C33 capability probe"; fi

# C34 eval runner contract with a stub agent and a model-neutral judge prompt
if [ ! -x scripts/agent-eval.sh ] || [ ! -d evals ]; then
  skip "C34 eval runner (removed)"
elif tests/agent-eval.sh >"$tmpdir/eval.log" 2>&1 && [ -f evals/judge-prompt.md ]; then
  ok "C34 eval runner"
else
  printf '     %s\n' "$(head -5 "$tmpdir/eval.log")"
  bad "C34 eval runner"
fi

# C35 Markdown-only agent surface; vendor skill data is non-executable
security_problems=0
if { [ -d .agents/roles ] && find .agents/roles -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.mjs' -o -name '*.cjs' -o -name 'mcp.json' \) | grep -q .; } || find .agents/custom-skills -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.mjs' -o -name '*.cjs' -o -name 'mcp.json' \) | grep -q .; then
  security_problems=1
fi
if find .agents -type f -perm /111 | grep -q .; then
  security_problems=1
fi
for needle in "Trust boundary" "MCP" "secrets" "never auto-run"; do
  grep -qF "$needle" docs/agents/security.md || security_problems=1
done
grep -qF "docs/agents/security.md" AGENTS.md || security_problems=1
if [ "$security_problems" -eq 0 ]; then ok "C35 agent security"; else bad "C35 agent security"; fi

# C36 upstream inventory covers the whole inspected tree
if [ ! -f docs/agents/upstream-capabilities.md ]; then
  skip "C36 upstream scope (removed)"
else
inventory_problems=0
for needle in "docs/agents-and-tools.md" "docs/testing.md" "evals/buffbench" \
  "packages/agent-runtime" "sdk" "227" "CodebuffClient" "scripts/tmux" "tmux-viewer" "scripts/tmux-agent.sh" "120" "50" "276" "19"; do
  grep -qF "$needle" docs/agents/upstream-capabilities.md || inventory_problems=1
done
if [ "$inventory_problems" -eq 0 ]; then ok "C36 upstream scope"; else bad "C36 upstream scope"; fi
fi

# C37 optional tmux TUI helper
if [ ! -x scripts/tmux-agent.sh ] || [ ! -f tests/tmux-agent.sh ]; then
  skip "C37 tmux helper (removed)"
elif tests/tmux-agent.sh >"$tmpdir/tmux.log" 2>&1; then
  ok "C37 tmux helper"
else
  printf '     %s\n' "$(head -5 "$tmpdir/tmux.log")"
  bad "C37 tmux helper"
fi

# C38 optional SDK adapter and upstream credits
if [ ! -f docs/agents/sdk-adapter.md ] || [ ! -x scripts/check-sdk-contract.py ]; then
  skip "C38 SDK adapter and credits (removed)"
else
sdk_problems=0
scripts/check-sdk-contract.py >"$tmpdir/sdk.log" 2>&1 || sdk_problems=1
for needle in "0.10.7" CodebuffClient agentDefinitions agentDirs maxAgentSteps previousRun loadSkills toolNames "disableAgentRegistry" "includeHomeSkills" "run_terminal_command" "read_files"; do
  grep -qF "$needle" docs/agents/sdk-adapter.md || sdk_problems=1
done
for needle in "Credits and support" "freebuff.com/plans" "freebuff.com/advertisers" "discord.gg/yXG3w7wxfs"; do
  grep -qF "$needle" README.md || sdk_problems=1
done
for needle in "Apache-2.0" "Matt Pocock" "freebuff.com/plans" "freebuff.com/advertisers" "no official donation page"; do
  grep -qF "$needle" THIRD_PARTY_NOTICES.md || sdk_problems=1
done
if [ "$sdk_problems" -eq 0 ]; then ok "C38 SDK adapter and credits"; else bad "C38 SDK adapter and credits"; fi
fi

# C39 Context Mode entry point, status contract and offline fixtures
if [ ! -x scripts/context-mode.sh ]; then
  skip "C39 Context Mode entry point (removed)"
  skip "C40 RTK hook ownership (no Context Mode)"
  skip "C41 Context Mode licence (removed)"
  skip "C42 Context Mode wiring (removed)"
else
ctx_problems=0
[ -x scripts/context-mode.sh ] || ctx_problems=1
[ -x tests/context-mode.sh ] || ctx_problems=1
./bin/tpl context help >/dev/null 2>&1 || ctx_problems=1
if ! scripts/context-mode.sh status --json >"$tmpdir/ctx.json" 2>/dev/null; then
  ctx_problems=1
fi
if ! python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
for key in ("harness", "context_adapter", "install", "mcp", "hooks", "readiness", "hook_approval"):
    assert key in d, key
assert d["readiness"] in ("fallback", "installed-only", "mcp-ready", "configured"), d["readiness"]' "$tmpdir/ctx.json" 2>/dev/null; then
  ctx_problems=1
fi
if ! tests/context-mode.sh >"$tmpdir/ctx-test.log" 2>&1; then
  printf '     %s\n' "$(head -3 "$tmpdir/ctx-test.log")"
  ctx_problems=1
fi
if [ "$ctx_problems" -eq 0 ]; then ok "C39 Context Mode entry point"; else bad "C39 Context Mode entry point"; fi

# C40 RTK does not add a hook when Context Mode already owns the shell output
if (
  set -e
  sandbox="$tmpdir/rtk-own"
  mkdir -p "$sandbox/scripts" "$sandbox/bin"
  cp scripts/rtk.sh "$sandbox/scripts/rtk.sh"
  cat >"$sandbox/scripts/context-mode.sh" <<'CM'
#!/bin/sh
echo '{ "harness": "freebuff", "hooks": "configured", "readiness": "configured" }'
CM
  chmod +x "$sandbox/scripts/context-mode.sh"
  cat >"$sandbox/bin/rtk" <<'RTK'
#!/bin/sh
case "${1:-}" in
  gain) exit 0 ;;
  --version) echo "rtk fixture" ;;
  init) printf '%s\n' "$*" >> "$RTK_HOOK_LOG" ;;
  *) exit 0 ;;
esac
RTK
  chmod +x "$sandbox/bin/rtk"
  : >"$tmpdir/rtk-own.log"
  PATH="$sandbox/bin:/usr/bin:/bin" RTK_HOOK_LOG="$tmpdir/rtk-own.log" \
    "$sandbox/scripts/rtk.sh" hook codex >"$tmpdir/rtk-own.out" 2>&1
  [ ! -s "$tmpdir/rtk-own.log" ] || exit 1
  grep -q 'context-mode owns the hooks' "$tmpdir/rtk-own.out"
); then ok "C40 RTK hook ownership"; else bad "C40 RTK hook ownership"; fi

# C41 Context Mode licence, provenance and no vendored bundle
license_problems=0
[ -s licenses/context-mode-Elastic-2.0.txt ] || license_problems=1
grep -qi 'elastic license' licenses/context-mode-Elastic-2.0.txt || license_problems=1
for needle in "Context Mode" "Elastic-2.0" "2.2.12" "Not vendored"; do
  grep -qF "$needle" THIRD_PARTY_NOTICES.md || license_problems=1
done
if find . -path ./.git -prune -o \( -name 'server.mjs' -o -name 'hook.mjs' -o -name 'context-mode*.tar.gz' \) -print | grep -q .; then
  license_problems=1
fi
if [ "$license_problems" -eq 0 ]; then ok "C41 Context Mode licence"; else bad "C41 Context Mode licence"; fi

# C42 Context Mode is wired into the instructions, policy and context docs
ctx_docs=0
for needle in "./bin/tpl context" "docs/agents/context-mode.md"; do
  grep -qF "$needle" AGENTS.md || ctx_docs=1
done
grep -qF "Context Mode" README.md || ctx_docs=1
for needle in ctx_execute ctx_batch; do
  grep -qF "$needle" docs/engineering/agent-policy.md || ctx_docs=1
  grep -qF "$needle" docs/agents/context-management.md || ctx_docs=1
  grep -qF "$needle" .agents/custom-skills/context-management/SKILL.md || ctx_docs=1
done
grep -qF "ctx_execute" .agents/roles/context-manager.md || ctx_docs=1
if [ "$ctx_docs" -eq 0 ]; then ok "C42 Context Mode wiring"; else bad "C42 Context Mode wiring"; fi
fi

# C43 no machine-specific path reaches the template
path_problems=0
if grep -rn --exclude-dir=.git --exclude-dir=node_modules --exclude-dir=tsc-cache \
  --exclude-dir=state --exclude-dir=results --exclude='*.log' \
  --exclude=.git --exclude=validate.sh --exclude=validation.md \
  -e '/home/ken' -e '/opt/Freebuff' -e 'gnome-libsecret' . >"$tmpdir/paths.log" 2>&1; then
  printf '     %s\n' "$(head -3 "$tmpdir/paths.log")"
  path_problems=1
fi
if [ "$path_problems" -eq 0 ]; then ok "C43 no machine paths"; else bad "C43 no machine paths"; fi

# C44 the capability probe reports Context Mode separately
if [ ! -x scripts/context-mode.sh ]; then
  skip "C44 capability probe reports context (removed)"
  skip "C45 Context Mode working route (removed)"
else
cap_ctx_problems=0
scripts/agent-capabilities.sh --json >"$tmpdir/cap-ctx.json" 2>/dev/null || cap_ctx_problems=1
if ! python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
c = d["context_mode"]
assert isinstance(c, dict), c
assert c["readiness"] in ("fallback", "installed-only", "mcp-ready", "configured", "unknown"), c' "$tmpdir/cap-ctx.json" 2>/dev/null; then
  cap_ctx_problems=1
fi
if [ "$cap_ctx_problems" -eq 0 ]; then ok "C44 capability probe reports context"; else bad "C44 capability probe reports context"; fi

# C45 Context Mode writes the route that ran on Freebuff
ctx_route=0
grep -qF 'hook_adapter=claude-code' scripts/context-mode.sh || ctx_route=1
grep -qF "hook --agent \$hook_adapter" scripts/context-mode.sh || ctx_route=1
grep -qF '&& exec' scripts/context-mode.sh || ctx_route=1
grep -qF 'server --agent codex' scripts/context-mode.sh || ctx_route=1
grep -qF 'hook --agent codex' scripts/context-mode.sh && ctx_route=1
grep -qF 'hook --agent claude-code' docs/agents/context-mode.md || ctx_route=1
grep -qF '/bin/sh' docs/agents/context-mode.md || ctx_route=1
if [ "$ctx_route" -eq 0 ]; then ok "C45 Context Mode working route"; else bad "C45 Context Mode working route"; fi
fi

# C46-C48, C54 and C56 are template-only checks. A derived project skips them.

# C46 initialize flow includes the setup skill
if [ "$is_template" -eq 0 ]; then
  skip "C46 initialize flow (template only)"
else
init_flow=0
for doc in AGENTS.md README.md docs/getting-started.md docs/beginner-guide.md; do
  grep -qF 'setup-matt-pocock-skills' "$doc" || init_flow=1
done
if [ "$init_flow" -eq 0 ]; then ok "C46 initialize flow"; else bad "C46 initialize flow"; fi
fi

# C47 a derived repository keeps no template identity
if [ "$is_template" -eq 0 ]; then
  skip "C47 template identity (derived project)"
else
origin=$(git remote get-url origin 2>/dev/null || true)
identity=1
case "$origin" in
  https://github.com/wbrisenold/agent-engineering-template|\
  https://github.com/wbrisenold/agent-engineering-template.git|\
  git@github.com:wbrisenold/agent-engineering-template.git|\
  ssh://git@github.com/wbrisenold/agent-engineering-template.git) ;;
  *)
    if git grep -n -F -e 'wbrisenold/agent-engineering-template' \
      -e 'Agent Engineering Template' -e 'agent-engineering-template' \
      -e 'This affects the template itself' \
      -- . ':!scripts/init-repo.sh' ':!scripts/validate.sh' >"$tmpdir/identity.log" 2>&1; then
      printf '     %s\n' "$(head -3 "$tmpdir/identity.log")"
      identity=0
    fi
    if ! grep -qF '## Create a project from it' README.md 2>/dev/null; then
      if git grep -n -F -e 'this template' -e 'This template' \
        -e 'Use this template' -e '--template ' \
        -- . ':!scripts/init-repo.sh' ':!scripts/validate.sh' ':!.agents' \
        >"$tmpdir/generic.log" 2>&1; then
        printf '     %s\n' "$(head -3 "$tmpdir/generic.log")"
        identity=0
      fi
      phrase_check() {
        if grep -qF -- "$2" "$1" 2>/dev/null; then
          printf '     %s: %s\n' "$1" "$2"
          identity=0
        fi
      }
      phrase_check README.md 'Use this template'
      phrase_check README.md '--template '
      phrase_check README.md 'This template makes'
      phrase_check README.md 'The template can be'
      phrase_check README.md 'Update the template'
      phrase_check README.md 'Template docs and scripts'
      phrase_check README.md 'supports this template'
      phrase_check docs/getting-started.md '## 1. Create the repository'
      phrase_check docs/getting-started.md 'Use this template'
      phrase_check docs/getting-started.md '--template '
      phrase_check docs/beginner-guide.md '## 2. Make your own repository'
      phrase_check docs/beginner-guide.md 'Use this template'
      phrase_check docs/beginner-guide.md '--template '
      phrase_check docs/beginner-guide.md 'supports this template'
      phrase_check AGENTS.md 'Template status'
      phrase_check docs/agents/issue-tracker.md 'made from this template'
    fi ;;
esac
if [ "$identity" -eq 1 ]; then ok "C47 template identity removed"; else bad "C47 template identity removed"; fi
fi

# C48 Pilot start, status and resume
if [ "$is_template" -eq 0 ]; then
  skip "C48 Pilot start (template fixtures)"
elif tests/pilot.sh >"$tmpdir/pilot.log" 2>&1; then
  ok "C48 Pilot start"
else
  bad "C48 Pilot start"
  printf '     %s\n' "$(tail -3 "$tmpdir/pilot.log")"
fi

# C49 Ralph all-ticket queue
if tests/ralph-all.sh >"$tmpdir/ralph-all.log" 2>&1; then
  ok "C49 Ralph all-ticket queue"
else
  bad "C49 Ralph all-ticket queue"
  printf '     %s\n' "$(tail -3 "$tmpdir/ralph-all.log")"
fi

# C50 harness pointers
harness_bad=0
for f in CLAUDE.md GEMINI.md .github/copilot-instructions.md \
  .cursor/rules/000-project.mdc CONVENTIONS.md \
  .windsurf/rules/000-project.md .clinerules/000-project.md; do
  if [ ! -f "$f" ]; then
    printf '     missing %s\n' "$f"
    harness_bad=1
    continue
  fi
  grep -qi 'AGENTS.md' "$f" || { printf '     %s does not name AGENTS.md\n' "$f"; harness_bad=1; }
  [ "$(wc -l < "$f")" -le 20 ] || { printf '     %s is more than a pointer\n' "$f"; harness_bad=1; }
done
grep -q '^alwaysApply: true$' .cursor/rules/000-project.mdc || { printf '     Cursor rule is not always-on\n'; harness_bad=1; }
grep -q '^trigger: always_on$' .windsurf/rules/000-project.md || { printf '     Windsurf rule is not always-on\n'; harness_bad=1; }
if [ "$harness_bad" -eq 0 ]; then ok "C50 harness pointers"; else bad "C50 harness pointers"; fi

# C51 doc truth
truth_bad=0
grep -q 'source of truth' docs/engineering/quality-gates.md || {
  printf '     quality-gates.md does not name the source of truth\n'
  truth_bad=1
}
for f in docs/engineering/quality-gates.md docs/engineering/validation.md docs/engineering/readiness.md; do
  [ -f "$f" ] || continue
  if grep -Eq 'runs [0-9]+ checks|Last local run:.*[0-9]+ of [0-9]+' "$f"; then
    printf '     stale gate count claim in %s\n' "$f"
    truth_bad=1
  fi
done
if grep -rInE '([?&]ref=[A-Za-z0-9_-]{4,}|via=rewards_link)' \
  README.md AGENTS.md docs >/dev/null 2>&1; then
  printf '     referral or tracking parameter in docs\n'
  truth_bad=1
fi
if [ "$truth_bad" -eq 0 ]; then ok "C51 doc truth"; else bad "C51 doc truth"; fi

# C52 trust boundary
trust_bad=0
for f in SECURITY.md CODEOWNERS; do
  [ -f "$f" ] || { printf '     missing %s\n' "$f"; trust_bad=1; }
done
grep -qi 'advisories' SECURITY.md || { printf '     SECURITY.md has no private channel\n'; trust_bad=1; }
grep -Eq '^[^#]*@[A-Za-z0-9_-]+' CODEOWNERS || { printf '     CODEOWNERS has no owner\n'; trust_bad=1; }
[ -x .githooks/pre-push ] || { printf '     pre-push is missing or not executable\n'; trust_bad=1; }
if .githooks/pre-push >/dev/null 2>&1; then
  printf '     pre-push allowed a push without TPL_ALLOW_PUSH\n'
  trust_bad=1
fi
if ! TPL_ALLOW_PUSH=1 .githooks/pre-push >/dev/null 2>&1; then
  printf '     pre-push refused an approved push\n'
  trust_bad=1
fi
[ -x scripts/install-hooks.sh ] || { printf '     install-hooks.sh is not executable\n'; trust_bad=1; }
grep -q 'install-hooks.sh' scripts/init-repo.sh || { printf '     init does not install the guard\n'; trust_bad=1; }
grep -q 'install-hooks.sh' bin/tpl || { printf '     bootstrap does not install the guard\n'; trust_bad=1; }
hooktmp=$(mktemp -d)
mkdir -p "$hooktmp/scripts" "$hooktmp/.githooks"
cp scripts/install-hooks.sh "$hooktmp/scripts/"
cp .githooks/pre-push "$hooktmp/.githooks/"
chmod +x "$hooktmp/scripts/install-hooks.sh" "$hooktmp/.githooks/pre-push"
if (cd "$hooktmp" && git init -q && git config core.hooksPath .my-hooks &&
  ./scripts/install-hooks.sh) >/dev/null 2>&1; then
  printf '     installer overwrote a custom hooks path\n'
  trust_bad=1
fi
if ! (cd "$hooktmp" && ./scripts/install-hooks.sh --force &&
  [ "$(git config core.hooksPath)" = ".githooks" ]) >/dev/null 2>&1; then
  printf '     installer --force did not set the guard\n'
  trust_bad=1
fi
rm -rf "$hooktmp"
if [ "$trust_bad" -eq 0 ]; then ok "C52 trust boundary"; else bad "C52 trust boundary"; fi

# C53 session-start recovery
if tests/session-start.sh >"$tmpdir/session.log" 2>&1; then
  ok "C53 session-start recovery"
else
  bad "C53 session-start recovery"
  printf '     %s\n' "$(tail -3 "$tmpdir/session.log")"
fi

# C54 local demo; a derived project and a nested demo skip the check
if [ "$is_template" -eq 0 ]; then
  skip "C54 local demo (derived project)"
elif [ "${TPL_DEMO:-0}" = "1" ]; then
  skip "C54 local demo (nested)"
elif TPL_DEMO_CLEAN=1 scripts/demo.sh >"$tmpdir/demo.log" 2>&1; then
  ok "C54 local demo"
else
  bad "C54 local demo"
  printf '     %s\n' "$(tail -5 "$tmpdir/demo.log")"
fi

# C55 agent task form
form=".github/ISSUE_TEMPLATE/agent-task.yml"
form_bad=0
[ -f "$form" ] || { printf '     missing %s\n' "$form"; form_bad=1; }
for field in context acceptance blocked_by verification; do
  grep -q "id: $field" "$form" 2>/dev/null || { printf '     form lacks %s\n' "$field"; form_bad=1; }
done
if [ "$form_bad" -eq 0 ]; then ok "C55 agent task form"; else bad "C55 agent task form"; fi

# C56 core profile: a derived child deletes the extra layers and still passes
if [ "$is_template" -eq 0 ]; then
  skip "C56 core profile (template only)"
elif tests/core-profile.sh >"$tmpdir/core.log" 2>&1; then
  ok "C56 core profile"
else
  bad "C56 core profile"
  printf '     %s\n' "$(tail -5 "$tmpdir/core.log")"
fi

# C57 blank profile: a derived child removes credits, empties README, still passes
if [ "$is_template" -eq 0 ]; then
  skip "C57 blank profile (template only)"
elif tests/blank-template.sh >"$tmpdir/blank.log" 2>&1; then
  ok "C57 blank profile"
else
  bad "C57 blank profile"
  printf '     %s\n' "$(tail -5 "$tmpdir/blank.log")"
fi

# C58 agency-agents Freebuff adapter: selection, consent and DSH skill target
if tests/agency-agents.sh >"$tmpdir/agency.log" 2>&1; then
  ok "C58 agency agents"
else
  bad "C58 agency agents"
  printf '     %s\n' "$(tail -5 "$tmpdir/agency.log")"
fi

# C59 skill hooks: merge without replacing Context Mode or unrelated hooks
if [ ! -f scripts/skill-hooks.sh ] || [ ! -f tests/skill-hooks.sh ]; then
  skip "C59 skill hooks (removed)"
elif tests/skill-hooks.sh >"$tmpdir/skill-hooks.log" 2>&1; then
  ok "C59 skill hooks"
else
  bad "C59 skill hooks"
  printf '     %s\n' "$(tail -5 "$tmpdir/skill-hooks.log")"
fi

# C60 session-start hook: scoped install, foreign hooks, fail-open
if [ ! -f scripts/session-hook.sh ] || [ ! -f tests/session-hook.sh ]; then
  skip "C60 session-start hook (removed)"
elif tests/session-hook.sh >"$tmpdir/session-hook.log" 2>&1; then
  ok "C60 session-start hook"
else
  bad "C60 session-start hook"
  printf '     %s\n' "$(tail -5 "$tmpdir/session-hook.log")"
fi

# C61 Pilot drift: phase list, start entry point and start docs agree
if [ ! -f tests/pilot-drift.sh ] || [ ! -f docs/agents/pilot.md ] || \
  [ ! -f docs/getting-started.md ] || [ ! -f docs/beginner-guide.md ]; then
  skip "C61 Pilot drift (blank profile)"
elif tests/pilot-drift.sh >"$tmpdir/pilot-drift.log" 2>&1; then
  ok "C61 Pilot drift"
else
  bad "C61 Pilot drift"
  printf '     %s\n' "$(tail -5 "$tmpdir/pilot-drift.log")"
fi

# C62 pinned research tool: vendored, licensed, no skill loading, no installer
if [ ! -f tools/last30days/PIN ] || [ ! -f tests/research.sh ]; then
  skip "C62 pinned research tool (removed)"
else
  research_bad=0
  for f in tools/last30days/PIN tools/last30days/LICENSE tools/last30days/README.md \
    tools/last30days/last30days.sh; do
    [ -s "$f" ] || { printf '     missing %s\n' "$f"; research_bad=1; }
  done
  [ ! -e tools/last30days/upstream ] || { printf '     the vendored upstream copy must be gone\n'; research_bad=1; }
  grep -q 'skills/last30days/scripts/last30days.py' tools/last30days/last30days.sh || { printf '     wrapper has the wrong engine path\n'; research_bad=1; }
  grep -q 'sparse-checkout' tools/last30days/last30days.sh || { printf '     wrapper has no sparse fetch\n'; research_bad=1; }
  grep -q '^source: https://github.com/mvanhorn/last30days-skill$' tools/last30days/PIN || { printf '     PIN has no source\n'; research_bad=1; }
  grep -Eq '^commit: [0-9a-f]{40}$' tools/last30days/PIN || { printf '     PIN has no commit\n'; research_bad=1; }
  grep -qi 'MIT License' tools/last30days/LICENSE || { printf '     LICENSE is not MIT\n'; research_bad=1; }
  [ -x tools/last30days/last30days.sh ] || { printf '     wrapper is not executable\n'; research_bad=1; }
  [ ! -e .agents/skills/last30days ] || { printf '     .agents/skills/last30days must not exist\n'; research_bad=1; }
  grep -Eq 'npx|npm install|pip install|skills add' tools/last30days/last30days.sh && { printf '     wrapper names an installer\n'; research_bad=1; }
  if tests/research.sh >"$tmpdir/research.log" 2>&1; then
    [ "$research_bad" -eq 0 ] && ok "C62 pinned research tool" || bad "C62 pinned research tool"
  else
    bad "C62 pinned research tool"
    printf '     %s\n' "$(tail -5 "$tmpdir/research.log")"
  fi
fi

# C63 harness detection: explicit flag, documented markers, consent, no restart
if [ ! -f scripts/harness.sh ] || [ ! -f tests/harness.sh ]; then
  skip "C63 harness detection (removed)"
elif tests/harness.sh >"$tmpdir/harness.log" 2>&1; then
  ok "C63 harness detection"
else
  bad "C63 harness detection"
  printf '     %s\n' "$(tail -5 "$tmpdir/harness.log")"
fi

# C64 public-template positioning: no product claim and one seven-phase path
if ! grep -qF '**Status:** public template' README.md 2>/dev/null; then
  skip "C64 public-template positioning (derived project)"
else
  position_bad=0
  for phrase in 'public template' 'GitHub Discussions' 'no response promise' \
    'full scaffold is the default' 'no second fast route' 'OpenInterpreter'; do
    grep -qi "$phrase" README.md || { printf '     README lacks: %s\n' "$phrase"; position_bad=1; }
  done
  grep -qi 'public beta' README.md && { printf '     README still says public beta\n'; position_bad=1; }
  for entry in '1 setup' '2 grill' '3 spec' '4 tickets' '5 implement' '6 review' '7 retro'; do
    number=${entry%% *}
    phase=${entry#* }
    grep -q "# $number\. $phase" README.md || { printf '     README path lacks phase %s\n' "$phase"; position_bad=1; }
  done
  readme_path=$(sed -n '/A new project runs all seven phases in order:/,/^```$/p' README.md |
    sed -n 's/.*pilot\.sh \([a-z-]*\).*/\1/p' | paste -sd' ' -)
  expected_path='start phase research grill-done phase spec spec tickets tickets implement review retro'
  if [ "$readme_path" != "$expected_path" ]; then
    printf '     README path order differs: %s\n' "$readme_path"
    position_bad=1
  fi
  if git tag 2>/dev/null | grep -Eq '^v?1\.0'; then
    printf '     a 1.0 release tag exists\n'
    position_bad=1
  fi
  if [ "$position_bad" -eq 0 ]; then
    ok "C64 public-template positioning"
  else
    bad "C64 public-template positioning"
  fi
fi

# C65 one path: the README seven-phase command sequence runs in a child repo
if [ ! -f tests/path.sh ] || ! grep -qF '**Status:** public template' README.md 2>/dev/null; then
  skip "C65 one path (derived project)"
elif tests/path.sh >"$tmpdir/path.log" 2>&1; then
  ok "C65 one path"
else
  bad "C65 one path"
  printf '     %s\n' "$(tail -5 "$tmpdir/path.log")"
fi

printf '\n%s checks passed, %s failed, %s skipped\n' "$pass" "$fail" "$skipped"
[ "$fail" -eq 0 ]
