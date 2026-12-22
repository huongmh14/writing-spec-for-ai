# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-validation.ps1
# Exercise the actual gate on a disposable copy, including negative cases.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
# The installer self-test needs the source layout; a lean-installed copy (e.g. the toolkit bundle)
# would make install.ps1 fall back to cloning from GitHub. Skip loudly instead of reporting a false failure.
if (-not (Test-Path (Join-Path $root 'skills/survey-project/SKILL.md'))) {
    Write-Host 'SKIP: installed copy (sub-skill.md layout); run this test in the source repository.'
    exit 0
}
$fixture = Join-Path $root ('.validation-test-' + [guid]::NewGuid().ToString('N'))
$shell = (Get-Process -Id $PID).Path
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Write-FixtureFile($relative, $text) {
    [IO.File]::WriteAllText((Join-Path $fixture $relative), $text, $utf8)
}

function Assert-Gate($expectedExit, $markers) {
    $output = & $shell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $fixture 'scripts/validate.ps1') 2>&1
    if ($LASTEXITCODE -ne $expectedExit) { throw "Unexpected gate exit: $LASTEXITCODE`n$output" }
    foreach ($marker in $markers) {
        if (-not ($output -join "`n").Contains($marker)) { throw "Missing gate diagnostic: $marker" }
    }
}

try {
    New-Item -ItemType Directory -Path $fixture | Out-Null
    Get-ChildItem -LiteralPath $root -Force | Where-Object {
        $_.Name -notin @('.git', 'dist', '.spec-fix-baseline') -and $_.Name -notlike '.validation-test-*'
    } | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $fixture -Recurse -Force }

    # Baseline covers translated trigger forms and the English single-skill rule.
    Assert-Gate 0 @('ALL CHECKS PASSED')
    $entry = [IO.File]::ReadAllText((Join-Path $fixture 'SKILL.md'))
    $skillPath = 'skills/auto-guide/SKILL.md'
    $skill = [IO.File]::ReadAllText((Join-Path $fixture $skillPath))
    $translated = $entry -replace '(?m)^description:.*', 'description: Activates when project documentation is missing.'
    $translatedSkill = $skill -replace '(?m)^description:.*', 'description: Used at workflow selection when the user needs routing.'
    Write-FixtureFile 'SKILL.md' $translated
    Write-FixtureFile $skillPath $translatedSkill
    Assert-Gate 0 @('ALL CHECKS PASSED')

    Write-FixtureFile 'SKILL.md' ($entry -replace '(?:\*\*only the one sub-skill of the current step\*\*|ch\u1EC9 m\u1EDF \u0111\u00FAng 1 sub-skill)', 'any available sub-skills')
    Write-FixtureFile $skillPath ($skill -replace '(?m)^description:.*', 'description: Helpful workflow automation for everyone.')
    Assert-Gate 1 @('[SDO]', 'Just-in-time single sub-skill read budget (C17)')

    Write-FixtureFile 'SKILL.md' $entry
    Write-FixtureFile $skillPath ($skill + ("`n" * 111))
    Assert-Gate 1 @('[RATCHET]')
    Write-FixtureFile $skillPath $skill

    # Every project template must carry the evidence step (D-11) and the freeze on test data (TEST-002).
    $simpleTpl = 'skills/writing-spec-simple/templates/AGENTS.simple.md'
    $simpleText = [IO.File]::ReadAllText((Join-Path $fixture $simpleTpl))
    Write-FixtureFile $simpleTpl ($simpleText -replace 'docs/measure\.md', 'x' -replace 'fixture, mock', 'x')
    Assert-Gate 1 @('Evidence entry at handoff (D-11)', 'Freeze covers test data (TEST-002)')
    Write-FixtureFile $simpleTpl $simpleText

    # Law registry: an unknown code, a bare first mention and a wrong slug must each fail.
    $dropped = 'C3' + '2'  # assembled so the [RETIRED] gate does not flag this script
    Write-FixtureFile 'references/law-fixture.md' "Uses ``C99``, then ``C17`` bare, then ``C30 wrong-slug``, ``C18 bug-ledger`` then ``C18 wrong``, and ``C30/$dropped``.`n"
    Assert-Gate 1 @('uses unknown or dropped law C99', 'first mention of C17 in references/law-fixture.md', 'writes C30 wrong-slug', 'writes C18 wrong', "dropped law $dropped in ``C30/$dropped``")
    Remove-Item -LiteralPath (Join-Path $fixture 'references/law-fixture.md')
    $baseKit = [IO.File]::ReadAllText((Join-Path $fixture 'references/base-kit.md'))
    Write-FixtureFile 'references/base-kit.md' ($baseKit -replace '(?m)^\| C05 \| `ac-status` \|', ('| C05 | ' + [char]0x2014 + ' |'))
    Assert-Gate 1 @('lists 30 law slugs (expected 31')
    Write-FixtureFile 'references/base-kit.md' $baseKit
    # Main-path token ratchet: growing a main-path template past the budget must fail.
    $agentsTpl = [IO.File]::ReadAllText((Join-Path $fixture 'templates/AGENTS.md'))
    Write-FixtureFile 'templates/AGENTS.md' ($agentsTpl + ('x' * 40000))
    Assert-Gate 1 @('[BUDGET] main path is')
    Write-FixtureFile 'templates/AGENTS.md' $agentsTpl
    # A BOM-less .ps1 with a non-ASCII literal must fail (PowerShell 5.1 reads it as ANSI).
    Write-FixtureFile 'scripts/enc-fixture.ps1' ("'gi" + [char]0x1EA3 + "i'`n")
    Assert-Gate 1 @('[ENCODING] scripts/enc-fixture.ps1 has non-ASCII text without a UTF-8 BOM')
    Remove-Item -LiteralPath (Join-Path $fixture 'scripts/enc-fixture.ps1')
    # A second source-of-truth order, or the ledger ranked as a source, must fail.
    Write-FixtureFile 'references/order-fixture.md' "Order: ``decisions.md`` > ``specs/`` > ``AGENTS.md`` > existing code.`n`n| 4 | ``docs/conflicts-and-bugs.md`` | ledger |`n"
    Assert-Gate 1 @('[C01] references/order-fixture.md states another source-of-truth order', '[C01] references/order-fixture.md ranks the bug ledger')
    Remove-Item -LiteralPath (Join-Path $fixture 'references/order-fixture.md')
    Assert-Gate 0 @('ALL CHECKS PASSED')

    # Lean-installed layout (sub-skills renamed to sub-skill.md, links rewritten) must pass the same gate.
    $lean = Join-Path $fixture 'lean-layout'
    New-Item -ItemType Directory -Path $lean | Out-Null
    Get-ChildItem -LiteralPath $fixture -Force | Where-Object { $_.Name -ne 'lean-layout' } | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $lean -Recurse -Force }
    Get-ChildItem -LiteralPath (Join-Path $lean 'skills') -Recurse -File -Filter 'SKILL.md' | Rename-Item -NewName 'sub-skill.md'
    Get-ChildItem -LiteralPath $lean -Recurse -File -Filter '*.md' | ForEach-Object {
        $t = [IO.File]::ReadAllText($_.FullName)
        $n = $t -replace '(?<=(skills/|\.\./)[a-z0-9-]+/)SKILL\.md', 'sub-skill.md'
        if ($n -ne $t) { [IO.File]::WriteAllText($_.FullName, $n, $utf8) }
    }
    $leanOut = & $shell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $lean 'scripts/validate.ps1') 2>&1
    if ($LASTEXITCODE -ne 0 -or -not ($leanOut -join "`n").Contains('Main path (new project docs, 17 files)')) { throw "Lean layout should pass the gate:`n$($leanOut -join "`n")" }
    Remove-Item -LiteralPath $lean -Recurse -Force
    # Execute the real standalone-copy block with workspace-local targets, avoiding global installs.
    $tokens = $null; $parseErrors = $null
    $ast = [Management.Automation.Language.Parser]::ParseFile((Join-Path $root 'install.ps1'), [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors.Count) { throw 'Installer parse failed.' }
    $copyBlock = @($ast.FindAll({ param($node)
        $node -is [Management.Automation.Language.ForEachStatementAst] -and
        $node.Condition.Extent.Text -eq '$(if ($Standalone) { $Targets } else { @() })'
    }, $true))
    if ($copyBlock.Count -ne 1) { throw 'Cannot locate standalone installation block.' }
    $SourceDir = $root; $Standalone = $true; $SkillName = 'writing-spec-for-ai'
    $installed = Join-Path $fixture '.installed'
    $Targets = @(@{ Name = 'Fixture'; Root = $installed })
    $SubSkills = @(Get-ChildItem -LiteralPath (Join-Path $root 'skills') -Directory)
    & ([scriptblock]::Create($copyBlock[0].Extent.Text))
    foreach ($sub in $SubSkills) {
        foreach ($asset in @('references', 'templates', 'scripts')) {
            $assetRoot = Join-Path $sub.FullName $asset
            if (-not (Test-Path -LiteralPath $assetRoot)) { continue }
            foreach ($file in Get-ChildItem -LiteralPath $assetRoot -File -Recurse) {
                $relative = $file.FullName.Substring($sub.FullName.Length + 1)
                $copy = Join-Path (Join-Path $installed $sub.Name) $relative
                if (-not (Test-Path -LiteralPath $copy) -or (Get-FileHash -LiteralPath $copy).Hash -ne (Get-FileHash -LiteralPath $file.FullName).Hash) {
                    throw "Standalone asset missing or changed: $($sub.Name)/$relative"
                }
            }
        }
    }
    # audit-project.ps1: broken projects must fail -Strict with each expected message; a clean one must pass silently.
    # Fixtures sit under a folder named 'build' to prove skip rules apply inside the project, not to its parents.
    $audit = Join-Path $root 'scripts/audit-project.ps1'
    function Invoke-Audit([string[]]$AuditArgs) {
        $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'  # native stderr must not throw before the exit code is read
        try { $o = & $shell -NoProfile -ExecutionPolicy Bypass -File $audit @AuditArgs 2>&1 | Out-String; return @($LASTEXITCODE, $o) }
        finally { $ErrorActionPreference = $old }
    }
    $set = 'build/audit-set'
    foreach ($d in "$set/bad/docs/specs", "$set/bad/docs/plans", 'build/audit-good/docs/plans', "$set/bad/tests", "$set/json-array/docs", "$set/json-broken/docs", 'build/audit-good/docs/specs', 'build/audit-good/tests', "$set/bad/.claude/skills/x", 'build/audit-good/.claude/skills/x') {
        New-Item -ItemType Directory -Force -Path (Join-Path $fixture $d) | Out-Null
    }
    $row = { param($id) "| **$id** | main | x | y | unit | ``[]`` |" }
    $gone = 'Z' + ':\no-such-dir-' + [guid]::NewGuid().ToString('N')  # split so the privacy gate does not read a machine path
    Write-FixtureFile "$set/bad/AGENTS.md" "# App`n<install>`nRun scripts/missing.ps1, then scripts\gone.ps1 from `"$gone`".`n`n**Never**`n- Commit secrets.`n"
    Write-FixtureFile "$set/bad/docs/specs/SPEC-01.md" ((& $row 'APP-AC01'), (& $row 'APP-AC01'), (& $row 'APP-AC10') -join "`n")
    Write-FixtureFile "$set/bad/docs/specs/SPEC-02.md" (& $row 'APP-AC10')
    Write-FixtureFile "$set/bad/docs/features.json" '{"features":[{"id":"APP-AC01","status":"passing","evidence":"","verify_cmd":"npm test"},{"id":"APP-AC01","status":"todo","verify_cmd":"npm test"},{"id":"APP-AC1","status":"todo","verify_cmd":"npm test"},{"id":"APP-AC10","status":"done","verify_cmd":"npm test"}]}'
    Write-FixtureFile "$set/bad/.claude/skills/x/SKILL.md" ("# X`n`n## Gotchas`n`n- migrations break -> lock -> run alone`n- [iff npm run seed] " + ('x' * 2600) + "`n")
    Write-FixtureFile "$set/json-array/AGENTS.md" "# A`n"
    Write-FixtureFile "$set/json-array/docs/features.json" '[]'
    Write-FixtureFile "$set/json-broken/AGENTS.md" "# B`n"
    Write-FixtureFile "$set/json-broken/docs/features.json" '{"features":['
    # Bug ledger: the filled template (Vietnamese labels) must pass silently; the same entry without its resolution field must warn.
    $ledger = [IO.File]::ReadAllText((Join-Path $root 'templates/docs/conflicts-and-bugs.md')) -replace '<sha>', 'abc1234' -replace '<kit-missed[^>]*>', 'kit-caught' -replace '<[^<>\r\n]+>', 'x'
    Write-FixtureFile 'build/audit-good/docs/conflicts-and-bugs.md' $ledger
    Write-FixtureFile "$set/bad/docs/conflicts-and-bugs.md" ((($ledger -split "`n") | Where-Object { $_ -notmatch '\(Resolution\)' }) -join "`n")
    # Analyze / Converge by AC id. FLOW has a plan: AC03 is uncovered, AC04 and AC05 are done (no test / manual), AC09 is unknown.
    Write-FixtureFile "$set/bad/docs/specs/SPEC-FLOW.md" ((& $row 'FLOW-AC01'), (& $row 'FLOW-AC02'), (& $row 'FLOW-AC03'), '| FLOW-AC04 | main | x | y | unit | `[x]` |', '| FLOW-AC05 | main | x | y | manual | `[x]` |' -join "`n")
    Write-FixtureFile "$set/bad/docs/plans/01-plan.md" 'T-01: FLOW-AC01..AC02. T-02: FLOW-AC08. Other repo: ZED-AC01.'
    Write-FixtureFile "$set/bad/tests/test_flow.py" "def test_FLOW_AC01(): pass`ndef test_FLOW_AC09(): pass`n"
    $r = Invoke-Audit @('-Root', (Join-Path $fixture $set), '-Strict')
    if ($r[0] -ne 1) { throw "audit -Strict should fail broken projects:`n$($r[1])" }
    $expect = '[PLACEHOLDER]', '[ENFORCE]', 'scripts\missing.ps1', 'scripts\gone.ps1', '[PATH]', 'APP-AC01 appears twice in one table', 'APP-AC10 is defined in several specs',
        'APP-AC01 is passing without evidence', 'APP-AC01 appears twice.', 'APP-AC1 is not defined', "status 'done'", 'must be an object with a "features" array', 'not valid JSON', '[GOTCHA-IFF]', '[GOTCHA-LEN]', "'BUG-01 - x: x': no resolution field",
        'no spec defines: FLOW-AC08. Fix', 'no plan covers: FLOW-AC03. Add', 'no test names them: APP-AC01, FLOW-AC04. Put', 'no spec defines: FLOW-AC09. The'
    foreach ($msg in $expect) { if (-not $r[1].Contains($msg)) { throw "audit missed '$msg'`n$($r[1])" } }
    Write-FixtureFile 'build/audit-good/AGENTS.md' "# App`nnpm test`n`n**Never**`n- Commit secrets. [enforced: deny]`n"
    Write-FixtureFile 'build/audit-good/docs/specs/SPEC-01.md' ((& $row 'APP-AC01'), '', '| AC | Test | Command | Result |', '| **APP-AC01** | a.test.ts:1 | npm test | PASS |' -join "`n")
    Write-FixtureFile 'build/audit-good/docs/specs/README.md' '| APP-AC01 | see SPEC-01 |'
    Write-FixtureFile 'build/audit-good/tests/fake.ps1' "`$p = `"$gone`" # APP-AC01"
    Write-FixtureFile 'build/audit-good/docs/plans/01-plan.md' 'T-01: APP-AC01'
    Write-FixtureFile 'build/audit-good/.claude/skills/x/SKILL.md' "# X`n`n## Gotchas`n`n<!-- note -->`n`n- [iff npm run migrate] lock timeout -> parallel run -> run alone`n`n## Next`n- plain bullet outside Gotchas`n"
    Write-FixtureFile 'build/audit-good/docs/features.json' '{"features":[{"id":"APP-AC01","status":"passing","evidence":"npm test -> 3 passed","verify_cmd":"npm test"}]}'
    $r = Invoke-Audit @('-Root', (Join-Path $fixture 'build/audit-good'), '-Strict')
    if ($r[0] -ne 0 -or $r[1] -match '(ERR  |WARN )\[' -or -not $r[1].Contains('audit-good  ERR=0 WARN=0')) { throw "audit should pass a clean project audited as its own -Root:`n$($r[1])" }
    # The kit keeps its own bug ledger to the rule it ships (C18 bug-ledger).
    $r = Invoke-Audit @($root)
    if ($r[1] -match '\[LEDGER\]') { throw "the kit's own docs/conflicts-and-bugs.md fails its ledger audit:`n$($r[1])" }

    $r = & $shell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root 'scripts/test-kit-evidence.ps1') 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "test-kit-evidence.ps1 failed:`n$r" }

    # eval-gate: GUARD-style regression gate on saved result matrices (no model calls).
    $gate = Join-Path $fixture 'scripts/eval-gate.ps1'
    $gateLedger = Join-Path $fixture 'evals/rejected-edits.jsonl'
    Remove-Item -LiteralPath $gateLedger -ErrorAction SilentlyContinue  # the copy carries the kit's real ledger
    function Invoke-Gate([string[]]$GateArgs) {
        $old = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
        try { $o = & $shell -NoProfile -ExecutionPolicy Bypass -File $gate @GateArgs 2>&1 | Out-String; return @($LASTEXITCODE, $o) }
        finally { $ErrorActionPreference = $old }
    }
    function Write-Matrix($name, $evals, $runs = 5) {
        $m = [ordered]@{ commit = $name; runs = $runs; evals = [ordered]@{} }
        foreach ($k in $evals.Keys) { $m.evals[$k] = [ordered]@{ sig = 's'; pass = @($evals[$k]) } }
        Write-FixtureFile "evals/$name.json" ($m | ConvertTo-Json -Depth 5)
        return (Join-Path $fixture "evals/$name.json")
    }
    $base = Write-Matrix 'm-base' ([ordered]@{ A = @(1, 1); B = @(0.67, 0); C = @(1, 0.67); D = @(0, 0) })
    $cases = @(
        @('m-same', ([ordered]@{ A = @(1, 1); B = @(0.67, 0); C = @(1, 0.67); D = @(0, 0) }), 0, @('GATE PASS', 'UNSOLVED  B a1')),
        @('m-locked', ([ordered]@{ A = @(0, 1); B = @(0.67, 0); C = @(1, 0.67); D = @(0, 0) }), 1, @('LOCKED    A a0', 'GATE FAIL: LOCKED')),
        @('m-hurt2', ([ordered]@{ A = @(1, 1); B = @(0, 0); C = @(1, 0); D = @(0, 0) }), 1, @('REGRESSED B a0', 'HURT>1')),
        @('m-trade', ([ordered]@{ A = @(1, 1); B = @(0, 0); C = @(1, 0.67); D = @(1, 1) }), 0, @('HURT      B', 'FIXED     D a1', 'GATE PASS')),
        @('m-small', ([ordered]@{ A = @(1, 1); B = @(0, 0); C = @(1, 0.67); D = @(0.33, 0) }), 1, @('gain<=hurt')),
        @('m-missing', ([ordered]@{ A = @(1, 1); B = @(0.67, 0); C = @(1, 0.67) }), 1, @('MISSING   D'))
    )
    foreach ($c in $cases) {
        $r = Invoke-Gate @('-Old', $base, '-New', (Write-Matrix $c[0] $c[1]), '-Note', "test $($c[0])")
        if ($r[0] -ne $c[2]) { throw "eval-gate $($c[0]) exit $($r[0]), expected $($c[2]):`n$($r[1])" }
        foreach ($msg in $c[3]) { if (-not $r[1].Contains($msg)) { throw "eval-gate $($c[0]) missed '$msg'`n$($r[1])" } }
    }
    $logged = @(Get-Content -LiteralPath $gateLedger -Encoding UTF8)
    if ($logged.Count -ne 4 -or -not ($logged -join "`n").Contains('"note":"test m-locked"')) { throw "rejected-edits ledger should hold the 4 rejected edits:`n$($logged -join "`n")" }
    $r = Invoke-Gate @('-Old', $base, '-New', (Join-Path $fixture 'evals/m-locked.json'), '-Note', 'test m-locked')
    if (@(Get-Content -LiteralPath $gateLedger).Count -ne 4) { throw 'rejected-edits ledger must not log the same edit twice' }
    $r = Invoke-Gate @('-Old', (Write-Matrix 'm-3run' ([ordered]@{ A = @(1, 1) }) 3), '-New', (Write-Matrix 'm-3run-new' ([ordered]@{ A = @(0, 1) })))
    if ($r[0] -ne 1 -or $r[1].Contains('LOCKED    A') -or -not $r[1].Contains('REGRESSED A a0')) { throw "a baseline under 5 runs must not lock assertions:`n$($r[1])" }
    $r = Invoke-Gate @('-Old', $base, '-New', (Join-Path $fixture 'evals/m-trade.json'), '-Promote')
    if ([IO.File]::ReadAllText($base) -ne [IO.File]::ReadAllText((Join-Path $fixture 'evals/m-trade.json'))) { throw "-Promote should replace the baseline on PASS`n$($r[1])" }
    $r = Invoke-Gate @('-BuildOnly')
    $suite = Get-Content (Join-Path $fixture 'evals/evals.json') -Raw -Encoding UTF8 | ConvertFrom-Json
    $graders = @(Get-ChildItem (Join-Path $fixture 'eval-cases') -Recurse -Filter 'a*.md' | Where-Object { $_.Directory.Name -eq 'graders' })
    $want = ($suite.evals | ForEach-Object { @($_.assertions).Count } | Measure-Object -Sum).Sum
    if ($r[0] -ne 0 -or $graders.Count -ne $want) { throw "eval-gate -BuildOnly should write one grader per assertion ($want), got $($graders.Count):`n$($r[1])" }
    $fx = @(Get-ChildItem (Join-Path $fixture 'eval-cases') -Recurse -Filter 'fixture.sh')
    if ($fx.Count -ne @($suite.evals | Where-Object files).Count -or -not (Get-Content $fx[0].FullName -Raw).Contains('base64 -d')) { throw 'eval-gate -BuildOnly should write a scaffold script for each case with files' }
    Write-Host 'PASS: translated triggers accepted; invalid descriptions, missing C17 and oversized skills rejected; standalone local assets preserved; audit-project catches every ERR code and passes a clean project.'
} finally {
    # The only recursive removal is the exact workspace-local fixture created above.
    $resolved = [IO.Path]::GetFullPath($fixture)
    if ((Split-Path -Parent $resolved) -ne $root -or (Split-Path -Leaf $resolved) -notlike '.validation-test-*') {
        throw "Refusing cleanup outside the fixture: $resolved"
    }
    if (Test-Path -LiteralPath $resolved) { Remove-Item -LiteralPath $resolved -Recurse -Force }
}
