# Progress

## 2026-12-15 - Learner workflow and evidence from projects (D-11..D-15; no commit or push, per user)

- [x] Risk before size at every entry, meaningful red, freeze covers test data, reviewer reruns (ROUTE-003, TEST-002). Voucher race: real PostgreSQL, SQL level only.
- [x] `docs/measure.md` per milestone, `audit-project.ps1 -Evidence`, `KIT-VERSION`. Real records: 0.
- [~] Evals 26-29 only (haiku, 3 runs, lean layout, old vs new): 27 up 11 -> 44%, 26 20 -> 27% (noise), 28 100 -> 100%, 29 47 -> 47%.
- [x] Analyze and Converge steps, `[ANALYZE]` / `[CONVERGE]` warnings (D-13). Evals 30, 31: 100% old and new, so guards only.
- [x] Stats file: `-Report` (D-14). Records in ordinary chats (D-15).
- [ ] Full gate (haiku, 31 cases x 5): **FAIL 2026-12-21** (`LOCKED`, `HURT>1`), +2.7 points/eval on the 20 comparable cases, no run errors, $2.27. Open: eval-09 a2 5/5 -> 2/5 (invented NFR numbers kept in the table as "AI proposed, unconfirmed"); eval-08 a1 4/5 -> 1/5 (empty folder, split judge votes: the case needs `files`). The gate does not load the shared rule files, so D-16 in ordinary chats is only covered by the chat trials. `validate.ps1` fails here only on `improvement-proposal.md`.
- [x] Nine steps for important features in the shared rule files and both `AGENTS` templates (D-16): 0/9 -> 10/10 chats stop before coding (haiku). Details: [M1](measure.md).
- [x] eval-09: rule in `SKILL.md` Hard Rule 2, a2 5/10 -> 7/10 (NFR-001). eval-08: project fixture and a plan assertion, 93 points (EVAL-002 recurrence; signature changed, not gated).
- [x] Full gate (haiku, 31 x 5) **PASS 2026-12-22**: +2.1 points/eval on 19 comparable cases (67.6 -> 69.6), no LOCKED, no HURT, no run errors, $2.58; REGRESSED (not blocking) eval-14 a2, eval-15 a1, eval-17 a1, eval-19 a1. eval-09 a2 4/5. Result: `evals/results/candidate-330f574-dirty-2026-12-22.json`.
- [x] Baseline promoted 2026-12-22 with the user's approval: `evals/baseline.json` = the PASS result above (31 cases, incl. the new eval-08), then committed and reinstalled.
- **Resume here:** first real project record; then look at the four non-blocking regressions, starting with eval-14 a2. `README.md` was found emptied in the working tree and restored from HEAD.

## Current batch

- RUN-ID: IMP-BATCH4-20261202 (C18 resolution field, kit review fixes; D-09, DRIFT-001, ENC-002).
- Authorization: user asked for the resolution field, a commit, and a review of the kit, then chose to fix all five review groups (C18, Done/C01, token budget, missing evals, simple track) and to run the eval gate on haiku before committing. Two commits on `improve/spec-kit-batches`: `330f574` (IMP-14/16, previous batch) and this batch. No push authorized.

## Verified status

- [x] C18: ledger template = one `## ID` entry with labelled fields (resolution + status, failed attempts, check, last verified, kit signal); six restated field lists replaced by pointers; base-kit C18 row covers ledger and gotchas.
- [x] `audit-project.ps1` resolution WARN matches the label; `test-validation.ps1` audits the filled template (silent), an entry without resolution (warns) and the kit's own ledger (no `[LEDGER]`; 8 entries backfilled with kit signals).
- [x] C01: one chain in every file; `validate.ps1` [C01] + negative fixture.
- [x] Done: `must` ACs in the table, `later` under Out of scope.
- [x] Budget: main path counts decisions.md + glossary.md, 17 files ~33.4k tokens (ratchet 33,400, was 33,000 without them); AGENTS template doc-authoring clause shortened.
- [x] Simple track: `SPEC-AUTH` / `AUTH-AC01` like its template; C31 instead of C30 for "never guess"; ledger required from the first bug.
- [x] [ENCODING]: BOM-less `.ps1` with non-ASCII fails `validate.ps1` (ENC-002).
- [ ] Eval gate (haiku, 25 evals x 5): **FAIL 2026-12-03** (`HURT>1, gain<=hurt`, -2.5 points/eval, no LOCKED). Full run 07:42-09:00 scored the five `files` cases 0 because `bash` was the WSL stub (ENV-001 recurrence, now a pre-run check); those five were rerun with Git Bash and merged (`evals/results/candidate-330f574-dirty.json`). HURT: eval-19 -33 (a0 4/5 -> 1/5: answers wrote `claude -p ... --max-turns` without `/goal`; the recipe is only in `templates/adapters/CLAUDE.md:10`, unchanged, and SKILL.md does not route "run an AC unattended" to it), eval-21 -20 (a0 2/5 -> 0/5: answers asked about the test framework because the fixture has no `package.json`). Baseline not promoted.

## Remaining limits and handoff

- **Resume here (stop point 2026-12-03 09:25):** gate FAILED (see above); user chose "fix and rerun": SKILL.md Step 8 routes one unattended AC to the `/goal` recipe (ROUTE-002), eval-21 fixture gets `package.json` + a test (EVAL-002 recurrence), self-test ledger isolation fixed; full gate rerun started 2026-12-03 ~11:45 with Git Bash first on PATH. PASS: commit + push as below. Previous handoff, kept for the commands: (1) Keep the machine awake and Claude Code open, with Git Bash first on PATH; run `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/eval-gate.ps1 -Run -Model haiku -Promote -Note "IMP-BATCH4: C18 ledger contract + resolution, C01 one order, must/later Done, budget, eval-22..25"`. If the shell dies, the result matrix is still in `evals/results/candidate-<commit>.json`; re-gate it with `-New <that file> -Promote` (no model calls). (2) PASS: commit batch 4 (files of `git status`, incl. `docs/progress-archive/2026-11-26-imp-batch3.md`), then `git push -u origin improve/spec-kit-batches` (user approved; branch not yet on origin; pushes `7e95d64`..`330f574` too; never `main`). FAIL: fix LOCKED/REGRESSED first, do not commit.

- Review findings not taken: `lenses.md` / `anti-rationalization.md` behind a conditional pointer (mandatory reads, need eval evidence); ledger size cap (rg-only reading makes it unnecessary for now).
- eval-02 and eval-18 still need `files` fixtures; 15 assertions never passed in the 2026-11-26 baseline and cannot gate anything until fixed or retired.
- Then: IMP-07 deeper token cuts (20k target), IMP-08 routine card, IMP-09 weekly audit, IMP-04 drift checks.
- Earlier batches: [IMP-BATCH3](progress-archive/2026-11-26-imp-batch3.md) (D-08, EVAL-001/002), batch 2 (D-07, NAME-001), batch 1 (D-06, AUDIT-001/002), [2026-11-09](progress-archive/2026-11-09-spec-agent-execution.md).
