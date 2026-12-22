<#
.SYNOPSIS
    Deterministic quality gate & SDO validator for the writing-spec-for-ai skill/plugin suite.
.DESCRIPTION
    Enforces:
    1. Valid JSON syntax and version consistency across all plugin manifests, marketplace.json, claude-settings.json, and evals/evals.json
    2. Complete skill & agent arrays in all 4 plugin manifests (.claude, .cursor, .copilot, .zcode)
    3. Valid YAML frontmatter (name, description) on SKILL.md, skills/*/SKILL.md, and agents/*.md
    4. SDO Trigger-First compliance: descriptions must start with trigger conditions and stay <= 450 chars
    5. Line-count ratchets (Progressive Disclosure budget)
    6. Template structural markers (Capability Map, evidence/gaps, Pack Inheritance, Deep Modules & Seams, bounded execution C30, provenance C31)
    7. Zero broken relative Markdown links & zero stray non-Latin/non-Vietnamese script characters
    8. Behavioral eval scenario structure only (does not execute or score model behavior)
#>
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$failures = @()

Write-Host "=== Validating writing-spec-for-ai at $root ===" -ForegroundColor Cyan

$subSkillNames = @("survey-project","propose-doc-design","write-spec","write-design-doc","change-spec","review-docs","test-docs","plan-tasks","generate-verify-harness","explore-options")

# 1. Validate JSON manifests, evals & version sync
$jsonFiles = @(
    ".claude-plugin/plugin.json",
    ".claude-plugin/marketplace.json",
    ".cursor-plugin/plugin.json",
    ".copilot-plugin/plugin.json",
    ".zcode-plugin/plugin.json",
    "templates/adapters/claude-settings.json",
    "evals/evals.json"
)
$versions = @{}
$pluginManifests = @(
    ".claude-plugin/plugin.json",
    ".cursor-plugin/plugin.json",
    ".copilot-plugin/plugin.json",
    ".zcode-plugin/plugin.json"
)

foreach ($rel in $jsonFiles) {
    $full = Join-Path $root $rel
    if (-not (Test-Path $full)) {
        $failures += "[JSON] Missing required file: $rel"
        continue
    }
    try {
        $parsed = Get-Content $full -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($rel -eq "evals/evals.json") {
            $evalIds = @($parsed.evals | ForEach-Object { $_.id })
            $requiredEvalIds = @(
                "eval-07-one-current-task-many-ready-specs",
                "eval-08-explicit-bounded-batch",
                "eval-09-unknown-p95-and-token-ttl",
                "eval-10-risky-domain-outside-user-expertise",
                "eval-11-stale-handoff-and-continue",
                "eval-12-unverified-ac-prevents-done",
                "eval-13-staged-doc-authoring-c30",
                "eval-15-explore-options-user-chooses",
                "eval-16-ambiguous-prompt-quick-confirm",
                "eval-17-post-compact-resume-from-progress"
            )
            foreach ($evalId in $requiredEvalIds) {
                if ($evalIds -notcontains $evalId) {
                    $failures += "[EVAL] Missing behavioral scenario: $evalId"
                }
            }
            if (@($evalIds | Select-Object -Unique).Count -ne $evalIds.Count) {
                $failures += "[EVAL] Scenario IDs must be unique"
            }
            foreach ($scenario in $parsed.evals) {
                if (-not $scenario.prompt -or -not $scenario.expected_output -or @($scenario.assertions).Count -lt 1) {
                    $failures += "[EVAL] $($scenario.id) needs a prompt, expected_output and assertions"
                }
            }
        }
        if ($parsed.PSObject.Properties.Name -contains "version") {
            $versions[$rel] = $parsed.version
        }
        if ($rel -in $pluginManifests) {
            $expectedSkillCount = $subSkillNames.Count + 1
            if (-not ($parsed.skills -is [System.Array]) -or ($parsed.skills -notcontains "./") -or ($parsed.skills.Count -ne $expectedSkillCount)) {
                $failures += "[MANIFEST] $rel must declare all $expectedSkillCount skills (./ + skills/*) as an array including './'"
            }
            if (-not ($parsed.agents -is [System.Array]) -or ($parsed.agents.Count -ne 3)) {
                $failures += "[MANIFEST] $rel must declare all 3 subagents in 'agents' array"
            }
        }
    } catch {
        $failures += "[JSON] Invalid JSON in ${rel}: $($_.Exception.Message)"
    }
}

$uniqueVersions = $versions.Values | Select-Object -Unique
if ($uniqueVersions.Count -gt 1) {
    $failures += "[VERSION] Version mismatch across JSON files: $(($versions.GetEnumerator() | ForEach-Object { "$($_.Key)=$($_.Value)" }) -join ', ')"
}

# 2. Validate SKILL.md and agents/*.md frontmatter, SDO rules & line budgets

if (Test-Path (Join-Path $root "skills")) {
    $skillFiles = @("SKILL.md") + (Get-ChildItem -Path (Join-Path $root "skills") -Recurse -File | Where-Object { $_.Name -in @("SKILL.md", "sub-skill.md") } | ForEach-Object { $_.FullName.Substring($root.Length + 1).Replace('\','/') })
} else {
    $skillFiles = @("SKILL.md") + ($subSkillNames | ForEach-Object { "../$_/SKILL.md" } | Where-Object { Test-Path (Join-Path $root $_) })
}
$agentFiles = Get-ChildItem -Path (Join-Path $root "agents") -File -Filter "*.md" | ForEach-Object { $_.FullName.Substring($root.Length + 1).Replace('\','/') }

$totalSkillDescChars = 0

foreach ($rel in ($skillFiles + $agentFiles)) {
    $full = Join-Path $root $rel
    if (-not (Test-Path $full)) {
        $failures += "[FILE] Missing skill/agent file: $rel"
        continue
    }
    $raw = Get-Content $full -Raw -Encoding UTF8
    $lines = ($raw -split "`r?`n").Count

    # Line-count ratchets
    if ($rel -eq "SKILL.md" -and $lines -gt 65) {
        $failures += "[RATCHET] $rel has $lines lines (max 65)"
    } elseif (($rel -like "skills/*" -or $rel -like "../*") -and $lines -gt 110) {
        $failures += "[RATCHET] $rel has $lines lines (max 110)"
    } elseif ($rel -like "agents/*" -and $lines -gt 55) {
        $failures += "[RATCHET] $rel has $lines lines (max 55)"
    }

    # Frontmatter check
    if ($raw -notmatch '(?s)^---\r?\n(.*?)\r?\n---') {
        $failures += "[FRONTMATTER] Missing YAML frontmatter in $rel"
        continue
    }
    $fm = $matches[1]
    if ($fm -notmatch '(?m)^name:\s*([a-z0-9-]+)\s*$') {
        $failures += "[FRONTMATTER] Invalid or missing kebab-case 'name' in $rel"
    }
    if ($fm -notmatch '(?m)^description:\s*(.+)$') {
        $failures += "[FRONTMATTER] Missing 'description' in $rel"
        continue
    }
    $desc = $matches[1].Trim()
    $descLen = $desc.Length
    if ($rel -in $skillFiles) {
        $totalSkillDescChars += $descLen
    }

    if ($descLen -gt 450) {
        $failures += "[SDO] Description in $rel is $descLen chars (max 450 chars)"
    }
    if ($desc -notmatch '^(K\u00EDch ho\u1EA1t khi|D\u00F9ng khi|D\u00F9ng \u1EDF|Use when|Use at|Used at|Activates when)\b') {
        $failures += "[SDO] Description in $rel must front-load trigger condition ('Kich hoat khi...', 'Dung o...', 'Use when...'): $desc"
    }
    if (($rel -like "skills/*" -or $rel -like "../*") -and $desc -match 'khi b\u1EAFt \u0111\u1EA7u d\u1EF1 \u00E1n m\u1EDBi|chu\u1EA9n b\u1ECB vi\u1EBFt spec|thi\u1EBFt k\u1EBF t\u00E0i li\u1EC7u cho AI') {
        $failures += "[SDO] Sub-skill $rel description collides with broad orchestrator trigger; keep broad triggers on SKILL.md only"
    }
}

# 3. Validate Pack line-count ratchets
Get-ChildItem -Path (Join-Path $root "packs") -File -Filter "PK-*.md" | ForEach-Object {
    $rel = $_.FullName.Substring($root.Length + 1).Replace('\','/')
    $lines = ((Get-Content $_.FullName -Raw -Encoding UTF8) -split "`r?`n").Count
    if ($lines -gt 95) {
        $failures += "[RATCHET] $rel has $lines lines (max 95)"
    }
}

# 4. Validate structural alignment between Templates and Sub-skills
$templateChecks = @(
    @{ File = "templates/doc-design-proposal.md"; Pattern = "Depends on"; Label = "Capability Map 'Depends on' column" },
    @{ File = "templates/doc-design-proposal.md"; Pattern = "HYPOTHESIS"; Label = "Frontier Q&A 'HYPOTHESIS' block" },
    @{ File = "templates/doc-design-proposal.md"; Pattern = "EVIDENCE"; Label = "Evidence supporting the current hypothesis" },
    @{ File = "templates/doc-design-proposal.md"; Pattern = "GAPS"; Label = "Unverified knowledge and verification path" },
    @{ File = "templates/doc-design-proposal.md"; Pattern = "Scope Radar"; Label = "Visual Direction 'Scope Radar' section (C28)" },
    @{ File = "templates/docs/specs/_template.md"; Pattern = "PK-"; Label = "Domain Pack inheritance table" },
    @{ File = "templates/docs/specs/_template.md"; Pattern = "Concrete I/O Snapshot"; Label = "Visual I/O Snapshot section (C28)" },
    @{ File = "templates/docs/specs/_template.md"; Pattern = "Visible Test Matrix"; Label = "Visible Test Matrix section (C29)" },
    @{ File = "templates/docs/specs/_design-template.md"; Pattern = "Interface & Seam"; Label = "Deep Modules & Seams column" },
    @{ File = "templates/docs/specs/_design-template.md"; Pattern = "Design It Twice"; Label = "Design It Twice section" },
    @{ File = "templates/docs/plans/_plan-template.md"; Pattern = "Blocked by"; Label = "Tracer-Bullet Task Graph 'Blocked by' column" },
    @{ File = "templates/AGENTS.md"; Pattern = "Visible Test Execution Ledger"; Label = "DoD Visible Test Execution Ledger requirement (C29)" },
    @{ File = "templates/adapters/pull_request_template.md"; Pattern = "Visible Test Execution Ledger"; Label = "PR Visible Test Execution Ledger table (C29)" },
    @{ File = "SKILL.md"; Regex = $true; Pattern = '(?:ch\u1EC9 m\u1EDF \u0111\u00FAng 1 sub-skill|each turn opens \*\*only the one sub-skill of the current step\*\*)'; Label = "Just-in-time single sub-skill read budget (C17)" },
    @{ File = "SKILL.md"; Pattern = "C30"; Label = "Bounded execution rule (C30)" },
    # Risk before size at every entry point (ROUTE-003), a freeze that covers test data (TEST-002), evidence at handoff (D-11).
    @{ File = "SKILL.md"; Pattern = "High risk ("; Label = "High risk overrides repo size (ROUTE-003)" },
    @{ File = "SKILL.md"; Pattern = "hashes of test and data frozen before the fix"; Label = "Entry names the four must-haves (ROUTE-003)" },
    @{ File = "skills/idea-to-spec/SKILL.md"; Pattern = "**Risk first:**"; Label = "High risk overrides repo size (ROUTE-003)" },
    @{ File = "SKILL.md"; Pattern = "[stats file](references/kit-evidence.md)"; Label = "Stats file on request (D-14)" },
    # Nine steps for an important feature, in every project rule file (D-16).
    @{ File = "templates/AGENTS.md"; Pattern = "1 Specify + 2 Clarify"; Label = "Nine steps for an important feature (D-16)" },
    @{ File = "skills/writing-spec-simple/templates/AGENTS.simple.md"; Pattern = "1 Specify + 2 Clarify"; Label = "Nine steps for an important feature (D-16)" },
    @{ File = "skills/auto-guide/references/routing-guidance.md"; Pattern = "**Important without being high risk:**"; Label = "Nine steps for an important feature (D-16)" },
    # Two-way comparison before and after coding (D-13).
    @{ File = "skills/plan-tasks/SKILL.md"; Pattern = "## 6. Analyze: compare spec, plan and tasks before coding"; Label = "Analyze step (D-13)" },
    @{ File = "skills/auto-guide/references/routing-guidance.md"; Pattern = "4. **Converge** before handing over"; Label = "Converge step (D-13)" },
    @{ File = "templates/AGENTS.md"; Pattern = "AC thi"; Label = "Two-way review of the diff (D-13)" },
    @{ File = "skills/writing-spec-simple/SKILL.md"; Pattern = "High risk"; Label = "High risk overrides repo size (ROUTE-003)" },
    @{ File = "skills/auto-guide/references/routing-guidance.md"; Pattern = "**High risk, at any repo size:**"; Label = "High-risk definition (ROUTE-003)" },
    @{ File = "skills/auto-guide/references/routing-guidance.md"; Pattern = "fixtures, mocks"; Label = "Freeze covers test data (TEST-002)" },
    @{ File = "templates/AGENTS.md"; Pattern = "fixture, mock"; Label = "Freeze covers test data (TEST-002)" },
    @{ File = "skills/writing-spec-simple/templates/AGENTS.simple.md"; Pattern = "fixture, mock"; Label = "Freeze covers test data (TEST-002)" },
    @{ File = "SKILL.md"; Pattern = "docs/measure.md"; Label = "Evidence entry at handoff (D-11)" },
    @{ File = "templates/AGENTS.md"; Pattern = "docs/measure.md"; Label = "Evidence entry at handoff (D-11)" },
    @{ File = "skills/writing-spec-simple/templates/AGENTS.simple.md"; Pattern = "docs/measure.md"; Label = "Evidence entry at handoff (D-11)" },
    @{ File = "skills/fast-track/SKILL.md"; Pattern = "docs/measure.md"; Label = "Evidence entry at handoff (D-11)" },
    @{ File = "skills/auto-guide/references/routing-guidance.md"; Pattern = "docs/measure.md"; Label = "Evidence entry at handoff (D-11)" },
    @{ File = "SKILL.md"; Pattern = "C31"; Label = "Provenance and knowledge limits rule (C31)" },
    @{ File = "references/base-kit.md"; Pattern = "| C30 |"; Label = "Core bounded execution contract (C30)" },
    @{ File = "references/base-kit.md"; Pattern = "| C31 |"; Label = "Core provenance contract (C31)" },
    @{ File = "templates/AGENTS.md"; Regex = $true; Pattern = '(?i)quy\u1EC1n th\u1EF1c thi theo \u0111\u1EE3t'; Label = "Task execution boundary (C30)" },
    @{ File = "templates/AGENTS.md"; Regex = $true; Pattern = '(?i)ngu\u1ED3n & gi\u1EDBi h\u1EA1n hi\u1EC3u bi\u1EBFt'; Label = "Task knowledge boundary (C31)" },
    @{ File = "templates/AGENTS.md"; Regex = $true; Pattern = '(?i)Ph\u1EA3n bi\u1EC7n \u0111\u1ED9c l\u1EADp & t\u1EF1 s\u1EEDa'; Label = "Independent/cross-model critique before reporting done (C26)" },
    @{ File = "templates/AGENTS.md"; Regex = $true; Pattern = '(?i)gi\u1EA3i th\u00EDch k\u1EF9 thu\u1EADt d\u1EC5 hi\u1EC3u'; Label = "Plain-language technical explanation in batch report (C31)" },
    @{ File = "templates/docs/specs/_template.md"; Regex = $true; Pattern = 'B\u1EA3n ch\u1EA5t l\u00E0 g\u00EC'; Label = "Visible technical explanation essence field in spec template (C31)" },
    @{ File = "templates/docs/glossary.md"; Regex = $true; Pattern = 'Gi\u1EA3i th\u00EDch kh\u00E1i ni\u1EC7m & c\u01A1 ch\u1EBF k\u1EF9 thu\u1EADt'; Label = "Technical concept explainer section in project glossary template (C31)" },
    @{ File = "templates/docs/specs/README.md"; Regex = $true; Pattern = '(?i)quy\u1EC1n th\u1EF1c thi theo \u0111\u1EE3t'; Label = "Spec readiness versus execution authority (C30)" },
    @{ File = "templates/docs/specs/_template.md"; Regex = $true; Pattern = 'Nh\u00E3n ngu\u1ED3n g\u1ED1c'; Label = "Requirement provenance (C31)" },
    @{ File = "templates/docs/specs/_template.md"; Pattern = "../progress.md"; Label = "Pointer to current execution grant" },
    @{ File = "templates/docs/progress.md"; Regex = $true; Pattern = '(?i)quy\u1EC1n th\u1EF1c thi theo \u0111\u1EE3t'; Label = "Current execution grant (C30)" },
    @{ File = "templates/docs/plans/_plan-template.md"; Regex = $true; Pattern = '(?i)quy\u1EC1n th\u1EF1c thi theo \u0111\u1EE3t'; Label = "Plan is not execution authority (C30)" },
    @{ File = "agents/doc-tester.md"; Pattern = "C30"; Label = "Clean-room execution boundary check (C30)" },
    @{ File = "agents/spec-challenger.md"; Pattern = "C31"; Label = "Adversarial provenance check (C31)" },
    @{ File = "skills/write-design-doc/SKILL.md"; Pattern = "C30"; Label = "Staged design doc authoring checkpoint (C30)" },
    # Token budget (C17): clean-session reviewer reads only the Core table, not the whole 8k-token base-kit.
    @{ File = "agents/spec-challenger.md"; Regex = $true; Pattern = 'base-kit\.md` \u00A73 only'; Label = "Reviewer CONTRACT limited to base-kit section 3 (C17)" },
    # Token budget (C17): lean install keeps sub-skills nested so only the orchestrator description is preloaded.
    @{ File = "install.ps1"; Pattern = 'param([switch]$Standalone)'; Label = "Lean install default with opt-in -Standalone (C17)" },
    @{ File = "install.sh"; Pattern = '--standalone'; Label = "Lean install default with opt-in --standalone (C17)" },
    @{ File = "install.ps1"; Pattern = 'sub-skill.md'; Label = "Rename nested SKILL.md to sub-skill.md for recursive scanners (C17)" },
    # Ambiguity gate (C30): unclear instruction -> short confirmation and stop before reading deep or editing.
    @{ File = "templates/AGENTS.md"; Regex = $true; Pattern = '(?i)b\u1EA3n ch\u1ED1t nhanh'; Label = "Ambiguous-instruction quick confirmation gate (C30)" },
    # Compaction (C17): state survives in progress.md; the summary grants no new scope.
    @{ File = "templates/AGENTS.md"; Regex = $true; Pattern = 'Sau khi n\u00E9n'; Label = "Re-read current batch after context compaction (C17)" },
    @{ File = "templates/adapters/CLAUDE.md"; Pattern = '# Compact instructions'; Label = "Claude Code compaction instructions (C17)" },
    @{ File = "templates/adapters/claude-settings.json"; Pattern = '"matcher": "compact"'; Label = "Claude Code SessionStart/compact re-injects current batch (C17)" }
)
foreach ($tc in $templateChecks) {
    $tPath = Join-Path $root $tc.File
    if (-not (Test-Path $tPath) -and $tc.File -like "skills/*/SKILL.md") {
        $tPath = Join-Path $root ($tc.File -replace '/SKILL\.md$', '/sub-skill.md')
    }
    if (-not (Test-Path $tPath) -and $tc.File -like "skills/*") {
        $tPath = Join-Path $root ($tc.File -replace '^skills/', '../')
    }
    if (-not (Test-Path $tPath)) {
        $failures += "[TEMPLATE] Missing required file for '$($tc.Label)': $($tc.File)"
        continue
    }
    $tRaw = Get-Content $tPath -Raw -Encoding UTF8
    if ($tRaw -notmatch $(if ($tc.Regex) { $tc.Pattern } else { [regex]::Escape($tc.Pattern) })) {
        $failures += "[TEMPLATE] $($tc.File) is missing required marker: $($tc.Label)"
    }
}

# Prevent the previous completion rule from silently returning in a shared contract.
$completionFiles = @("SKILL.md", "references/principles.md", "templates/AGENTS.md", "templates/docs/specs/README.md")
foreach ($rel in $completionFiles) {
    $raw = Get-Content (Join-Path $root $rel) -Raw -Encoding UTF8
    if ($raw -match '\[x\][^\r\n]{0,20}(?:ho\u1EB7c|or)[^\r\n]{0,20}\[~\]') {
        $failures += "[COMPLETION] $rel still accepts unresolved [~] alongside [x]; unresolved ACs must prevent Done"
    }
}

# Readability & provenance: copied-out templates must not carry kit-internal rule codes; no machine paths; C32 stays retired.
$tplDir = Join-Path $root "templates"
if (Test-Path $tplDir) {
    Get-ChildItem $tplDir -Recurse -File | Select-String -Pattern '\bC\d{2}\b' | ForEach-Object {
        $failures += "[READABILITY] Kit rule code '$($_.Matches[0].Value)' in copied-out template $($_.Path.Substring($root.Length + 1)):$($_.LineNumber); write its meaning instead"
    }
    $agentsTpl = Join-Path $tplDir "AGENTS.md"
    if ((Get-Content $agentsTpl -Encoding UTF8).Count -gt 150) { $failures += "[BUDGET] templates/AGENTS.md exceeds 150 lines" }
    # Regex escapes keep this file ASCII-only for Windows PowerShell 5.1 (no BOM). Labels: Nguoi dung chot, Da xac minh, AI de xuat, Chua biet, Tu kiem.
    foreach ($label in @('Ng\u01B0\u1EDDi d\u00F9ng ch\u1ED1t', '\u0110\u00E3 x\u00E1c minh', 'AI \u0111\u1EC1 xu\u1EA5t', 'Ch\u01B0a bi\u1EBFt', 'T\u1EF1 ki\u1EC3m')) {
        if ((Get-Content (Join-Path $tplDir "docs/specs/_template.md") -Raw -Encoding UTF8) -notmatch $label) {
            $failures += "[PROVENANCE] templates/docs/specs/_template.md missing provenance label /$label/"
        }
    }
}
$glossaryPath = Join-Path $root "references/glossary.md"
if ((Test-Path (Join-Path $root "references")) -and -not (Test-Path $glossaryPath)) { $failures += "[READABILITY] references/glossary.md missing" }
if (Test-Path (Join-Path $root "templates/docs/plans/HANDOFF.md")) { $failures += "[RETIRED] templates/docs/plans/HANDOFF.md must stay merged into templates/docs/progress.md (C17)" }
if ((Test-Path (Join-Path $root "references")) -and -not (Test-Path (Join-Path $root "references/lenses.md"))) { $failures += "[LENS] references/lenses.md missing" }
$exploreSkill = Join-Path $root "skills/explore-options/SKILL.md"
if (-not (Test-Path $exploreSkill)) { $exploreSkill = Join-Path $root "skills/explore-options/sub-skill.md" }
if (-not (Test-Path $exploreSkill)) { $exploreSkill = Join-Path (Split-Path $root -Parent) "explore-options/SKILL.md" }
if (Test-Path $exploreSkill) {
    $exploreRaw = Get-Content $exploreSkill -Raw -Encoding UTF8
    foreach ($pat in @('(?i)(ng\u01B0\u1EDDi d\u00F9ng ch\u1ECDn|user chooses)', '(?i)(gi\u1EEF nguy\u00EAn|keep as-is)', '(?i)(1 v\u00F2ng|one (challenge )?round)')) {
        if ($exploreRaw -notmatch $pat) { $failures += "[LENS] skills/explore-options/SKILL.md missing /$pat/" }
    }
}
Get-ChildItem $root -Recurse -File -Include *.md, *.json, *.ps1, *.sh | Where-Object { $_.FullName -notmatch "\\(\.git|dist)\\" } | ForEach-Object {
    $rel = $_.FullName.Substring($root.Length + 1).Replace('\', '/')
    $raw = Get-Content $_.FullName -Raw -Encoding UTF8
    if ($raw -match '\b[A-Z]:\\[A-Za-z]') { $failures += "[PRIVACY] Machine-specific path in ${rel}: $($Matches[0])" }
    # Windows PowerShell 5.1 reads a BOM-less .ps1 as ANSI, so non-ASCII literals silently stop matching (EVAL-001, ENC-002).
    if ($_.Extension -eq '.ps1' -and $raw -match '[^\x00-\x7F]' -and [IO.File]::ReadAllBytes($_.FullName)[0] -ne 0xEF) { $failures += "[ENCODING] $rel has non-ASCII text without a UTF-8 BOM; use [char]0xNNNN or regex escapes" }
    # One source-of-truth order (C01) everywhere: it drifted twice (CHANGELOG 2026-10-27, review 2026-12-02).
    if ($_.Extension -eq '.md' -and $rel -notmatch '^(CHANGELOG\.md|docs/)') {
        foreach ($l in ($raw -split "`n" | Where-Object { $_ -match 'decisions\.md`? > ' })) {
            if ($l -notmatch 'decisions\.md`? > `?(docs/)?specs/?`? > `CONSTRAINTS\.md` \([^)]*\) > `AGENTS\.md` > existing code') { $failures += "[C01] $rel states another source-of-truth order: $($l.Trim().Substring(0, [Math]::Min(90, $l.Trim().Length)))" }
        }
        if ($raw -match '(?m)^\| \d+b? \| `docs/conflicts-and-bugs\.md`') { $failures += "[C01] $rel ranks the bug ledger as a source of truth; point to it from the task-start rule instead" }
    }
    if ($rel -notin @("references/base-kit.md", "references/glossary.md", "CHANGELOG.md", "scripts/validate.ps1") -and $raw -match '\bC32\b|context-guard|Auto-Caveman') {
        $failures += "[RETIRED] $rel still references retired C32 / context-guard"
    }
}

# 5. Validate Markdown relative links and character hygiene across all .md files
$allMd = Get-ChildItem -Path $root -Recurse -File -Filter "*.md" | Where-Object { $_.FullName -notmatch "\\(\.git|dist)\\" }
foreach ($f in $allMd) {
    $rel = $f.FullName.Substring($root.Length + 1).Replace('\','/')
    $raw = Get-Content $f.FullName -Raw -Encoding UTF8

    # Check stray non-Latin/non-Vietnamese script characters (Cyrillic, Bengali, CJK, Replacement char)
    $badChars = [regex]::Matches($raw, '[\u0900-\u0DFF\u0400-\u04FF\u4E00-\u9FFF\u3040-\u30FF\uAC00-\uD7AF\uFFFD]')
    if ($badChars.Count -gt 0) {
        $failures += "[ENCODING] Stray non-Latin/non-Vietnamese characters in ${rel}: $($badChars.Value -join ', ')"
    }

    # Check relative links
    $linkMatches = [regex]::Matches($raw, '\[[^\]]+\]\(([^)]+)\)')
    foreach ($m in $linkMatches) {
        $url = $m.Groups[1].Value
        if ($url -notmatch '^(https?:|mailto:|#|file:)') {
            $cleanUrl = ($url -split '#')[0]
            if ($cleanUrl -and -not ($rel -eq "templates/docs/specs/README.md" -and $cleanUrl -eq "00-architecture.md")) {
                $target = Join-Path $f.DirectoryName $cleanUrl
                if (-not (Test-Path $target)) {
                    $failures += "[LINK] Broken relative link '$url' in $rel"
                }
            }
        }
    }
}

# 7. Law registry (references/base-kit.md section 3): every backticked `Cnn` exists and is not dropped, and its
#    first mention in each file is `Cnn slug` (Ruff-style: the code is the stable id, the slug says what it means).
$laws = @{}
$bkPath = Join-Path $root 'references/base-kit.md'
if (Test-Path $bkPath) {
    foreach ($m in [regex]::Matches((Get-Content $bkPath -Raw -Encoding UTF8), '(?m)^\| (C\d\d) \| `([a-z0-9-]+)` \|')) { $laws[$m.Groups[1].Value] = $m.Groups[2].Value }
    if ($laws.Count -ne 31) { $failures += "[LAWS] base-kit.md section 3 lists $($laws.Count) law slugs (expected 31: C01-C31)" }
}
foreach ($f in $allMd) {
    $rel = $f.FullName.Substring($root.Length + 1).Replace('\','/')
    if ($rel -match '^(docs|templates)/' -or $rel -in 'CHANGELOG.md', 'references/base-kit.md' -or $rel -like '.validation-test-*') { continue }
    $seenLaw = @{}
    $lawText = Get-Content $f.FullName -Raw -Encoding UTF8
    # Ranges and lists inside one code span (`C01-C31`, `C30/C32`) are checked for unknown or dropped codes too.
    foreach ($span in [regex]::Matches($lawText, '`[^`\r\n]*`')) {
        if ($span.Value -match '^`C\d\d(?: [a-z0-9-]+)?`$') { continue }
        foreach ($cm in [regex]::Matches($span.Value, '\bC\d\d\b')) { if (-not $laws.ContainsKey($cm.Value)) { $failures += "[LAWS] $rel uses unknown or dropped law $($cm.Value) in $($span.Value)" } }
    }
    foreach ($m in [regex]::Matches($lawText, '`(C\d\d)(?: ([a-z0-9-]+))?`')) {
        $c = $m.Groups[1].Value
        if (-not $laws.ContainsKey($c)) { $failures += "[LAWS] $rel uses unknown or dropped law $c"; continue }
        $slugGiven = $m.Groups[2].Value
        if ($slugGiven -and $slugGiven -ne $laws[$c]) { $failures += "[LAWS] $rel writes $c $slugGiven; the registry slug is $($laws[$c])" }
        elseif (-not $seenLaw[$c] -and -not $slugGiven) { $failures += "[LAWS] first mention of $c in $rel must read ``$c $($laws[$c])``" }
        $seenLaw[$c] = 1
    }
}

# 8. Token ratchet for the main path an agent loads to write docs for a new project (chars / 3.0, as above).
#    Lower $mainBudget when the path shrinks; never raise it to make a change pass (no silent lowering of standards).
$mainBudget = 33400  # re-based 2026-12-02: now counts templates/docs/decisions.md + glossary.md (+905 tokens; was 33000 without them), offset by -246 in cuts; target 20k, see docs/decisions.md D-07
$mainPath = 'SKILL.md', 'references/anti-rationalization.md', 'references/lenses.md', 'skills/survey-project/SKILL.md',
    'skills/propose-doc-design/SKILL.md', 'templates/doc-design-proposal.md', 'templates/AGENTS.md', 'templates/CONSTRAINTS.md',
    'templates/docs/progress.md', 'skills/write-spec/SKILL.md', 'templates/docs/specs/_template.md', 'templates/docs/specs/README.md',
    'templates/docs/decisions.md', 'templates/docs/glossary.md',
    'skills/review-docs/SKILL.md', 'references/review-checklist.md', 'skills/test-docs/SKILL.md'
$mainChars = 0
foreach ($p in $mainPath) {
    $full = Join-Path $root $p
    if (-not (Test-Path $full)) { $full = Join-Path $root ($p -replace '/SKILL\.md$', '/sub-skill.md') }
    # Count LF-normalised text so a CRLF checkout (core.autocrlf) measures the same as LF.
    if (Test-Path $full) { $mainChars += ((Get-Content $full -Raw -Encoding UTF8) -replace "`r`n", "`n").Length } else { $failures += "[BUDGET] main-path file missing: $p" }
}
$mainTokens = [math]::Round($mainChars / 3.0)
if ($mainBudget -gt 0 -and $mainTokens -gt $mainBudget) { $failures += "[BUDGET] main path is ~$mainTokens tokens (max $mainBudget). Cut or move detail behind a conditional pointer." }

Write-Host ("Main path (new project docs, {0} files): {1} chars (~{2} tokens, max {3})." -f $mainPath.Count, $mainChars, $mainTokens, $mainBudget) -ForegroundColor Gray
Write-Host ("Checked {0} Markdown files, {1} Skills, {2} Subagents, {3} JSON manifests." -f $allMd.Count, $skillFiles.Count, $agentFiles.Count, $jsonFiles.Count) -ForegroundColor Gray
Write-Host ("Description metadata ({0} skills): {1} chars (~{2} tokens). Lean install preloads only SKILL.md; the rest only with -Standalone" -f $skillFiles.Count, $totalSkillDescChars, [math]::Round($totalSkillDescChars / 3.0)) -ForegroundColor Gray
Write-Host "Behavioral eval prompts checked structurally only here; behavior score and regression gate: scripts/eval-gate.ps1 -Run (model calls)." -ForegroundColor Gray

if ($failures.Count -gt 0) {
    Write-Host "`nVALIDATION FAILED ($($failures.Count) issues):" -ForegroundColor Red
    $failures | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    exit 1
}

Write-Host "ALL CHECKS PASSED (0 errors)." -ForegroundColor Green
exit 0
