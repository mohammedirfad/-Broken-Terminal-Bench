#!/bin/bash
# Run this on YOUR machine, from the parent directory that contains
# log-report/ (the fixed task), after you have installed Docker + the
# `tb` (Harbor) CLI per the setup guide.
#
# It runs the three required checks and saves output to evidence/*.txt
# so you can paste them into the submission form.
set -uo pipefail

mkdir -p evidence

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker is not installed or not on PATH. Install and start Docker, then rerun this script." >&2
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "Docker is installed, but the Docker daemon is not running or is not reachable." >&2
  echo "Start Docker Desktop, wait until it is ready, then rerun this script." >&2
  exit 1
fi

if ! command -v harbor >/dev/null 2>&1; then
  echo "harbor is not installed or not on PATH. Install the Harbor CLI, then rerun this script." >&2
  exit 1
fi

echo "== 1/3: oracle run (expect reward 1) =========================="
harbor run -p log-report -a oracle | tee evidence/oracle_run.log
echo "---- reward.txt ----"
find . -path "*log-report*reward.txt" -exec cat {} \; | tee evidence/oracle_reward.txt
echo "---- ctrf.json ----"
find . -path "*log-report*ctrf.json" -exec cat {} \; | tee evidence/oracle_ctrf.json

echo
echo "== 2/3: nop run (expect reward 0) =============================="
harbor run -p log-report --agent nop | tee evidence/nop_run.log
echo "---- reward.txt ----"
find . -path "*log-report*reward.txt" -exec cat {} \; | tee evidence/nop_reward.txt
echo "---- ctrf.json ----"
find . -path "*log-report*ctrf.json" -exec cat {} \; | tee evidence/nop_ctrf.json

echo
echo "== 3/3: bugged-oracle negative test (expect reward 0) =========="
# Swap in the deliberately-broken solve.py, rerun as an "oracle"-style
# agent against the SAME verifier, then restore the real oracle.
cp log-report/solution/solve.py evidence/solve_REAL_backup.py
cp evidence/solve_BUGGED.py log-report/solution/solve.py

harbor run -p log-report -a oracle | tee evidence/bugged_run.log
echo "---- reward.txt (should be 0) ----"
find . -path "*log-report*reward.txt" -exec cat {} \; | tee evidence/bugged_reward.txt
echo "---- ctrf.json (should show a failing test) ----"
find . -path "*log-report*ctrf.json" -exec cat {} \; | tee evidence/bugged_ctrf.json

# restore the correct oracle so the repo you push is the working one
cp evidence/solve_REAL_backup.py log-report/solution/solve.py
rm evidence/solve_REAL_backup.py

echo
echo "Done. Paste the contents of the evidence/*.txt and evidence/*.json"
echo "files (or the relevant excerpts) into the submission form."
