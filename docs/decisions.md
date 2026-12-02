# Decisions

## D-01 — Use native execution tools before adding safeguards

Date: 2026-11-09. Status: Proposed design; implementation not authorized by this record.

Use native runner caches, process inspection and Compose identity first; add a repository-local guard only for a demonstrated gap. Rationale and rejected alternatives: [execution spec, section 2](specs/SPEC-AGENT-EXECUTION.md#2-approach-and-alternatives).

## D-02 — Separate environment identity, run ownership and evidence validity

Date: 2026-11-09. Status: Proposed design.

A conversation restart must not imply a replacement environment or fresh verification. Resource/evidence contracts and limits: [execution spec, sections 4–6](specs/SPEC-AGENT-EXECUTION.md#4-identity-ownership-and-local-records).

## D-03 — Deliver a spec before runtime changes

Date: 2026-11-09. Status: Confirmed scope.

The initial English spec was committed as `e977b0a`, without runtime implementation or remote publication. The subsequent user request authorizes correcting and optimizing the spec and its repository gates. Local skill synchronization follows the repository's explicit AGENTS.md instruction; runtime implementation remains outside this maintenance batch. See [current progress](progress.md).

## D-04 - Preserve logical environment identity across configuration changes

Date: 2026-11-09. Status: Proposed runtime design.

Configuration and revision identify a version of an environment, not a new logical service slot. Reconcile the existing slot under the same lock before replacement; lock waits consume the operation deadline. Redact secrets before persisting logs or evidence. Contracts: [execution spec, sections 4-7](specs/SPEC-AGENT-EXECUTION.md#4-identity-ownership-and-local-records).

## D-05 - Keep loading limits and move detail behind explicit pointers

Date: 2026-11-09. Status: Applied repository maintenance.

Retain the 65-line entry and 110-line beginner-skill limits. Move reference detail into local assets, keep mandatory procedure pointers hot, and preserve those assets in standalone PowerShell installations. Accept precise English and Vietnamese trigger conditions without accepting generic descriptions. Regression check: `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-validation.ps1`.

## D-06 - AC status lives in docs/features.json when automation needs it

Date: 2026-11-24. Status: Applied (batch IMP-BATCH1-20261124).

Specs keep the AC definition; `docs/features.json` keeps status, `verify_cmd` and evidence, added only on a CI/headless/multi-session signal so small projects keep checkboxes. Agents may change only `status`, `evidence`, `updated` (JSON, following Anthropic's long-running harness guidance). Statuses map to the kit's marks: `passing` = `[x]` (needs evidence), `unverified` = `[~]`. Checked by `scripts/audit-project.ps1 -Strict`.

## D-07 - Profile XS, law slugs and a main-path token ratchet

Date: 2026-11-24. Status: Applied (batch IMP-BATCH2-20261124). User chose option B for law codes.

- Profile XS (profiles.md): small low-risk changes get one approval (proposal + clean-session critique together) and replace Gate 3 with running each AC's check first.
- Law codes stay the stable id; each has a registry slug in base-kit section 3 (Ruff-style code + name). The first mention per file is `Cnn slug`; reports to users use the name in their language. Rejected: renaming codes to slugs only (616 uses, 15 project files would break).
- `validate.ps1` ratchets the main path at 33,000 tokens (measured ~32.6k, chars/3.0). The 20k target needs ~40% cuts of core templates; deferred until an eval runner can show the cuts do not degrade behaviour.

## D-08 - Behaviour edits to the kit pass a GUARD-style regression gate

Date: 2026-11-26. Status: Applied (batch IMP-BATCH3-20261126). Source: GUARD, arXiv 2611.23476 (Google Cloud, 2026), read from the paper, not only the summary post.

- Runner: `claude plugin eval` (already installed), not a new runner. `evals.json` stays the single source; `scripts/eval-gate.ps1` generates the cases into a gitignored `eval-cases/` and deletes them after the run.
- Each assertion is one grader, so results are per assertion, not one score per case. An assertion passes when most runs pass it.
- Gate: an assertion that passed every run of a ≥ 5-run baseline and now fails (LOCKED) blocks; a removed eval (MISSING) blocks; at most 1 eval may drop more than 15 points, and then the mean gain must beat the hurt. These are GUARD's defaults (h_max = 1, delta_noise = 15). Hurt = sum of hurt drops / gated evals is our reading of their Soft-HURT gate.
- Rejected edits go to `evals/rejected-edits.jsonl`; read the last 12 before proposing an edit (GUARD's read-back cap).
- Project rules: gotchas take an `[iff <tool call or literal phrase>]` precondition and the section is capped at 2,500 chars (GUARD's B_W ≈ 2,400–4,200). A right gotcha that misfires is narrowed, not deleted.
- Not taken: M ≥ 2 parallel candidate rule files per round (each costs a full eval run; only worth it for large edits such as IMP-07 cuts); GUARD's automatic rule-proposer loop (the kit is edited by people with an agent, not by an unattended optimiser).
- Eval cases get one ASCII context line ("simulated scenario, empty folder, use the skill"): without it the agent searched the empty sandbox and never loaded the skill (EVAL-001), so the gate would measure nothing.
- Update 2026-11-26: a case may carry `files` in evals.json (`@path` copies a kit file). The gate writes them through `context.scaffold_script` (`--scaffold`, needs Git Bash). Runs use a temp copy of the kit without `evals/` and `docs/`, so the agent cannot read expected answers. The signature now covers prompt and files, not only assertions. LOCKED needs a 5-run baseline.
