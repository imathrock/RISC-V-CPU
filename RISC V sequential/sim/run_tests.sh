#!/usr/bin/env bash
# Run riscv-tests against a CPU (Git Bash / WSL, needs iverilog).
#   ./run_tests.sh                  -> your CPU, sources listed in cpu.f
#   ./run_tests.sh ref              -> behavioural reference model (ref.f)
#   ./run_tests.sh cpu add lw beq   -> only tests whose name contains these words
set -uo pipefail
cd "$(dirname "$0")"

cfg=${1:-cpu}; shift || true
iverilog -g2012 -o build/sim_$cfg -c $cfg.f tb_cpu.sv || exit 1

pass=0; fail=0; failed=()
for hex in tests/*.hex; do
    t=$(basename "$hex" .hex)
    if [ $# -gt 0 ]; then
        hit=0; for f in "$@"; do [[ $t == *"$f"* ]] && hit=1; done
        [ $hit = 1 ] || continue
    fi
    out=$(vvp -n build/sim_$cfg +hex=$hex 2>&1 | grep -E "^(PASS|FAIL|TIMEOUT)" || echo "ERROR $t (no result)")
    echo "$out"
    if [[ $out == PASS* ]]; then pass=$((pass + 1)); else fail=$((fail + 1)); failed+=("$t"); fi
done
echo "== $pass passed, $fail failed =="
[ $fail = 0 ] || { echo "failed: ${failed[*]}"; exit 1; }
