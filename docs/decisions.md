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
