# Kit Evidence — which part of the kit to keep, fix or drop

## See every project from one place

```powershell
powershell -ExecutionPolicy Bypass -File scripts/audit-project.ps1 -Root <folder holding your projects> -Evidence
powershell -ExecutionPolicy Bypass -File scripts/audit-project.ps1 -Root <folder> -Evidence -Kit v1.3.0-34   # one kit version
```

The command reads each project's `docs/measure.md` live and stores nothing here. Updating an entry changes the next reading instead of adding a row, and a copied project folder counts once (same project code, milestone and handoff date). Every entry prints `file:line` of the original evidence. It looks at `-Root` and 3 levels below.

## One stats file, on request

When the user asks how well the kit works or wants its statistics, write one file and read it back to them:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/audit-project.ps1 -Root <folder> -Report <folder>\kit-stats.md
```

1. Use the folder that holds the user's projects; ask only if it is unknown. Keep the file outside any public repository: it contains project names.
2. Tell the user sections 1 and 3 in plain words. Sections 2 and 3 judge the kit, from `docs/measure.md`. Section 4 only counts acceptance criteria and bugs; it never proves the kit good or bad.
3. Propose a kit change only for a `SỬA NGAY` row, naming its evidence key. With no such row, say there is no basis to change the kit yet and name the one record that is missing.
4. After a change, write the decision below and generate the file again: the row moves to `ĐÃ QUYẾT ĐỊNH`.

The file is rebuilt from the projects each time, so never edit it by hand. The command refuses to overwrite a file it did not create. Folders whose `AGENTS.md` has the same title count as one project.

## What gets written, by whom, when

| Where | Who and when | Content |
|---|---|---|
| Project `docs/measure.md` ([format](../templates/docs/measure.md)) | The agent, at each milestone handoff, at project end, or when the project stops midway | Kit version and track, what was run and seen, what was simulated or not checked, the user's own words, signals `S1`, `S2`… |
| Project `docs/conflicts-and-bugs.md` ([format](../templates/docs/conflicts-and-bugs.md)) | The agent, for each bug, revert or hotfix | Cause, fix, check, kit signal |
| This kit: `docs/decisions.md` or `docs/conflicts-and-bugs.md` | Whoever edits the kit | The decision that answers a signal (below) |

The user writes nothing. They answer one question: *"Which step did you try, what did you see, what is still in the way?"*

## Signals

| Signal | Meaning | What to do |
|---|---|---|
| `kit-missed` | The kit's guidance was absent or wrong and caused the problem or let it through | Fix the kit file it names |
| `kit-ignored` | The rule existed; the agent or human skipped it | Make it a mechanical check, or delete the rule |
| `kit-caught` | A gate, rule or check stopped the problem | Keep; this is the evidence of value |
| `not-kit:product` | A product bug no guidance could have prevented | Fix the product only |
| `not-kit:env` | Broken environment, data or tool | Fix the environment only |

Unsure between `kit-missed` and `not-kit:product`? Ask: would one more sentence or check in the kit have stopped it in this project? If nobody can name that sentence, it is not a kit problem.

## From evidence to a decision

| What the records show | Decision |
|---|---|
| One severe problem that can be reproduced | Act now |
| A minor problem, reproduced in ≥ 2 projects and pointing at the same kit file | Act |
| An impression, or one minor case | Keep as a hypothesis; the command says what is missing (a way to reproduce it, or a second project) |
| `kit-caught` on a rule | Evidence against cutting that rule |
| No record | Unknown. Silence is neither success nor failure |

Compare kit versions only with their counts of projects, confirmed and unconfirmed trials side by side; with fewer than 3 projects per version, report cases, not trends. A version ending in `-dirty` had uncommitted edits, so its exact text cannot be recovered: commit the kit before installing it for real projects. A model's praise of the kit is not evidence.

Write the decision as a `D-xx` in `docs/decisions.md` (or on the bug's entry) with these lines. The command then moves the signal to *decided* and shows the outcome line:

```markdown
- Evidence: `<project>/<milestone>/<signal>`
- Decision: fix | keep | drop | watch, and why
- Changed: <kit file>
- Protected by: <test, validator rule or eval id>
- Outcome in a later project: waiting
```

When a later project uses the changed version, replace `waiting` with `<project>/<milestone>: what happened`. Project codes appear here, so use a neutral code when the project name is private.

Demo entries carry `- **Dữ liệu:** minh hoạ`. They are left out of every count and shown only with `-Demo`.
