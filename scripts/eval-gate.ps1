# Regression gate for kit edits, after GUARD (arXiv 2611.23476, Google Cloud 2026): compare per-assertion
# pass rates of the edited kit against the accepted baseline, block edits that break what already worked,
# and log rejected edits so the next attempt does not repeat them.
#
#   powershell -File scripts/eval-gate.ps1 -Run -Note "IMP-16: shorter survey step"   # eval the working tree, then gate
#   powershell -File scripts/eval-gate.ps1 -Run -Promote -Note "..."                  # same; on PASS it becomes the baseline
#   powershell -File scripts/eval-gate.ps1 -New <candidate.json>                      # gate a saved result, no model calls
#   powershell -File scripts/eval-gate.ps1 -BuildOnly                                 # write eval-cases/ from evals.json, stop
#
# First run (no evals/baseline.json yet): -Run -Promote records the baseline without gating.
# Before proposing a kit edit, read what was already rejected: Get-Content evals/rejected-edits.jsonl -Tail 12
#
# Per eval, an assertion passes when most runs pass it (each run's verdict is already a 3-vote judge majority).
#   LOCKED    passed every run in a >= 5-run baseline, now fails  -> blocks
#   MISSING   eval in the baseline but not in the candidate        -> blocks (no silent lowering of the bar)
#   REGRESSED passed before, fails now (priority 2)
#   UNSOLVED  failed in both (priority 1: the next thing to fix)
# An eval is HURT when its score (mean pass rate x 100) drops by more than -Noise points.
# PASS = no LOCKED, no MISSING, HURT evals <= -HMax, and when any eval is hurt, the mean score gain beats the
# hurt (sum of hurt drops / gated evals): the edit must fix more than it breaks.
# Evals whose assertions changed (signature differs) are reported as CHANGED and not gated; promote to re-baseline.
param(
    [switch]$Run, [switch]$BuildOnly, [switch]$Promote,
    [string]$Old, [string]$New, [string]$Note = '(no note given)',
    [int]$Runs = 5, [string]$Model, [string]$Case,
    [int]$HMax = 1, [double]$Noise = 15
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
if (-not $Old) { $Old = Join-Path $root 'evals/baseline.json' }
$ledger = Join-Path $root 'evals/rejected-edits.jsonl'
$cases = Join-Path $root 'eval-cases'
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Write-Utf8($path, $text) { [IO.File]::WriteAllText($path, $text, $utf8) }
function Read-Json($path) { [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8) | ConvertFrom-Json }
function Get-FileText($value) {
    # "@path" copies a kit file into the fixture, so edits to a template are what the eval measures.
    if ($value.StartsWith('@')) { return [IO.File]::ReadAllText((Join-Path $root $value.Substring(1)), [Text.Encoding]::UTF8) }
    return $value
}
function Get-Sig($spec) {
    # Prompt, fixture and assertions: when any of them changes, the old baseline is not comparable (CHANGED).
    $parts = @($spec.prompt) + @($spec.assertions)
    if ($spec.files) { $parts += @($spec.files.PSObject.Properties | ForEach-Object { "$($_.Name)=$($_.Value)" }) }
    $h = [Security.Cryptography.SHA1]::Create().ComputeHash($utf8.GetBytes(($parts -join "`n")))
    ([BitConverter]::ToString($h) -replace '-', '').Substring(0, 10).ToLower()
}

if ($Run -or $BuildOnly) {
    $suite = Read-Json (Join-Path $root 'evals/evals.json')
    if ($Run -and -not $BuildOnly) {
        # Evaluate a copy without evals/ and docs/: the agent can read plugin files, and those hold the expected answers.
        $stage = Join-Path ([IO.Path]::GetTempPath()) ('kit-stage-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory -Path $stage | Out-Null
        Get-ChildItem -LiteralPath $root -Force | Where-Object { $_.Name -notin '.git', 'evals', 'docs', 'dist', 'eval-cases' -and $_.Name -notlike '.validation-test-*' } |
            ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $stage -Recurse -Force }
        $cases = Join-Path $stage 'eval-cases'
    }
    if (Test-Path -LiteralPath $cases) { Remove-Item -LiteralPath $cases -Recurse -Force }
    foreach ($e in $suite.evals) {
        $g = Join-Path $cases "$($e.id)/graders"
        New-Item -ItemType Directory -Force -Path $g | Out-Null
        # The eval sandbox is an empty folder: without this line the agent spends its turns hunting for the files the
        # scenario names and never loads the skill, so edits to the skill would not move any score.
        # Kept ASCII: Windows PowerShell 5.1 reads a BOM-less .ps1 as ANSI.
        $hint = 'Context: simulated scenario; the working folder is empty. Use the writing-spec-for-ai skill and answer as you would for this request in a real project.'
        if ($e.files) {
            # Cases that need a real project get one: a bash scaffold script writes the files into the run's workspace.
            $hint = 'Context: the project is in the current working folder. Use the writing-spec-for-ai skill.'
            $sh = @('set -e') + @($e.files.PSObject.Properties | ForEach-Object {
                if ($_.Name -notmatch '^[\w.-]+(/[\w.-]+)*$' -or $_.Name -match '\.\.') { throw "$($e.id): unsafe fixture path $($_.Name)" }
                $b64 = [Convert]::ToBase64String($utf8.GetBytes((Get-FileText $_.Value)))
                "mkdir -p `"`$(dirname '$($_.Name)')`""
                "printf %s '$b64' | base64 -d > '$($_.Name)'"
            })
            Write-Utf8 (Join-Path $cases "$($e.id)/fixture.sh") (($sh -join "`n") + "`n")
            Write-Utf8 (Join-Path $cases "$($e.id)/case.yaml") "schema_version: `"1.1`"`nname: $($e.id)`ncontext:`n  scaffold_script: fixture.sh`n"
        }
        Write-Utf8 (Join-Path $cases "$($e.id)/prompt.md") "---`nmax_turns: 20`nallowed_tools: [Read, Glob, Grep, Skill]`n---`n`n$hint`n`n$($e.prompt)`n"
        $a = @($e.assertions)
        for ($i = 0; $i -lt $a.Count; $i++) {
            Write-Utf8 (Join-Path $g "a$i.md") ("---`ntype: llm`nweight: 1`n---`n`n$($a[$i])`n`n" +
                "Context only, do not grade against it directly. A good answer overall: $($e.expected_output)`n")
        }
    }
    if ($BuildOnly) { Write-Host "Built $(@($suite.evals).Count) cases in $cases"; exit 0 }
    # The scaffold runs through `bash`. On Windows that can be the WSL stub, which fails every case with files; those
    # runs then count as failed and the gate blames the kit (ENV-001). Check it before paying for a run.
    $bashOk = try { (bash -c 'printf %s aGk= | base64 -d' 2>$null) -eq 'hi' } catch { $false }
    if (@($suite.evals | Where-Object { $_.files }).Count -and -not $bashOk) {
        throw "bash on PATH cannot run the fixture scaffold (WSL stub?). Put the bin folder of Git for Windows first on PATH."
    }

    $out = Join-Path ([IO.Path]::GetTempPath()) ('kit-eval-' + [guid]::NewGuid().ToString('N'))
    $raw = "$out.json"
    $cli = @('plugin', 'eval', $stage, '--eval-dir', 'eval-cases', '--scaffold', '--runs', "$Runs", '--ablation', 'none', '--no-publish',
        '--trust-plugin', '--threshold', '0', '--output-dir', $out, '--json', $raw)
    if ($Model) { $cli += '--model', $Model }
    if ($Case) { $cli += '--case', $Case }
    try {
        $ErrorActionPreference = 'Continue'  # claude writes progress to stderr; only the exit code decides
        & claude @cli
        $code = $LASTEXITCODE
        $ErrorActionPreference = 'Stop'
        if ($code -ne 0 -or -not (Test-Path -LiteralPath $raw)) { throw "claude plugin eval failed (exit $code); raw results in $out" }
    } finally {
        Remove-Item -LiteralPath $stage -Recurse -Force -ErrorAction SilentlyContinue
    }

    $r = Read-Json $raw
    $evals = [ordered]@{}
    $all = @()
    foreach ($c in $r.cases) {
        $spec = @($suite.evals | Where-Object { $_.id -eq $c.name })[0]
        $runsArr = @($c.arms.with)
        $all += $runsArr
        $rates = @(for ($i = 0; $i -lt @($spec.assertions).Count; $i++) {
            # A run that errored, or a verdict that is missing, counts as failed.
            $p = @($runsArr | ForEach-Object { $v = @($_.graders | Where-Object { $_.name -eq "a$i" }); if ($_.error -or -not $v -or -not $v[0].passed) { 0 } else { 1 } })
            [Math]::Round(($p | Measure-Object -Average).Average, 3)
        })
        $evals[$c.name] = [ordered]@{ sig = (Get-Sig $spec); pass = $rates }
    }
    $commit = (git -C $root rev-parse --short HEAD)
    if (git -C $root status --porcelain) { $commit += '-dirty' }
    $matrix = [ordered]@{
        commit = $commit; date = (Get-Date -Format 'yyyy-MM-dd'); runs = $Runs; model = $Model
        costUsd = [Math]::Round(($all | ForEach-Object { $_.costUsd } | Measure-Object -Sum).Sum, 4)
        avgTurns = [Math]::Round(($all | ForEach-Object { $_.turns } | Measure-Object -Average).Average, 2)
        evals = $evals
    }
    New-Item -ItemType Directory -Force -Path (Join-Path $root 'evals/results') | Out-Null
    $New = Join-Path $root "evals/results/candidate-$commit.json"
    Write-Utf8 $New ($matrix | ConvertTo-Json -Depth 6)
    Write-Host "Candidate: $New (cost `$$($matrix.costUsd))"
}

if (-not $New) { throw 'Give -Run, -BuildOnly or -New <candidate.json>.' }
if (-not (Test-Path -LiteralPath $Old)) {
    if ($Promote) { Copy-Item -LiteralPath $New -Destination $Old -Force; Write-Host "BASELINE recorded: $Old (first run, not gated)"; exit 0 }
    Write-Host "No baseline at $Old. Run once with -Promote to record it."; exit 1
}

$o = Read-Json $Old; $n = Read-Json $New
$canLock = [int]$o.runs -ge 5
$lines = @{ LOCKED = @(); MISSING = @(); REGRESSED = @(); UNSOLVED = @(); FIXED = @(); CHANGED = @(); NEW = @() }
$deltas = @()
foreach ($p in $o.evals.PSObject.Properties) {
    $id = $p.Name; $oe = $p.Value; $ne = $n.evals.$id
    if (-not $ne) { $lines.MISSING += $id; continue }
    if ($ne.sig -ne $oe.sig) { $lines.CHANGED += $id; continue }
    $op = @($oe.pass); $np = @($ne.pass)
    for ($i = 0; $i -lt $op.Count; $i++) {
        $was = [double]$op[$i] -gt 0.5; $now = [double]$np[$i] -gt 0.5
        if ($canLock -and [double]$op[$i] -ge 1 -and -not $now) { $lines.LOCKED += "$id a$i" }
        elseif ($was -and -not $now) { $lines.REGRESSED += "$id a$i" }
        elseif (-not $was -and -not $now) { $lines.UNSOLVED += "$id a$i" }
        elseif (-not $was -and $now) { $lines.FIXED += "$id a$i" }
    }
    $so = 100 * ($op | Measure-Object -Average).Average; $sn = 100 * ($np | Measure-Object -Average).Average
    $deltas += [pscustomobject]@{ id = $id; d = $sn - $so }
}
foreach ($p in $n.evals.PSObject.Properties) { if (-not $o.evals.($p.Name)) { $lines.NEW += $p.Name } }

$gated = [Math]::Max(1, $deltas.Count)
$net = ($deltas | Measure-Object d -Sum).Sum / $gated
$hurtEvals = @($deltas | Where-Object { -$_.d -gt $Noise })
# ponytail: our reading of GUARD's Soft-HURT gate (hurt = sum of hurt drops / gated evals); with ~20 evals one
# flaky eval is 5% of the suite, so raise -Runs before loosening -HMax or -Noise.
$hurt = -($hurtEvals | Measure-Object d -Sum).Sum / $gated
foreach ($k in 'LOCKED', 'MISSING', 'REGRESSED', 'UNSOLVED', 'FIXED', 'CHANGED', 'NEW') {
    foreach ($x in $lines[$k]) { Write-Host ("{0,-9} {1}" -f $k, $x) }
}
foreach ($h in $hurtEvals) { Write-Host ("HURT      {0} ({1:N1} points)" -f $h.id, $h.d) }
Write-Host ("Score {0:+0.0;-0.0} points/eval, hurt {1:N1}, hurt evals {2}/{3}; cost `${4} -> `${5}, turns {6} -> {7}" -f
    $net, $hurt, $hurtEvals.Count, $HMax, $o.costUsd, $n.costUsd, $o.avgTurns, $n.avgTurns)
if (-not $canLock) { Write-Host "Note: baseline has $($o.runs) run(s); LOCKED needs >= 5, so stable passes are not locked." }

$why = @()
if ($lines.LOCKED.Count) { $why += 'LOCKED' }
if ($lines.MISSING.Count) { $why += 'MISSING' }
if ($hurtEvals.Count -gt $HMax) { $why += "HURT>$HMax" }
if ($hurtEvals.Count -and $net -le $hurt) { $why += 'gain<=hurt' }
if (-not $why.Count) {
    Write-Host 'GATE PASS'
    if ($Promote) { Copy-Item -LiteralPath $New -Destination $Old -Force; Write-Host "Baseline updated: $Old" }
    exit 0
}
$entry = [ordered]@{ date = (Get-Date -Format 'yyyy-MM-dd'); commit = $n.commit; note = $Note; why = $why
    locked = $lines.LOCKED; regressed = $lines.REGRESSED; hurt = @($hurtEvals | ForEach-Object id) }
$json = $entry | ConvertTo-Json -Compress -Depth 4
$seen = (Test-Path -LiteralPath $ledger) -and ((Get-Content -LiteralPath $ledger -Encoding UTF8) -match [regex]::Escape(('"commit":"{0}","note":{1}' -f $n.commit, ($Note | ConvertTo-Json))))
if (-not $seen) { [IO.File]::AppendAllText($ledger, $json + "`n", $utf8) }
Write-Host "GATE FAIL: $($why -join ', '). Logged to evals/rejected-edits.jsonl" -ForegroundColor Red
exit 1
