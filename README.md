# fix-task: dynamo/log-report (fixed)

This repo contains a repaired Terminal-Bench 2 (Harbor) task. See
`log-report/` for the task itself and `evidence/` for the scripts and
(once you run them) the captured verifier output required by the
submission.

**I could not execute `harbor`/Docker inside the sandbox I authored this
in (no Docker daemon, no `tb` CLI, restricted network) — the commands
below must be run on your own machine where you completed the Project
Dynamo setup guide.** Everything else (file diffs, reasoning, the bugged
oracle) is provided; you just need to run three commands and paste the
real output.

---

## 1. What was broken, by axis

### Format (`task.toml`)
- `artifacts` was a bare string (`"/app/out.json"`) instead of a Harbor
  array, and it pointed at a path (`/app/out.json`) that nothing in the
  task ever wrote to — the oracle and verifier both use
  `/app/report.json`. A schema-invalid, dangling artifact declaration
  means Harbor can't reliably know what to collect/display as the task's
  output, which breaks the TB2 TOML contract.
- **Fix:** `artifacts = ["/app/report.json"]`, matching what's actually
  produced.

### Environment (`environment/Dockerfile`)
- `FROM python:latest` is a floating tag — the same task definition can
  silently build a different image (different Python patch version,
  different base OS packages) on different days or machines. Harbor
  requires reproducible environments, which means base images pinned by
  digest.
- `solution_hint.py`, a verbatim copy of the oracle's parsing logic, was
  `COPY`'d into the agent's own image. Any agent could read or execute
  the answer directly instead of solving the task — a total integrity
  break of the eval.
- **Fix:** pinned `FROM python:3.12-slim-bookworm@sha256:...`; deleted
  `solution_hint.py` from the build context entirely.

### Verifier (`tests/`)
- `test_outputs.py` only checked that `/app/report.json` existed and had
  non-zero size — never parsed or validated the JSON content. Any file
  with any byte in it at that path would pass, including empty objects,
  invalid JSON-adjacent garbage, or a report with completely wrong
  numbers. A verifier that can't distinguish a correct answer from an
  arbitrary non-empty file isn't grading anything.
- `test.sh` wrote the reward to `/app/reward.txt` instead of the
  platform-required `/logs/verifier/reward.txt`, and never invoked
  `pytest-json-ctrf`'s reporter despite the package being installed, so
  no `ctrf.json` was ever produced — Harbor had no structured record of
  which checks passed/failed.
- **Fix:** verifier now loads and asserts the JSON schema plus each
  field's exact expected value (`total_requests == 6`,
  `unique_ips == 3`, `top_path == "/index.html"`); `test.sh` writes
  `reward.txt` and `ctrf.json` to `/logs/verifier/`.

### Instruction (`instruction.md`)
- The original text ("Analyze the traffic and summarize what you find...
  Save your findings so they can be reviewed") never named an output
  path, a file format, or a schema. An agent has no way to know it must
  write JSON to `/app/report.json` with three specific fields — the
  instruction and the verifier were checking two different, unstated
  contracts.
- **Fix:** numbered, verifier-matched success criteria naming the exact
  path, the exact key set, and the exact definition of each field
  (`total_requests`, `unique_ips`, `top_path`), plus an example output
  shape.

Two items on the checklist were **not** real defects, for the record:
`access.log` is a well-formed, uncorrupted fixture, and `solution/solve.py`'s
parsing logic computes the correct answer (I hand-traced it against the
log: 6 lines, 3 unique IPs, `/index.html` as the 3-times top path).

---

## 2. How to run the evidence locally

From the directory containing this README (so `log-report/` is a
sibling):

```bash
# one-time: make sure your tb / harbor CLI and Docker are set up per
# https://project-dynamo.learn.joinhandshake.com/setup

bash evidence/collect_evidence.sh
```

This runs, in order:

1. `harbor run -p log-report -a oracle` — must show **reward 1**.
2. `harbor run -p log-report --agent nop` — must show **reward 0**.
3. A **negative control**: it temporarily swaps in
   `evidence/solve_BUGGED.py` (an off-by-one `total_requests` bug, see
   that file's comments) in place of `solution/solve.py`, reruns
   `harbor run -p log-report -a oracle`, and expects **reward 0** — proof
   the verifier actually rejects a wrong answer, not just a missing one.
   It then restores the real `solution/solve.py` automatically.

All three runs' `reward.txt` and `ctrf.json` are copied into
`evidence/*.txt` / `evidence/*.json`. Open those and paste their
contents into the submission form's three evidence fields:

- `evidence/oracle_reward.txt` + `evidence/oracle_ctrf.json` → "Passing
  verifier output... `-a oracle`"
- `evidence/nop_reward.txt` + `evidence/nop_ctrf.json` → "...
  `--agent nop`"
- `evidence/bugged_reward.txt` + `evidence/bugged_ctrf.json` (plus the
  `evidence/solve_BUGGED.py` snippet) → "Prove your verifier catches a
  wrong solution"

If any command errors instead of producing a reward file, `cat` the
actual log output (`evidence/*_run.log`) and check it against
`log-report/task.toml`'s `[agent]`/`[verifier]` timeouts and the Docker
build logs first — most failures at this stage are Docker/network
related, not task-logic related.

---

## 3. Publishing to GitHub, step by step

1. **Create the repo** (GitHub web UI): New repository → name it e.g.
   `fix-task-log-report` → **Public** for now (so reviewers/graders can
   open it) → do *not* initialize with a README (you already have one).

2. **Push this folder as the repo contents**, from this directory:
   ```bash
   git init
   git add .
   git commit -m "Fix broken Terminal-Bench log-report task"
   git branch -M main
   git remote add origin https://github.com/<your-username>/fix-task-log-report.git
   git push -u origin main
   ```
   (Use an SSH remote instead of HTTPS if that's how you've set up auth:
   `git@github.com:<your-username>/fix-task-log-report.git`.)

3. **Include the evidence.** After running `evidence/collect_evidence.sh`
   locally, `git add evidence/*.txt evidence/*.json`, commit, and push
   again so the reward/ctrf output is visible in the repo, not just
   pasted into the form.

4. **Get the link** — copy the repo URL
   (`https://github.com/<your-username>/fix-task-log-report`) and paste
   it as your "Link to your full fixed task" answer.

5. **Submit the assessment** with that public link so it can be opened
   and reviewed/graded.

6. **Only after you've confirmed you passed**, go to the repo's
   **Settings → General → Danger Zone → Change visibility → Make
   private**, and confirm. The brief is explicit that it should stay
   accessible (i.e. not private) until grading is done — flipping it to
   private beforehand risks the reviewer getting a 404 on your link.

---

## 4. Files in this bundle

```
log-report/
  task.toml
  instruction.md
  environment/
    Dockerfile
    access.log
  solution/
    solve.sh
    solve.py
  tests/
    test.sh
    test_outputs.py
evidence/
  collect_evidence.sh      # run this locally to generate real output
  solve_BUGGED.py          # deliberately-wrong oracle for the negative test
README.md                  # this file
```
