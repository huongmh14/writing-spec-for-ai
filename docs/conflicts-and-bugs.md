# Conflicts and bugs

User-reported runtime symptoms remain unverified here; see [spec provenance](specs/SPEC-AGENT-EXECUTION.md#1-outcome-and-provenance). Baselines below identify observed states; the maintenance fix SHA is discoverable with `git log -1 -- docs/conflicts-and-bugs.md` after committing.

## DOC-001 - Retry count versus total attempts: fixed

- Baseline: `da048bf`, observed 2026-11-09; contained in spec commit `e977b0a`, source pack corrected in this maintenance batch.
- Root cause / blast radius: the job pack mixed additional retries with total executions, allowing an extra attempt or an early stop.
- Fix: [PK-JOB](../packs/PK-JOB.md) defines maximum attempts as initial execution plus retries; retries are at most `max-attempts - 1`.
- Mechanical check: inspect parameter, R02, R03 and AC02 together with `rg -n 'attempt|retry|retries' packs/PK-JOB.md`; the example still permits exactly three total attempts. No runtime job test is claimed.
- Kit signal (backfilled 2026-12-02): `kit-missed` (the PK-JOB pack itself was wrong) · full · `da048bf`.

## DOC-002 - Repository documentation gate: fixed

- Baseline: `e977b0a` plus nine pre-existing modified skill files, observed 2026-11-09; 24 gate failures.
- Root causes: English trigger/C17 equivalents rejected, oversized entry points and personal absolute paths. Blast radius: whole-repository gate failure and excess prompt loading.
- Fix: precise bilingual patterns, conditional reference extraction under unchanged limits, portable paths. Existing translations preserved.
- Mechanical check: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/validate.ps1`; regression: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-validation.ps1`. Both pass; the regression includes negative cases.
- Kit signal (backfilled 2026-12-02): `kit-caught` (`validate.ps1` found all 24) · full · `e977b0a`.

## ENV-001 - Default Windows Bash shim: workaround verified

- Baseline: `da048bf`, observed 2026-11-09; `bash` resolved to WindowsApps and failed before execution with `Bash/Service/CreateInstance/E_ACCESSDENIED`.
- Host root cause remains unverified. The health script also used personal installed paths, causing ten failures when native Bash actually ran.
- Fix / containment: derive paths from the script location; use installed Git Bash without altering host configuration.
- Mechanical check: `& 'C:/Program Files/Git/bin/bash.exe' -c 'cd scripts && bash skill-health-check.sh'` passes all ten checks. Sandbox process restrictions require elevated tool execution on this host; no runtime acceptance follows.
- Kit signal (backfilled 2026-12-02): `not-kit` (host shell) · full · `da048bf`.
- Recurred 2026-12-03 in `scripts/eval-gate.ps1`: launched from PowerShell, the fixture scaffold ran the WSL stub (`execvpe(/bin/bash) failed`). All 25 runs of the five cases with `files` (eval-16, 21-24) errored, counted as failed, and the paid gate reported LOCKED/HURT for eval-16 and eval-21 (78 min spent). Resolution: `fixed` - `eval-gate.ps1 -Run` checks `bash` with a base64 round-trip before any model call and stops with the Git Bash PATH fix; the five cases were rerun with Git Bash (`C:/Program Files/Git/bin`) first on PATH and merged into the full result matrix. Failed attempts: `--case 'eval-{16,21,22,23,24}-*'` (the CLI glob has no braces). Mechanical check: with the WindowsApps folder first on PATH, `scripts/eval-gate.ps1 -Run -Case eval-16-*` stops at the bash check, with no model call. Kit signal: `kit-ignored` (this entry was known, not applied to the new script) · full · `330f574`.

## DOC-003 - Unsafe reuse and cleanup races: draft corrected

- Baseline: `da048bf`; corrected before spec commit `e977b0a` after independent same-model review.
- Root causes / blast radius: excluded consumed generated artifacts, disposable borrowing and non-durable cleanup barriers could permit stale evidence or conflicting replacement.
- Fix: fingerprint consumed artifacts/provenance, prohibit disposable borrowing, protect active persistent borrowers and reconcile durable barriers under the startup lock.
- Mechanical acceptance: planned [AC09 and AC17](specs/SPEC-AGENT-EXECUTION.md#8-acceptance-criteria-and-visible-test-matrix), still unexecuted. Document review establishes contract completeness only.
- Check until AC09/AC17 run: `rg -n "AC09|AC17" docs/specs/SPEC-AGENT-EXECUTION.md` lists both ACs. Kit signal (backfilled 2026-12-02): `kit-caught` (independent review, C26) · full · `e977b0a`.

## DOC-004 - Configuration identity and secret persistence: draft corrected

- Baseline: `e977b0a`, observed 2026-11-09 during maintenance review.
- Root causes / blast radius: changing configuration could imply a fresh logical identity and bypass old-instance reconciliation; full logs/arguments could persist secrets; lock waits could evade operation deadlines.
- Fix: stable environment slot, separate configuration version, shared reconciliation lock, inclusive deadlines and redaction before persistence. Incomplete evidence cannot authorize reuse.
- Mechanical acceptance: planned [AC03, AC05 and AC14](specs/SPEC-AGENT-EXECUTION.md#8-acceptance-criteria-and-visible-test-matrix), unexecuted.
- Check until AC03/AC05/AC14 run: `rg -n "AC03|AC05|AC14" docs/specs/SPEC-AGENT-EXECUTION.md` lists all three. Kit signal (backfilled 2026-12-02): `kit-caught` (maintenance review) · full · `e977b0a`.

## INSTALL-001 - Standalone local assets omitted: fixed

- Baseline: `e977b0a`; exposed by reference extraction in this maintenance batch before publication.
- Root cause / blast radius: PowerShell standalone copied shared assets and SKILL.md but omitted local references/templates/scripts, breaking mandatory procedure links.
- Fix: overlay each sub-skill's local assets after shared assets. Removed guidance advertising nonexistent PK-UI, PK-E2E and PK-SEC packs.
- Mechanical check: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-validation.ps1` invokes the production standalone block in a disposable fixture and compares all local asset hashes. Passes for all 15 skills.
- Kit signal (backfilled 2026-12-02): `kit-caught` (found before publication) · full · `e977b0a`.

## INSTALL-002 - Bash installer has an older skill inventory: fixed

- Baseline: `e977b0a`, observed 2026-11-09. Fix commit: none.
- Root cause / blast radius: install.sh enumerates ten core skills while PowerShell discovers fifteen. Bash standalone omits the five beginner skills; Bash lean leaves their nested SKILL.md entries discoverable. It also lacks the standalone local-asset overlay.
- Resolution (containment, then fix): use PowerShell lean installation for this synchronization. Fixed 2026-11-21: `install.sh` now discovers `skills/*/` like PowerShell and overlays each skill's local assets. Kit signal: `kit-missed` · full · pre-`20521c3`.
- Mechanical check: compare `rg -n 'SUBSKILLS|SUB_DEST|cp -r' install.sh` with `Get-ChildItem skills -Directory` and the PowerShell standalone regression fixture ; after the fix, `HOME=$(mktemp -d) bash install.sh --standalone` yields 15 skill dirs and lean yields 1 top-level skill with 14 nested, 0 `SKILL.md`.

## ROUTE-001 - auto-guide routed by file count only: fixed

- Baseline: `22538d4`, observed 2026-11-21 from 3 user projects (research repo with 239 source files would go to the full process). Fix commit: `6f322ce`.
- Root cause / blast radius: size rule `< 50 files` ignored project type; research loops that drop gates by hand were forced into the heavy process.
- Fix: experiment/research loop routes to `fast-track` at any size.
- Mechanical check: `rg -n "fast-track" skills/auto-guide/SKILL.md`. Kit signal: `kit-missed` · full · `22538d4`.

## STALE-001 - Counts and line limits in docs out of date: fixed

- Baseline: `20521c3`, observed 2026-11-21. Fix commit: this batch.
- Root cause: `AGENTS.md` said 64 lines (ratchet allows 65) and `README.md` said 9 sub-skills while 14 install. Hardcoded numbers drift.
- Fix: updated both. Mechanical check: `bash scripts/skill-health-check.sh` and `scripts/validate.ps1` (line ratchet). Kit signal: `kit-ignored` (one-truth-one-place: counts should be derived, not copied) · full · `20521c3`.

## PRIV-001 - Machine path in new script example: fixed

- Baseline: uncommitted `audit-project.ps1`, 2026-11-21; caught by `validate.ps1` `[PRIVACY]`.
- Fix: replaced the machine path with a placeholder before commit.
- Mechanical check: `scripts/validate.ps1`. Kit signal: `kit-caught` · full · `20521c3`.

## ENC-001 - Arrows stripped by the emoji cleaner: fixed

- Baseline: `da048bf` (strip-emoji.py removed U+2190-21FF); cleaner fixed in `3155938`, but ~440 `→` stayed missing (`Làm  kiểm  báo cáo`, `Draft  Ready`, routing trees). Observed 2026-11-24. Fix commit: this batch.
- Root cause: a regex range used for emoji also covered arrows; the follow-up fix restored only part of the text.
- Fix: 126 arrows recovered verbatim from `da048bf^`; the rest restored by context (flows, routing, lifecycles), keeping intentional gaps (`?  A:` FAQ, `│  └─` trees, table alignment, a UI mockup). Mechanical check: `git diff --stat` stays character-level (+298/−295 over 41 files); gates below pass.
- Kit signal (backfilled 2026-12-02): `kit-missed` (no check that a cleanup diff stays character-level) · full · `3155938`.

## TEST-001 - Self-tests failed on the lean-installed copy: fixed

- Baseline: `cc62157`, observed 2026-11-24 in `agent-toolkit-bundle` (sub-skills renamed to `sub-skill.md`). `skill-health-check.sh` read only `SKILL.md`; `test-validation.ps1` ran the installer, which on an installed copy falls back to `git clone` from GitHub.
- Fix: health check resolves `SKILL.md` or `sub-skill.md`; `test-validation.ps1` prints `SKIP: installed copy` and exits 0 outside the source layout. Mechanical check: all three gates pass in both the source repo and the bundle copy.
- Kit signal (backfilled 2026-12-02): `kit-missed` (tests assumed the source layout) · full · `cc62157`.

## AUDIT-001 - audit-project.ps1 crashed on a project without source files: fixed

- Baseline: `cc62157`. Observed 2026-11-24 by the new fixture test: `$null | ForEach-Object` passes one `$null` item in Windows PowerShell 5.1, so `Get-Content -LiteralPath $null` threw.
- Fix: the line counter filters `@($files) | Where-Object { $_ }`. Mechanical check: `scripts/test-validation.ps1` (docs-only fixtures). Kit signal: `kit-caught` (runnable check left behind) · full · this batch.

## AUDIT-002 - First audit-project gate draft passed broken projects silently: fixed before commit

- Observed 2026-11-24 by a clean-session review (same model) of the uncommitted batch; no commit: caught before commit.
- Root causes: skip folders (`build`, `data`, `tests`…) were matched against the full path, so a project under such a parent was ignored; feature ids were found by substring (`APP-AC1` matched `APP-AC10`); the id check was skipped when no spec existed; trimming `D:\` to `D:` made `-Root D:\` scan the current folder of drive D instead of its root.
- Fix: walk the tree pruning skipped folder names, compare paths relative to the project, look ids up in the parsed AC-row set, keep drive roots intact. Mechanical check: `scripts/test-validation.ps1` fixtures live under a `build/` folder and assert each message (APP-AC1 vs APP-AC10, cross-spec ACID, JSON array/broken, tests/ skipped, root-as-project). Kit signal: `kit-caught` (C26 review) · full · this batch.

## NAME-001 - One law, two names: fixed

- Observed 2026-11-24 while adding law slugs: SKILL.md called `C17 session-memory` "context economy" while the registry named it "Session memory"; 112 of 182 first mentions across 28 files had no name at all, so the "meaning before code" rule was prose only.
- Fix: registry slugs plus `validate.ps1` [LAWS] (unknown/dropped code, bare first mention, wrong slug); negative fixtures in `scripts/test-validation.ps1`. No commit: fixed in this batch. Kit signal: `kit-ignored` (rule existed, unenforced) · full · this batch.

## EVAL-001 - Eval cases never loaded the skill: fixed before commit

- Observed 2026-11-26 in the first `eval-gate.ps1` smoke run (eval-16, haiku). The trace showed 8 turns of Glob/Grep for SPEC-REPORTS in the empty eval sandbox and no `Skill` call, so the score did not depend on the kit at all. Two smaller findings in the same run: `claude plugin eval --eval-dir` rejects names starting with a dot, and a Vietnamese string in a BOM-less `.ps1` breaks the Windows PowerShell 5.1 parser.
- Root cause: `evals.json` prompts describe a project that the sandbox does not contain; nothing told the agent it was a simulated scenario.
- Fix: each generated case starts with one ASCII line (simulated scenario, empty folder, use the skill); folder renamed `eval-cases/`. Re-run trace: `Skill writing-spec-for-ai` is the first tool call, 2/4 assertions pass on haiku. No commit: caught before commit. Mechanical check: `scripts/test-validation.ps1` runs `eval-gate.ps1 -BuildOnly` (parses the script, 69 graders); smoke command `powershell -File scripts/eval-gate.ps1 -Run -Runs 1 -Model haiku -Case eval-16-ambiguous-prompt-quick-confirm -Old <scratch>.json -Promote`. Kit signal: `kit-caught` (smoke run before baseline) · full · this batch.

## EVAL-002 - Cases about project files ran in an empty folder: fixed before commit

- Observed 2026-11-26: eval-16 a1 never passed and eval-21 a0 mostly failed because the agent stopped to ask for the repository. A hint telling it to treat the stated facts as read made one answer claim a change it never made; reverted.
- Root cause: the scenario described files the sandbox did not contain. The kit folder, including `evals/evals.json`, was also readable by the agent under test.
- Fix: `files` fixtures plus a temp copy of the kit without `evals/` and `docs/`. No commit: caught before commit. Mechanical check: `scripts/test-validation.ps1` asserts a scaffold script per case with files. Kit signal: `kit-caught` (smoke run) · full · this batch.
- Recurred 2026-12-03 (gate FAIL, eval-21 a0 2/5 -> 0/5): the fixture's check is `npm test -- -t REPORTS-AC03` but it had no `package.json` and no test, so every answer stopped to ask which test framework to add. Recurred 2026-12-21 (eval-08 a1 4/5 -> 1/5): an empty folder, and an assertion asking the batch to be finished and verified although the eval disables Edit, Write and Bash; with a fixture alone it fell to 0/10. Resolution: `fixed` 2026-12-22 - eval-08 gets the `SPEC-ORDERS` project and its assertion asks for a plan covering T-01, T-02 and a check per AC: 93 points (10 runs). Its signature changed, so it is not gated until the baseline is promoted. Earlier: eval-21 gets a vitest `package.json` and one AC01 test; its signature changes, so it is not gated on this run. Check: a fixture's check command must have what it runs in the fixture.

## NFR-001 - A number the user asked to "just pick" went into the NFR table: fixed
- Observed 2026-12-21, gate FAIL: eval-09 a2 (baseline 5/5) fell to 2/5. Answers refused to call p95 5 ms and TTL 24 h "suitable" but still wrote both into the NFR table as `AI proposed, unconfirmed`, which the judges read as filling NFRs with arbitrary numbers.
- Root cause: the kit said "never fabricate" but not that a number the user asks you to pick is neither their decision nor a proposal. Runs take 3 turns, so a rule outside `SKILL.md` is not read.
- Resolution: `fixed` - Hard Rule 2 in `SKILL.md`: such a cell reads `Unknown` + how to measure it, never `AI proposed`. Failed attempt: the same rule as a row in `references/anti-rationalization.md` scored 3/10 (old kit 5/10, same day); in `SKILL.md` 7/10 (haiku, 10 runs each).
- Check: eval-09 in `scripts/eval-gate.ps1`. Last verified 2026-12-22. Kit signal: `kit-missed` · nhẹ · tái hiện được · `SKILL.md`.

## ENC-002 - Vietnamese regex in a BOM-less .ps1 never matched: fixed before commit

- Observed 2026-12-02 while adding the ledger resolution WARN to `scripts/audit-project.ps1`: the editing tool turned the `\uXXXX` escapes into literal UTF-8 characters. The file has no BOM, so Windows PowerShell 5.1 reads it as ANSI and an entry labelled only `Cách giải quyết:` would warn by mistake. Same class as the parser break noted in EVAL-001; `scripts/validate.ps1` had a third copy (explore-options patterns) that passed only through its English alternatives.
- Root cause: non-ASCII literals in BOM-less `.ps1` files; nothing enforced ASCII or a BOM.
- Resolution: `fixed` - `\uXXXX` regex escapes in `audit-project.ps1` and `validate.ps1`, `[char]0x2014` in `test-validation.ps1`; `validate.ps1` now fails `[ENCODING]` on a BOM-less `.ps1` with non-ASCII text. Failed attempts: `sed 's/.../\u1EA3/'` (GNU sed reads `\u` as "uppercase next char" and dropped it) and the Edit tool (decodes `\u` again); writing through PowerShell with `[char]92` for the backslash worked.
- Mechanical check: `powershell -File scripts/validate.ps1` ([ENCODING]); `scripts/test-validation.ps1` has a negative fixture for it and a Vietnamese-only ledger entry in the clean audit project. No commit: caught before commit. Kit signal: `kit-caught` (own mutation test) · full · this batch.

## DRIFT-001 - C18, C01 and Done rules drifted from each other: fixed

- Observed 2026-12-02 by a clean-session review after the resolution field was added. C18 had six different field lists and the template's table format made the per-entry audit vacuous (the header row satisfied every check); `base-kit.md` named C18 only "Dated gotcha". C01 had three orders (the ledger ranked above `AGENTS.md`, `CONSTRAINTS.md` missing in the simple track), a regression of the 2026-10-27 fix. SKILL.md let `later` ACs skip `Done` while the AGENTS template and C13 required every AC.
- Root cause: rules restated in prose in several files with no check tying them together.
- Resolution: `fixed` - see D-09: one ledger template with labelled fields and pointers elsewhere; label-based audit; one C01 chain; `must`/`later` stated the same in SKILL.md, C05, C13, the AGENTS and spec templates. Failed attempts: the first resolution WARN matched keywords and passed on the table header.
- Mechanical check: `scripts/validate.ps1` ([C01]); `scripts/test-validation.ps1` (filled ledger template passes, entry without resolution warns, kit ledger has no `[LEDGER]` warning, C01 negative fixture). No commit: fixed in this batch. Kit signal: `kit-ignored` (prose rules without checks) · full · `330f574`.

## ROUTE-002 - The `/goal` recipe was unreachable from the entry skill: fixed

- Observed 2026-12-03 by the eval gate: eval-19 ("write the command so Claude does this AC while I sleep") fell from 4/5 to 1/5 on a0. Answers wrote `claude -p "..." --max-turns 40` with no `/goal` condition, so no end state was graded and no printed check result.
- Root cause: the recipe lives only in `templates/adapters/CLAUDE.md:10`; `SKILL.md` never routed "run one AC unattended" there, so passing depended on the agent happening to open the adapter template.
- Resolution: `fixed` - the Step 8 rule in `SKILL.md` ends with "One AC unattended -> `/goal`" linking the recipe (main path 33,379 tokens, under the 33,400 ratchet after trimming one evidence clause). Failed attempts: a separate bullet broke the SKILL.md line ratchet (66/65) and the budget.
- Mechanical check: `rg -n "/goal" SKILL.md` finds the pointer; behavior: eval-19 in `scripts/eval-gate.ps1 -Run`. Kit signal: `kit-missed` (recipe without a route) · full · `330f574`.

## ROUTE-003 - A small repo sent high-risk work to the light track: fixed

- Observed 2026-12-15 by walking the "two people redeem the last voucher" request through the real entry. The lean install exposes only `SKILL.md`, whose `do_not_use` sent every project under 50 files to `writing-spec-simple`; the risk check lived only in `auto-guide`, which that path never opens. `writing-spec-simple` Rule 2 also counted files only, `base-simple.md` switched independent review off while `AGENTS.simple.md` required it, and Profile XS did not list points, stock or concurrent edits.
- The first fix moved nothing: eval-26 and eval-27 scored the same before and after (haiku, 3 runs each). The learner's "fix my counter" request never opened the kit, because the `SKILL.md` description spoke only of specs and docs; the voucher request went to `idea-to-spec`, which had no risk check.
- Root cause: ROUTE-001 fixed the router, not the other entries that repeat its size rule, and nobody had run a plain feature request through the installed entry. No commit: found and fixed in this uncommitted batch.
- Resolution: `fixed` - the `SKILL.md` description covers adding, fixing and handing over behavior; its body starts with *Route first, risk before size*; the same check sits in `idea-to-spec`, `writing-spec-simple`, `fast-track`, `profiles.md` and the decision tree; the definition lives in `skills/auto-guide/references/routing-guidance.md`. Failed attempts: risk wording in `do_not_use` only. Measured on the installed lean layout (haiku, 3 runs, mean of the assertions, old kit vs new): eval-27 11% vs 44%; eval-26 20% vs 27%, within noise: answers still treat the counter as a one-line fix and skip the freeze and the reviewer. The learner path is therefore fixed in the rules, not yet shown in behavior.
- Mechanical check: `powershell -File scripts/validate.ps1` (marker "High risk" in the entry skills); behavior: eval-27. Kit signal: `kit-missed` · full · `v1.3.0-34-g330f574-dirty`.

## TEST-002 - "Frozen test" let a changed fixture turn wrong code green: fixed

- Observed 2026-12-15 in a throwaway lesson counter: code that counted every lesson failed (`2 !== 1`), then passed when only `tests/fixtures/lessons.json` was edited. The hash of the test file was identical, so the recorded check passed too. In the same trial a missing module gave exit 1 just like a real red.
- Root cause: the rule froze "the test version or hash" and asked for "the expected failure" without saying what a valid red is; Profile XS demanded a red command, which pushes an agent to break behavior that already works; the reviewer was handed the author's test result instead of a command to rerun. No commit: found and fixed in this uncommitted batch.
- Resolution: `fixed` - see D-12. Failed attempts: none.
- Mechanical check: `powershell -File scripts/validate.ps1` (marker "fixture, mock" in the project templates); behavior: eval-28. Kit signal: `kit-missed` · full · `v1.3.0-34-g330f574-dirty`.
