# Progress

## Current batch

- RUN-ID: IMP-BATCH2-20261124.
- Authorization: user chose law-code option B, asked to commit batch 1 (done: `7e95d64`, `82c6eaa` on branch `improve/spec-kit-batches`) and run batch 2 (IMP-05 Profile XS, IMP-06 runnable ACs, IMP-07 token cuts). No push authorized.

## Verified status

- [x] IMP-05: Profile XS in `profiles.md`; SKILL.md rule 1 points to it; survey/propose/surveyor offer `XS/S/M/L`; eval-18.
- [x] IMP-06: spec template matrix has a `Lệnh kiểm` column (moves to `features.json` when present); Claude adapter shows the `/goal` form (evaluator reads output only, ≤ 4,000 chars, turn cap); eval-19.
- [x] IMP-07: dropped the SKILL.md pointer that pulled all of `principles.md` (~8.6k tokens) for a 2-line section; merged the duplicated "When NOT to use" in idea-to-spec; removed emoji residues `(warning)`/`(blocked)`/`[x]` from 20 files; AGENTS template repo map now asks only for what reading the repo does not show (verified Anthropic wording); `CLAUDE.local.md` for personal preferences.
- [x] Option B: 31 law slugs in base-kit section 3; first mentions rewritten in 31 files; `validate.ps1` [LAWS] check; eval-20 (reports use names).
- [x] `validate.ps1` [BUDGET]: main path ~32.6k tokens, ratchet 33,000. Target 20k **not met** (see D-07).
- [x] Clean-session review (same model) found 0 high, 6 med, 5 low; all fixed: budget counts LF-normalised text, LAWS also scans ranges/lists, XS offered in the Gate 1 and AGENTS templates, rule 7 / AGENTS step 2 / Gate 3 rows allow XS, one XS order, plan template points to the AC check, remaining emoji residues removed, adapter teaches least privilege + PR for `/goal` runs.
- [x] Gates: `validate.ps1`, `test-validation.ps1` (negative fixtures for LAWS incl. later-mention slug, list form and registry count, BUDGET, and a lean-layout validate run), `skill-health-check.sh` pass. Main path ~32.6k of 33,000.

## Remaining limits and handoff

- Next: IMP-14 eval runner before deeper token cuts; then batch 3 (IMP-08 routine card, IMP-09 weekly audit, IMP-04 drift checks).
- Batch 1 (IMP-01..03) summary: features.json, audit-project gate, enforced hard rules; see D-06, AUDIT-001/002.
- Previous batch: [progress-archive/2026-11-09-spec-agent-execution.md](progress-archive/2026-11-09-spec-agent-execution.md).
