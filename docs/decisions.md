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

## D-10 - Freeze the learner's example before implementation

2026-12-15. The user chose workflow depth by risk, test-first acceptance and independent review. The learner approves observable examples and receives a replayable check. The route and role handoffs live in [routing guidance](../skills/auto-guide/references/routing-guidance.md#implementing-a-change-in-behavior).

## D-11 - Project evidence stays in the project; the kit reads it live

Date: 2026-12-15. Status: Applied, uncommitted.

- Evidence (real, not demo): a scan of the owner's project folders on 2026-12-15 found 16 bug ledgers with 0 kit signals, no `docs/measure.md`, and 6 `AGENTS.md` files that all say `v1.3.0`, a tag with 34 later commits, so none names an exact kit. `audit-project.ps1` did not count signals, contrary to `references/kit-evidence.md`. Some ledgers are copies or older than the signal field: this shows a missing return path, not 16 refusals.
- Decision: fix. `docs/measure.md` becomes one entry per milestone, written by the agent at handoff, and every track a project receives says so. `audit-project.ps1 -Evidence` reads all projects live. Rejected: a central log (copies go stale, count twice and may carry private data); a dashboard or database (one command is enough).
- The user's trial counts only with a date and their quoted words. Installers stamp `KIT-VERSION` because installed copies have no `.git`.
- Changed: `templates/docs/measure.md`, both `AGENTS` templates, fast-track, routing guidance, `SKILL.md`, `scripts/audit-project.ps1`, both installers.
- Protected by: `scripts/test-kit-evidence.ps1`, `scripts/validate.ps1` markers, eval-29.
- Outcome in a later project: waiting

## D-12 - Risk before size, and a red step that means something

Date: 2026-12-15. Status: Applied, uncommitted. Extends D-10. Cases: ROUTE-003 and TEST-002 in the [ledger](conflicts-and-bugs.md).

- High risk takes the full workflow at any repo size, from every entry point; the list lives in [routing guidance](../skills/auto-guide/references/routing-guidance.md#implementing-a-change-in-behavior). A solo user decides only the business outcome.
- Red counts only on a wrong value. Behavior that is already green is reported, not broken on purpose. The freeze covers fixtures, mocks and test config. The reviewer gets no author explanation and reruns the command.
- Two people acting at once needs overlapping requests on the real database engine; a simulation keeps the AC `[~]`.
- Protected by: eval-26, eval-27, eval-28 and `scripts/validate.ps1` markers.
- Outcome in a later project: waiting

## D-13 - Compare in both directions before and after coding

Date: 2026-12-15. Status: Applied, uncommitted. Source: user asked to add the Analyze and Converge steps. Extends D-12.

- Evidence (real, not demo): the new ID check, run on about 40 local folders, raised 2 warnings and both were true: one project has 3 tests named after ACs that no spec defines; another has an AC marked done that no test names.
- Decision: fix. *Analyze* (section 6 of `skills/plan-tasks`) compares spec, plan and tasks before coding; *Converge* (step 4 of the [routing guidance](../skills/auto-guide/references/routing-guidance.md#implementing-a-change-in-behavior)) compares the code with the spec after it. Both look for missing, extra and different. Extra work is removed or asked about, never written into the spec afterwards.
- Size: one line for a small change; a clean-session reviewer from two tasks up or for high risk. Rejected: two new sub-skills (one section and one step are enough) and a report file per run.
- `audit-project.ps1` warns `[ANALYZE]` and `[CONVERGE]` by AC id. It cannot see whether a test checks the right thing or whether code without an id is extra; the reviewer does that.
- Protected by: `scripts/test-validation.ps1`, `scripts/validate.ps1` markers, eval-30, eval-31.
- Not shown: the old kit also scores 100% on eval-30 and eval-31 (haiku, 3 runs), because they ask for the comparison directly. They only guard against regression; whether agents run both steps unasked waits for a real project.
- Outcome in a later project: waiting

## D-14 - One generated stats file

Date: 2026-12-15. Status: Applied, uncommitted. Source: user asked for a file that shows how effective the kit is and grounds the next change. Amends D-11, which only printed to the screen.

- `audit-project.ps1 -Report <file.md>` rebuilds the file from the projects each time. Project records stay the source, so it cannot drift or count twice. It is not stored in the kit: it names private projects, and an install replaces the kit folder.
- The file keeps two things apart: what judges the kit (user trials, bugs after handoff, signals) and what is only counted (ACs, tests, bug entries). A version is comparable from 3 projects with a user trial, and only when its exact text can be recovered.
- Rejected: an effectiveness score (no record supports a weighting), charts, a history table (the per-version table already shows before and after).
- Real run: 13 projects with ACs or bug entries, 0 records, so no verdict yet. Copies are merged by the `AGENTS.md` title; a fork with another title is still listed separately.
- Protected by: `scripts/test-kit-evidence.ps1`, step 4b.
- Outcome in a later project: waiting

## D-15 - Evidence in ordinary chats, without naming the skill

Date: 2026-12-15. Status: Applied, uncommitted. Source: user works by chatting, drafting a spec and asking for tasks, and does not always call the skill. Extends D-11.

- Evidence (throwaway project, haiku): without a rule, 0/1 chat wrote a record. A rule phrased as advice: 1/2, and no next steps in 3/3 chats. The same rule as a required step with fixed closing lines: record in 8 of 10 chats that fixed code. The next wording fell to 0/5 on haiku although the rule was loaded (likely cause: another shared rule also claims the last lines of the answer), while sonnet and opus kept it 5/5. The final wording says the work is not done before the record and puts its lines after that other rule's: haiku 5/6, sonnet 3/3. When the user reported a failure the first wording left it out; after a change it was recorded in the one case that had an entry. Codex 2/2 with the wording before the last. Small samples on one small bug; OpenCode, Gemini CLI and Antigravity could not be run.
- Decision: the rule lives in the user's shared agent files, outside this repo, because existing projects have an older `AGENTS.md`. The kit templates ask for at most 3 next steps, the first one named, and wait for approval.
- Those trials also showed two reader faults, both fixed: a trial with the quote before the date was not counted, and a product bug blamed on the kit was. A signal that points at a project file is now reported, not counted.
- Rejected: a hook that writes the record (it cannot know what was run or what the user saw).
- Protected by: `scripts/test-kit-evidence.ps1`. The shared files have no automatic check.
- Outcome in a later project: waiting

## D-16 - Nine steps for every important feature, also in ordinary chats

Date: 2026-12-21. Status: Applied, uncommitted. Source: user wants every important feature designed in the nine steps of a spec-driven table (Specify, Clarify, Plan, Checklist, Tasks, Analyze, Test, Implement, Converge). Extends D-12, D-13, D-15.

- Evidence (throwaway projects, haiku, ordinary chat, no skill named): before, 0 of 9 important requests stopped before coding. First wording 8/9, second 6/7, final wording 10/10; small fixes kept the short path in 4/4. Codex, final wording: 2/2 stopped, 1/1 small fix direct. Three full walks with the second wording kept the locked test unchanged from step 7 to the end. With the final wording two walks held at step 7 because the test had not been seen failing (one had no database), so steps 8-9 and the new `So với spec` line are not shown for it. When the user did ask to skip, the quote reached `decisions.md` in 1 of 3 chats. OpenCode and Gemini not run.
- Decision: important = high risk, or two or more tasks, or the user says so. Stops for approval after Specify + Clarify, Plan, Checklist and the failing test. Fixing a bug back to agreed behavior keeps the short path. The rule sits in the user's shared agent files (outside this repo, like D-15), in both `AGENTS` templates and in one paragraph of the [routing guidance](../skills/auto-guide/references/routing-guidance.md#implementing-a-change-in-behavior).
- Wording that trials forced: "just do it" was read as permission to skip, so a skip now needs the user's own words quoted in `docs/decisions.md`; a blind approval of a test that had never run let coding start, so a test not seen failing keeps step 7 open.
- Rejected: a new sub-skill (the steps already exist), a hook that blocks edits (it cannot tell an important feature from a small fix).
- Protected by: `scripts/validate.ps1` markers for the kit files. The shared files have no automatic check.
- Outcome in a later project: waiting

## D-09 - One bug-ledger contract, one source-of-truth order, honest budget

Date: 2026-12-02. Status: Applied (batch IMP-BATCH4-20261202). Source: user asked for the resolution field, then for a review of the kit; the clean-session review (same model) found the C18/C01/Done drift below.

- Bug ledger (`C18 bug-ledger`): one `## ID` entry per bug with labelled fields; the field list lives only in `templates/docs/conflicts-and-bugs.md` and every other file points there. Resolution (`fixed`/`workaround`/`open`) and failed attempts are fields. `audit-project.ps1` matches the labels, not keywords, and the kit audits its own ledger in `test-validation.ps1`. The ledger is read by `rg` on the area being changed, not whole.
- The ledger is not a source of truth: C01 stays `decisions.md` > specs > `CONSTRAINTS.md` > `AGENTS.md` > code everywhere; `validate.ps1` [C01] fails any other chain or a ledger row in the priority table.
- `Done`: the spec's AC table holds only `must` ACs; a `later` AC sits under *Ngoài phạm vi* / Out of scope and does not block. No new column or features.json field.
- Main-path budget now counts `templates/docs/decisions.md` and `glossary.md` (written in step 5a). Ratchet re-based 33,000 → 33,400 for the larger scope; the like-for-like size fell by ~246 tokens. Not taken: moving `lenses.md` / `anti-rationalization.md` behind a conditional pointer (mandatory reads; needs eval evidence first).
