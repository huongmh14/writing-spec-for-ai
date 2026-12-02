# Progress

## Current batch

- RUN-ID: IMP-BATCH3-20261126 (IMP-14 eval runner + IMP-16 GUARD-style regression gate).
- Authorization: user asked to research GUARD (arXiv 2611.23476) and implement it in the kit. No commit or push authorized yet; working tree on `improve/spec-kit-batches` (base `b6e3cf8`).

## Verified status

- [x] IMP-14/16 runner: `scripts/eval-gate.ps1` turns `evals/evals.json` into `claude plugin eval` cases (one LLM grader per assertion), runs them (`--runs 5`, no ablation, report not published), and writes a per-assertion pass-rate matrix.
- [x] IMP-16 gate: LOCKED / MISSING block; REGRESSED, UNSOLVED, FIXED, CHANGED, NEW listed; HURT evals (> 15-point drop) ≤ 1 and gain must beat hurt; `-Promote` accepts as `evals/baseline.json`; rejected edits go to `evals/rejected-edits.jsonl` (deduplicated). See D-08.
- [x] Smoke run (1 case, 1 run, haiku, $0.008): pipeline end to end, trace shows the agent calls `Skill writing-spec-for-ai` in an isolated home and never sees `eval-cases/`. EVAL-001 fixed on the way.
- [x] `[iff]` gotchas: project-skill template, C18 row in base-kit, `audit-project.ps1` WARN GOTCHA-IFF / GOTCHA-LEN (2,500 chars). Audit of D:\ shows 0 new warnings.
- [x] Gates: `test-validation.ps1` (6 gate scenarios, ledger + dedup, under-5-run no-lock, promote, build count per assertion; gotcha fixtures), `validate.ps1`, `skill-health-check.sh` pass. Main path ~32.6k of 33,000.
- [x] Baseline `evals/baseline.json` (2026-11-26, haiku, 21 evals x 5 runs, $1.16): 70 assertions; 32 pass every run, 16 pass >50%, 7 pass <=50% but not never, 15 never; mean 0.66.
- [~] eval-02 and eval-18 still run in an empty folder (same class as EVAL-002): their low scores do not measure the kit. They need `files` fixtures. Other low cases not yet diagnosed.

## Remaining limits and handoff

- Next: every behaviour edit goes through the gate (kit AGENTS.md, Verify). Add fixtures for eval-02/18, then re-record those cases.
- 21 evals is small: one flaky eval is ~5% of the suite; add an eval per new bug-ledger entry.
- Noise measured 2026-11-26 (eval-16, eval-19; same kit, 2 batches x 5 runs): per-assertion pass rate moved up to 0.4, per-eval score up to 13.3 points (Noise = 15); no false LOCKED/HURT. Cost per case-batch: haiku ~$0.036, sonnet ~$0.35. eval-16 a3 asks about a second prompt and cannot be shown in one turn; eval-16 a1 never passes (cause not checked).
- Fixtures (eval-16, eval-21) work on haiku. Open behaviour findings, not harness faults as far as checked: eval-16 a1 answers run 8-13 lines against the 5-line quick confirm; eval-21 a0 usually ends by asking more questions (partly because the run has no write tools).
- Then: IMP-07 deeper token cuts (now measurable), batch 3 (IMP-08 routine card, IMP-09 weekly audit, IMP-04 drift checks).
- Batch 2 (IMP-05..07): Profile XS, runnable AC checks, law slugs, main-path ratchet; see D-07, NAME-001. Batch 1 (IMP-01..03): see D-06, AUDIT-001/002.
- Previous batch: [progress-archive/2026-11-09-spec-agent-execution.md](progress-archive/2026-11-09-spec-agent-execution.md).
