#!/usr/bin/env bash
# The template's own quality gate. Same script runs locally and in CI.
set -uo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root" || exit 1
tmpdir=$(mktemp -d) || exit 1
trap 'rm -rf "$tmpdir"' EXIT
pass=0
fail=0
ok() { printf 'ok   %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n' "$1"; fail=$((fail + 1)); }

# C01 required files
missing=0
for f in AGENTS.md README.md LICENSE GLOSSARY.md CONTRIBUTING.md \
  docs/agents/issue-tracker.md docs/agents/triage-labels.md docs/agents/domain.md \
  docs/agents/audit.md docs/agents/context-management.md docs/agents/routing.md \
  docs/agents/upstream-capabilities.md docs/agents/roles.md \
  docs/agents/evaluation.md docs/agents/security.md docs/agents/sdk-adapter.md \
  docs/engineering/validation.md docs/engineering/workflow.md \
  docs/automation/ralph.md bin/tpl scripts/validate.sh scripts/checkpoint.sh \
  scripts/agent-role.sh scripts/agent-capabilities.sh scripts/agent-eval.sh \
  scripts/check-roles.py scripts/check-sdk-contract.py scripts/tmux-agent.sh \
  tests/checkpoint.sh tests/agent-eval.sh tests/agent-role.sh tests/tmux-agent.sh \
  evals/judge-prompt.md skills-lock.json; do
  [ -f "$f" ] || { printf '     missing %s\n' "$f"; missing=1; }
done
if [ "$missing" -eq 0 ]; then ok "C01 required files"; else bad "C01 required files"; fi

# C02 AGENTS.md carries the required sections
sections=0
for s in "## Commands" "## Agent skills" "### Issue tracker" "### Triage labels" "### Domain docs" "open the app" "## Audit every prompt" "## Context and recovery" "## Model-neutral roles and evals" "## Skill routing and orchestration"; do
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
  [ -x "$f" ] || { printf '     not executable: %s\n' "$f"; notexec=1; }
done
if [ "$notexec" -eq 0 ]; then ok "C07 executable bits"; else bad "C07 executable bits"; fi

# C08 shell syntax
shellbad=0
for f in bin/tpl scripts/*.sh tests/*.sh evals/scenarios/*/check.sh; do
  bash -n "$f" || shellbad=1
done
if [ "$shellbad" -eq 0 ]; then ok "C08 shell syntax"; else bad "C08 shell syntax"; fi

# C09 Python syntax
if python3 -m py_compile scripts/check-links.py scripts/check-roles.py scripts/check-sdk-contract.py >/dev/null 2>&1; then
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
  PATH="$sandbox/bin:/usr/bin:/bin" RTK_HOOK_LOG="$tmpdir/hook.log" \
    ./scripts/rtk.sh hook codex > "$tmpdir/hook-codex.log" 2>&1 || exit 1
  grep -q -- 'init -g --codex' "$tmpdir/hook.log" || exit 1
  : > "$tmpdir/hook.log"
  env RTK_AGENT=claude RTK_HOOK_LOG="$tmpdir/hook.log" PATH="$sandbox/bin:/usr/bin:/bin" \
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
  docs/agents/routing.md docs/agents/upstream-capabilities.md \
  docs/agents/roles.md docs/agents/evaluation.md docs/agents/security.md \
  docs/agents/sdk-adapter.md \
  .agents/roles/orchestrator.md .agents/roles/auditor.md \
  .agents/roles/reviewer.md .agents/roles/researcher.md \
  .agents/roles/librarian.md .agents/roles/thinker.md \
  .agents/roles/explorer.md .agents/roles/executor.md \
  .agents/roles/context-manager.md evals/scenarios/bug-fix/check.sh \
  scripts/agent-role.sh scripts/agent-capabilities.sh scripts/agent-eval.sh \
  tests/agent-eval.sh; do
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
upstream_problems=0
for needle in 5a66e51fde20223f0e9192326a0711ac7d1688e0 Apache-2.0 "120" \
  "context-pruner" "file-explorer" "reviewer" "basher" "researcher" "librarian" \
  "browser-use" "No upstream Freebuff files are vendored"; do
  grep -qF "$needle" docs/agents/upstream-capabilities.md || upstream_problems=$((upstream_problems + 1))
done
grep -qF "5a66e51fde20223f0e9192326a0711ac7d1688e0" THIRD_PARTY_NOTICES.md || upstream_problems=$((upstream_problems + 1))
grep -qF "Apache-2.0" THIRD_PARTY_NOTICES.md || upstream_problems=$((upstream_problems + 1))
if [ "$upstream_problems" -eq 0 ]; then ok "C29 upstream inventory"; else bad "C29 upstream inventory"; fi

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
docs_problems=0
for needle in "Agent intelligence" "Audit" "Context" "Routing" "Compatibility" "Upstream"; do
  grep -qF "$needle" README.md || docs_problems=$((docs_problems + 1))
done
for needle in "C26" "C27" "C28" "C29" "C30" "C31" "C32" "C33" "C34" "C35" "C36" "C37" "C38" "upstream" "checkpoint"; do
  grep -qiF "$needle" docs/engineering/validation.md || docs_problems=$((docs_problems + 1))
done
if [ "$docs_problems" -eq 0 ]; then ok "C31 capability docs"; else bad "C31 capability docs"; fi

# C32 model-neutral role contract, including negative fixtures
if tests/agent-role.sh >"$tmpdir/roles.log" 2>&1; then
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
if tests/agent-eval.sh >"$tmpdir/eval.log" 2>&1 && [ -f evals/judge-prompt.md ]; then
  ok "C34 eval runner"
else
  printf '     %s\n' "$(head -5 "$tmpdir/eval.log")"
  bad "C34 eval runner"
fi

# C35 Markdown-only agent surface; vendor skill data is non-executable
security_problems=0
if find .agents/roles .agents/custom-skills -type f \( -name '*.ts' -o -name '*.tsx' -o -name '*.js' -o -name '*.mjs' -o -name '*.cjs' -o -name 'mcp.json' \) | grep -q .; then
  security_problems=1
fi
if find .agents -type f -perm /111 | grep -q .; then
  security_problems=1
fi
for needle in "Trust boundary" "MCP" "secrets" "temporary repository" "never auto-run"; do
  grep -qF "$needle" docs/agents/security.md || security_problems=1
done
grep -qF "docs/agents/security.md" AGENTS.md || security_problems=1
if [ "$security_problems" -eq 0 ]; then ok "C35 agent security"; else bad "C35 agent security"; fi

# C36 upstream inventory covers the whole inspected tree
inventory_problems=0
for needle in "docs/agents-and-tools.md" "docs/testing.md" "evals/buffbench" \
  "packages/agent-runtime" "sdk" "227" "CodebuffClient" "scripts/tmux" "tmux-viewer" "scripts/tmux-agent.sh" "120" "50" "276" "19"; do
  grep -qF "$needle" docs/agents/upstream-capabilities.md || inventory_problems=1
done
if [ "$inventory_problems" -eq 0 ]; then ok "C36 upstream scope"; else bad "C36 upstream scope"; fi

# C37 optional tmux TUI helper
if tests/tmux-agent.sh >"$tmpdir/tmux.log" 2>&1; then
  ok "C37 tmux helper"
else
  printf '     %s\n' "$(head -5 "$tmpdir/tmux.log")"
  bad "C37 tmux helper"
fi

# C38 optional SDK adapter and upstream credits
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

# C39 Context Mode entry point, status contract and offline fixtures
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

# C43 no machine-specific path reaches the template
path_problems=0
if grep -rn --exclude-dir=.git --exclude=.git --exclude=validate.sh --exclude=validation.md \
  -e '/home/ken' -e '/opt/Freebuff' -e 'gnome-libsecret' . >"$tmpdir/paths.log" 2>&1; then
  printf '     %s\n' "$(head -3 "$tmpdir/paths.log")"
  path_problems=1
fi
if [ "$path_problems" -eq 0 ]; then ok "C43 no machine paths"; else bad "C43 no machine paths"; fi

# C44 the capability probe reports Context Mode separately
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

# C45 Hindsight entry point, status contract and offline fixtures
hind_problems=0
[ -x scripts/hindsight.sh ] || hind_problems=1
[ -x tests/hindsight.sh ] || hind_problems=1
./bin/tpl hindsight help >/dev/null 2>&1 || hind_problems=1
if ! HINDSIGHT_AGENTS_DIR="$tmpdir/hind-agents" HINDSIGHT_STATE_DIR="$tmpdir/hind-state" \
  HINDSIGHT_API_URL=http://127.0.0.1:9 scripts/hindsight.sh status --json >"$tmpdir/hind.json" 2>/dev/null; then
  hind_problems=1
fi
if ! python3 -c 'import json,sys
d = json.load(open(sys.argv[1]))
for key in ("service", "harness", "transport", "server", "mcp", "readiness", "bank", "desktop"):
    assert key in d, key
assert d["transport"] == "http", d
assert d["readiness"] in ("absent", "invalid", "differs", "unreachable", "http-only"), d
assert d["desktop"] == "stdio-only", d' "$tmpdir/hind.json" 2>/dev/null; then
  hind_problems=1
fi
if ! tests/hindsight.sh >"$tmpdir/hind-test.log" 2>&1; then
  printf '     %s\n' "$(head -3 "$tmpdir/hind-test.log")"
  hind_problems=1
fi
if [ "$hind_problems" -eq 0 ]; then ok "C45 Hindsight entry point"; else bad "C45 Hindsight entry point"; fi

# C46 Hindsight is wired into the instructions and the audit record exists
hind_docs=0
for needle in "./bin/tpl hindsight" "docs/agents/hindsight.md"; do
  grep -qF "$needle" AGENTS.md || hind_docs=1
done
grep -qF "Hindsight" README.md || hind_docs=1
[ -s docs/agents/hindsight.md ] || hind_docs=1
for needle in "## Method" "http-only"; do
  grep -qiF "$needle" docs/agents/hindsight.md || hind_docs=1
done
grep -qF "Not in the list" docs/agents/hindsight.md || hind_docs=1
[ -s docs/adr/0004-hindsight-as-optional-memory.md ] || hind_docs=1
if [ "$hind_docs" -eq 0 ]; then ok "C46 Hindsight wiring"; else bad "C46 Hindsight wiring"; fi

# C47 Hindsight licence, provenance and no vendored or auto-started service
hind_lic=0
for needle in "Hindsight" "MIT" "not vendored" "Streamable HTTP"; do
  grep -qiF "$needle" THIRD_PARTY_NOTICES.md || hind_lic=1
done
if grep -qF -- "--restart" scripts/hindsight.sh; then
  hind_lic=1
fi
grep -qF "HINDSIGHT_API_RETAIN_EXTRACTION_MODE" docs/agents/hindsight.md || hind_lic=1
if grep -rqE 'hindsight.*\.(tar\.gz|whl|whl\.metadata|image)' . --exclude-dir=.git --exclude=validate.sh 2>/dev/null; then
  hind_lic=1
fi
if [ "$hind_lic" -eq 0 ]; then ok "C47 Hindsight licence"; else bad "C47 Hindsight licence"; fi

# C48 the local stack is reproducible with one command
serve_problems=0
./bin/tpl hindsight serve --help >/dev/null 2>&1 || serve_problems=1
if command -v hindsight-api >/dev/null 2>&1; then
  if ! HINDSIGHT_PG_DIR="$tmpdir/hind-pg" scripts/hindsight.sh serve --dry-run >"$tmpdir/serve.out" 2>&1; then
    serve_problems=1
  fi
  grep -q 'hindsight-api' "$tmpdir/serve.out" || serve_problems=1
  grep -q 'pg_ctl' "$tmpdir/serve.out" || serve_problems=1
  if [ -d "$tmpdir/hind-pg" ]; then
    serve_problems=1
  fi
fi
grep -qF "./bin/tpl hindsight serve" docs/agents/hindsight.md || serve_problems=1
if [ "$serve_problems" -eq 0 ]; then ok "C48 Hindsight local stack"; else bad "C48 Hindsight local stack"; fi

printf '\n%s checks passed, %s failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
