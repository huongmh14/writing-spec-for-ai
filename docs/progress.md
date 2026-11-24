# Progress

## Current batch

- RUN-ID: IMP-BATCH1-20261124.
- Authorization: user approved the improvement proposal's guesses and asked for batch 1 (IMP-01 machine-readable AC status, IMP-02 project audit gate, IMP-03 enforced vs guideline rules), plus research on making law codes (`C17`…) easier to read. Renaming law codes is out of scope until the user picks an option.
- Earlier in this session (uncommitted): ENC-001 arrow restoration, TEST-001 layout-aware self-tests. No commit or push is authorized yet.

## Verified status

- [x] IMP-01: `templates/docs/features.json` (status `todo|failing|unverified|passing`; agent edits only `status/evidence/updated`); spec template drops its status column when the file exists; AGENTS template lists it as source 2b; `propose-doc-design` adds it on the CI/headless/multi-session signal.
- [x] Clean-session review (same model, `code-reviewer` subagent) found 3 high silent-pass bugs (skip rules matched parent folders; substring id match; no-spec id check skipped) and 14 med/low items; all fixed and each covered by a fixture message in `test-validation.ps1`.
- [x] IMP-02: `scripts/audit-project.ps1` adds ERR checks (FEATURES, ACID, PLACEHOLDER, CMD, PATH), WARN checks (AGENTS-LEN, STALE, ENFORCE, NO-VERIFY), `-Strict` (exit 1 on ERR) and `-Root`. Fixture test in `scripts/test-validation.ps1` proves every ERR code fires and a clean project passes.
- [x] IMP-02 on real projects: `-Root` over the local projects drive went from ~820 ERR (first draft) to 48 after narrowing PATH to executed files and PLACEHOLDER to must-fill slots; remaining ERR include the known stale paths left by a drive reorganisation in the pilot project. `-Strict` on the pilot exits 1 with exactly those 2 errors.
- [x] IMP-03: AGENTS template "never" rules carry `[ép: …]`; `spec-challenger` flags hard rules without a mechanism or emphasised with ALL-CAPS; eval-14 added.
- [x] Gates: `validate.ps1`, `test-validation.ps1`, `skill-health-check.sh` pass.

## Remaining limits and handoff

- Doc copies mirrored into a notes vault are discovered by `-Root` and report missing `scripts/` (copies, not projects). Point `-Root` at project folders or use `-Path`.
- `STALE` uses file mtimes (marked `ponytail:` in the script). ENFORCE warns on every existing project until rules are tagged.
- Next: user chooses a law-code naming option (see session report); batch 2 = IMP-05..07. Previous batch: [progress-archive/2026-11-09-spec-agent-execution.md](progress-archive/2026-11-09-spec-agent-execution.md).
