#!/usr/bin/env bash
# Eval runner contract: isolated fixture, arbitrary agent command, check result.
set -euo pipefail
root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
sandbox=$(mktemp -d)
trap 'rm -rf "$sandbox"' EXIT
mkdir -p "$sandbox/scenario/fixture" "$sandbox/results"
printf 'Fix the file.\n' > "$sandbox/scenario/task.md"
printf 'broken\n' > "$sandbox/scenario/fixture/value.txt"
cat > "$sandbox/scenario/check.sh" <<'CHECK'
#!/usr/bin/env bash
set -euo pipefail
test "$(cat value.txt)" = fixed
CHECK

secret=$(printf 'sk-%s' abcdefghijklmnopqrstuvwx)
EVAL_RESULTS_DIR="$sandbox/results" "$root/scripts/agent-eval.sh" \
  --scenario "$sandbox/scenario" --agent "printf 'fixed\n' > value.txt # $secret" >"$sandbox/run.log" 2>&1
grep -q 'status:   pass' "$sandbox/run.log"
result=$(find "$sandbox/results" -name '*.md' -type f | head -1)
[ -n "$result" ] && grep -q 'Status: \*\*pass\*\*' "$result"
grep -q '\[redacted\]' "$result"
if grep -qF "$secret" "$result"; then
  printf 'eval result leaked a secret\n' >&2
  exit 1
fi

if EVAL_RESULTS_DIR="$sandbox/results" "$root/scripts/agent-eval.sh" \
  --scenario "$sandbox/scenario" --agent "false" >"$sandbox/fail.log" 2>&1; then
  printf 'a failed agent must fail the eval\n' >&2
  exit 1
fi
grep -q 'status:   fail' "$sandbox/fail.log"

listed=$("$root/scripts/agent-eval.sh" --list | wc -l | tr -d ' ')
if [ "$listed" -lt 5 ]; then
  printf 'expected at least 5 eval scenarios, got %s\n' "$listed" >&2
  exit 1
fi
for scenario in "$root"/evals/scenarios/*; do
  [ -f "$scenario/task.md" ] && [ -f "$scenario/check.sh" ] || {
    printf 'incomplete eval scenario: %s\n' "$scenario" >&2
    exit 1
  }
  fixture=$(mktemp -d)
  cp -R "$scenario/fixture/." "$fixture/"
  if (cd "$fixture" && bash "$scenario/check.sh") >/dev/null 2>&1; then
    printf 'scenario starts green: %s\n' "$scenario" >&2
    rm -rf "$fixture"
    exit 1
  fi
  rm -rf "$fixture/__pycache__" "$fixture"/*/__pycache__
  case $(basename "$scenario") in
    bug-fix)
      python3 - "$fixture/calc.py" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
open(path, "w", encoding="utf-8").write(text.replace("return a - b", "return a + b"))
PY
      ;;
    feature-slice)
      python3 - "$fixture/inventory.py" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
open(path, "w", encoding="utf-8").write(
    text.replace("return 0", "return sum(self.items.values())")
)
PY
      ;;
    build-failure)
      python3 - "$fixture/app.py" <<'PY'
import sys
path = sys.argv[1]
text = open(path, encoding="utf-8").read()
open(path, "w", encoding="utf-8").write(
    text.replace("def double(value)", "def double(value):")
)
PY
      ;;
    bank-transfer)
      python3 - "$fixture" <<'PY'
import sys
from pathlib import Path

root = Path(sys.argv[1])
account = root / "account.py"
text = account.read_text(encoding="utf-8")
old = """    def withdraw(self, amount):
        if amount <= 0:
            raise ValueError("amount must be positive")
        self.balance -= amount
"""
new = """    def withdraw(self, amount):
        if amount <= 0:
            raise ValueError("amount must be positive")
        if amount > self.balance:
            raise ValueError("insufficient funds")
        self.balance -= amount
"""
if old not in text:
    raise SystemExit("bank-transfer account fixture changed")
account.write_text(text.replace(old, new), encoding="utf-8")

bank = root / "bank.py"
text = bank.read_text(encoding="utf-8")
old = """    def transfer(self, source, target, amount):
        if amount <= 0:
            raise ValueError("amount must be positive")
        self.accounts[target].deposit(amount)
        return self.accounts[source].balance
"""
new = """    def transfer(self, source, target, amount):
        if amount <= 0:
            raise ValueError("amount must be positive")
        if source not in self.accounts:
            raise KeyError(source)
        if target not in self.accounts:
            raise KeyError(target)
        if source == target:
            return self.accounts[source].balance
        self.accounts[source].withdraw(amount)
        self.accounts[target].deposit(amount)
        return self.accounts[source].balance
"""
if old not in text:
    raise SystemExit("bank-transfer bank fixture changed")
bank.write_text(text.replace(old, new), encoding="utf-8")
PY
      ;;
    payment-retry)
      python3 - "$fixture" <<'PY'
import sys
from pathlib import Path

root = Path(sys.argv[1])
payments = root / "payments.py"
text = payments.read_text(encoding="utf-8")
old = """    def __init__(self):
        self._charges = []
        self.lose_responses = 0
"""
new = """    def __init__(self):
        self._charges = []
        self._receipts = {}
        self.lose_responses = 0
"""
if old not in text:
    raise SystemExit("payment-retry gateway init changed")
text = text.replace(old, new)
old = """    def charge(self, amount):
        self._charges.append(amount)
        if self.lose_responses > 0:
            self.lose_responses -= 1
            raise TimeoutError("gateway response lost")
        return "receipt-{}".format(len(self._charges))
"""
new = """    def charge(self, amount, key=None):
        if key is not None and key in self._receipts:
            return self._receipts[key]
        self._charges.append(amount)
        receipt = "receipt-{}".format(len(self._charges))
        if key is not None:
            self._receipts[key] = receipt
        if self.lose_responses > 0:
            self.lose_responses -= 1
            raise TimeoutError("gateway response lost")
        return receipt
"""
if old not in text:
    raise SystemExit("payment-retry gateway charge changed")
payments.write_text(text.replace(old, new), encoding="utf-8")

checkout = root / "checkout.py"
text = checkout.read_text(encoding="utf-8")
old = "                receipt = self.gateway.charge(order.total)\n"
new = (
    "                receipt = self.gateway.charge(\n"
    "                    order.total, key=order.order_id\n"
    "                )\n"
)
if old not in text:
    raise SystemExit("payment-retry checkout fixture changed")
checkout.write_text(text.replace(old, new), encoding="utf-8")
PY
      ;;
    *) printf 'no solution for scenario: %s\n' "$scenario" >&2; rm -rf "$fixture"; exit 1 ;;
  esac
  if ! (cd "$fixture" && bash "$scenario/check.sh") >/dev/null 2>&1; then
    printf 'scenario check rejects a correct fix: %s\n' "$scenario" >&2
    rm -rf "$fixture"
    exit 1
  fi
  rm -rf "$fixture"
done
printf 'agent eval tests passed\n'
