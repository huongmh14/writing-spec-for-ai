<#
.SYNOPSIS
    Audit a USER project's docs (validate.ps1 checks this kit, not user projects).
.EXAMPLE
    powershell -File scripts/audit-project.ps1 <path-to-your-project>
    powershell -File scripts/audit-project.ps1 <path-to-your-project> -Strict   # CI gate: exit 1 on ERR
    powershell -File scripts/audit-project.ps1 -Root <folder-with-many-projects> # it and up to 3 levels below
.NOTES
    ERR (blocks with -Strict): docs/features.json invalid / missing features[] / bad status / passing without
        evidence / duplicate, template or undefined id; an AC id twice in one table or defined in two spec files;
        must-fill template slots left in AGENTS.md or CONSTRAINTS.md; quoted absolute paths in scripts and
        AGENTS/CLAUDE/CONSTRAINTS that no longer exist; scripts/... named in AGENTS.md that do not exist.
    WARN (never blocks): docs/code ratio, same-topic duplicate docs, bug-ledger entry quality and kit signal
        (references/kit-evidence.md), AGENTS.md > 150 lines, progress.md older than code, hard rules without
        an enforcement tag, features without verify_cmd, project-skill gotchas without [iff ...] or over 2,500 chars.
#>
param([string[]]$Path, [string]$Root, [switch]$Strict, [int]$StaleDays = 7)
$ErrorActionPreference = 'Stop'
$skipDir = '^(\.git|node_modules|\.venv|venv|__pycache__|dist|build|models|data|\.next|target)$'
$statuses = 'todo', 'failing', 'unverified', 'passing'
$acId = '[A-Z][A-Z0-9-]*-AC\d+'

function Get-Text($file) { [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8) }

# Walks the project without entering skipped folders, so the parent path never matters and node_modules is not read.
function Get-ProjectFiles([string]$Dir) {
    foreach ($i in (Get-ChildItem -LiteralPath $Dir -ErrorAction SilentlyContinue)) {
        if ($i.PSIsContainer) { if ($i.Name -notmatch $skipDir) { Get-ProjectFiles $i.FullName } } else { $i }
    }
}

function Invoke-ProjectAudit([string]$Project) {
    # Keep 'D:\' intact: 'D:' alone means the current folder on drive D. Trim only when measuring relative paths.
    $Project = (Resolve-Path -LiteralPath $Project).Path
    $cut = $Project.TrimEnd('\').Length + 1
    $rel = { param($file) $file.FullName.Substring($cut) }
    $f = [Collections.Generic.List[string]]::new()
    $err = { param($code, $msg) $f.Add("ERR  [$code] $msg") }
    $warn = { param($code, $msg) $f.Add("WARN [$code] $msg") }
    $all = @(Get-ProjectFiles $Project)
    $md = $all | Where-Object Extension -eq '.md'
    $src = $all | Where-Object { $_.Extension -in '.py', '.ts', '.tsx', '.js', '.vue', '.go', '.rs', '.cs', '.java', '.c', '.cpp', '.h' }
    $lines = { param($files) (@($files) | Where-Object { $_ } | ForEach-Object { (Get-Content -LiteralPath $_.FullName -ErrorAction SilentlyContinue | Measure-Object -Line).Lines } | Measure-Object -Sum).Sum }
    $agents = Join-Path $Project 'AGENTS.md'
    $agentsText = if (Test-Path -LiteralPath $agents) { Get-Text $agents } else { '' }

    # --- WARN: measured heuristics ---
    $mdL = & $lines $md; $srcL = & $lines $src
    if ($srcL -gt 0 -and ($mdL / $srcL) -gt 2) { & $warn 'RATIO' ("docs/code = {0:N2} ({1} md vs {2} src lines, max 2). Merge or archive docs before writing more." -f ($mdL / $srcL), $mdL, $srcL) }
    $md | Group-Object { $_.DirectoryName + '|' + ($_.BaseName -replace '-(design|spec|plan)$', '') } | Where-Object Count -gt 1 |
        ForEach-Object { & $warn 'DUP' "one topic, several files: $(($_.Group.Name) -join ', ') -> keep one source of truth." }
    $ledger = $md | Where-Object Name -eq 'conflicts-and-bugs.md' | Select-Object -First 1
    if ($ledger) {
        foreach ($e in ((Get-Text $ledger.FullName) -split '(?m)^## ' | Select-Object -Skip 1)) {
            $title = ($e -split "`n")[0].Trim()
            # A SHA has at least one a-f letter; this keeps dates such as 20261124 from passing as a SHA.
            if ($e -notmatch '\b(?=[0-9a-f]*[a-f])[0-9a-f]{7,40}\b' -and $e -notmatch '(?i)no commit') { & $warn 'LEDGER' "'$title': no commit SHA and no 'no commit: <reason>'." }
            if ($e -notmatch '(?i)kit-(missed|ignored|caught)|not-kit') { & $warn 'LEDGER' "'$title': no kit signal (kit-missed/kit-ignored/kit-caught/not-kit), see references/kit-evidence.md." }
            if ($e -notmatch '(?i)pytest|npm (run )?test|check|lint|\.ps1|\.sh|python .*\.py') { & $warn 'LEDGER' "'$title': no runnable check." }
        }
    }
    if ($agentsText) {
        $n = ($agentsText -split "`n").Count
        if ($n -gt 150) { & $warn 'AGENTS-LEN' "AGENTS.md has $n lines (kit convention ~150); move detail behind conditional pointers." }
        # Hard rules: every bullet under the "never" heading names its enforcement mechanism.
        $inNever = $false
        foreach ($l in ($agentsText -split "`r?`n")) {
            if ($l -match '(?i)Kh\u00F4ng bao gi\u1EDD|\*\*Never\*\*') { $inNever = $true; continue }
            if ($inNever -and $l -match '^\s*-\s') {
                if ($l -notmatch '\[\u00E9p:|\[enforced:') { $t = $l.Trim(); & $warn 'ENFORCE' "hard rule without a mechanism; end it with [enforced: deny|hook|lint|test|CI|branch-protection]: $($t.Substring(0, [Math]::Min(60, $t.Length)))" }
            } elseif ($inNever -and $l.Trim()) { $inNever = $false }
        }
    }
    # Project-skill gotchas are conditional rules (GUARD's [iff] preconditions): each fires only on a named tool call
    # or a literal phrase in the request, and the section is capped so rules get narrowed instead of piled up.
    foreach ($sk in ($all | Where-Object { $_.Name -eq 'SKILL.md' -and ('\' + (& $rel $_)) -match '\\\.(claude|agents)\\skills\\' })) {
        $m = [regex]::Match((Get-Text $sk.FullName), '(?ms)^## Gotchas[^\n]*\n(.*?)(?=^## |\z)')
        if (-not $m.Success) { continue }
        $body = ($m.Groups[1].Value -replace '(?s)<!--.*?-->', '').Trim()
        if ($body.Length -gt 2500) { & $warn 'GOTCHA-LEN' "$(& $rel $sk): Gotchas has $($body.Length) chars (max 2500); narrow rules with [iff ...] instead of adding more." }
        foreach ($l in ($body -split "`r?`n" | Where-Object { $_ -match '^\s*-\s' -and $_ -notmatch '^\s*-\s*\[iff [^\]]+\]' })) {
            $t = $l.Trim(); & $warn 'GOTCHA-IFF' "$(& $rel $sk): gotcha without [iff <tool call or literal phrase>]: $($t.Substring(0, [Math]::Min(60, $t.Length)))"
        }
    }
    $progress = Join-Path $Project 'docs/progress.md'
    if ((Test-Path -LiteralPath $progress) -and $src) {
        # ponytail: file mtimes, not git history; a fresh clone resets them. Upgrade: compare `git log -1 --format=%ct`.
        $newest = $src | Sort-Object LastWriteTime -Descending | Select-Object -First 1
        $lag = ($newest.LastWriteTime - (Get-Item -LiteralPath $progress).LastWriteTime).TotalDays
        if ($lag -gt $StaleDays) { & $warn 'STALE' ("docs/progress.md is {0:N0} days older than code ({1}); update the handoff before the next batch." -f $lag, $newest.Name) }
    }

    # --- ERR: machine-checkable contracts ---
    # One AC, one definition: a repeat inside one table, or the same AC in two spec files, is an error.
    # The same AC in a second table of one spec (e.g. the test evidence ledger) is expected.
    # Spec files: docs/spec.md, or docs/specs/** except README/index files and _templates.
    $specFiles = @($md | Where-Object { $r = & $rel $_; $r -eq 'docs\spec.md' -or ($r -like 'docs\specs\*' -and $_.Name -notmatch '^(_|README|index)') })
    $acFiles = @{}
    foreach ($sf in $specFiles) {
        $table = 0; $seen = @{}; $sr = & $rel $sf
        foreach ($l in ((Get-Text $sf.FullName) -split "`r?`n")) {
            if ($l -notmatch '^\s*\|') { $table++; continue }
            if ($l -match "^\s*\|\s*\**($acId)\**\s*\|") {
                $id = $Matches[1]
                if ($seen["$id#$table"]) { & $err 'ACID' "$id appears twice in one table of $sr." }
                $seen["$id#$table"] = 1
                if (-not $acFiles[$id]) { $acFiles[$id] = @{} }
                $acFiles[$id][$sr] = 1
            }
        }
    }
    $acFiles.GetEnumerator() | Where-Object { $_.Value.Count -gt 1 } | ForEach-Object { & $err 'ACID' "$($_.Key) is defined in several specs: $($_.Value.Keys -join ', ')." }

    $featFile = Join-Path $Project 'docs/features.json'
    if (Test-Path -LiteralPath $featFile) {
        $feat = $null; $parsed = $false
        try { $feat = (Get-Text $featFile) | ConvertFrom-Json; $parsed = $true } catch { & $err 'FEATURES' "docs/features.json is not valid JSON: $($_.Exception.Message)" }
        if ($parsed -and ($null -eq $feat -or $feat -is [array] -or $feat.PSObject.Properties.Name -notcontains 'features')) {
            & $err 'FEATURES' 'docs/features.json must be an object with a "features" array.'
        } elseif ($parsed) {
            $ids = @{}
            foreach ($it in @($feat.features)) {
                $id = "$($it.id)"
                if (-not $id) { & $err 'FEATURES' 'item without id.'; continue }
                if ($ids[$id]) { & $err 'FEATURES' "$id appears twice." }
                $ids[$id] = 1
                if ($id -like 'XXX-*') { & $err 'FEATURES' "$id is the template example; replace it with a real AC id." }
                elseif (-not $acFiles.ContainsKey($id)) { & $err 'FEATURES' "$id is not defined as an AC row in any spec (docs/specs/ or docs/spec.md)." }
                if ("$($it.status)" -notin $statuses) { & $err 'FEATURES' "$id status '$($it.status)' not in: $($statuses -join ', ')." }
                if ("$($it.status)" -eq 'passing' -and -not "$($it.evidence)".Trim()) { & $err 'FEATURES' "$id is passing without evidence; add command + real result, or set unverified." }
                if (-not "$($it.verify_cmd)".Trim() -or "$($it.verify_cmd)" -match '^<') { & $warn 'NO-VERIFY' "$id has no verify_cmd; an unattended run cannot check it." }
            }
        }
    }

    # Must-fill template slots only (header, stack, commands, examples, repo map, enforcement tags, date/owner, XXX- ids).
    # Other <...> in the templates are intended format strings, e.g. `ceiling: <limit + upgrade path>` or commit formats.
    $slot = '<(t\u00EAn d\u1EF1 \u00E1n|phi\u00EAn b\u1EA3n[^<>]*|(XS \| )?S \| M \| L|PK-[^<>]*|2\u20134 c\u00E2u[^<>]*|framework \+ major version|DB|FE|install|dev|build|test|test-one|lint|typecheck|format:check|lang|th\u00F3i quen[^<>]*|\u0111\u01B0\u1EDDng d\u1EABn file m\u1EABu[^<>]*|snippet[^<>]*|c\u00E2y 1\u20132 c\u1EA5p[^<>]*|ch\u1EC9 \u0111i\u1EC1u \u0111\u1ECDc code[^<>]*|xo\u00E1 m\u1EE5c n\u00E0y[^<>]*|gitleaks trong CI|CI ki\u1EC3m diff[^<>]*|lint, vd\.[^<>]*|YYYY-MM-DD|@owner)>|\bXXX-AC\d'
    foreach ($name in 'AGENTS.md', 'CONSTRAINTS.md') {
        $p = Join-Path $Project $name
        if (Test-Path -LiteralPath $p) {
            $hits = [regex]::Matches((Get-Text $p), $slot) | Select-Object -First 3 | ForEach-Object Value
            if ($hits) { & $err 'PLACEHOLDER' "$name still has template slots: $($hits -join ' | ')" }
        }
    }
    if ($agentsText) {
        [regex]::Matches($agentsText, '(?<![\w/\\.-])(?:\.[\\/])?(scripts[\\/][\w.\\/-]+\.(ps1|sh|py|js|mjs|ts|bat|cmd))') | ForEach-Object { $_.Groups[1].Value -replace '/', '\' } | Sort-Object -Unique |
            Where-Object { -not (Test-Path -LiteralPath (Join-Path $Project $_)) } | ForEach-Object { & $err 'CMD' "AGENTS.md names $_, which does not exist." }
    }
    # Quoted absolute Windows paths that no longer exist (e.g. after reorganising a drive), only in files an agent
    # or scheduler executes from; history, notes and logs may legitimately mention old paths.
    # Test, probe and fixture folders use deliberately fake paths, so they are skipped.
    $runFiles = $all | Where-Object { ($_.Extension -in '.ps1', '.psm1', '.bat', '.cmd', '.sh' -or $_.Name -in 'AGENTS.md', 'CLAUDE.md', 'CONSTRAINTS.md') -and $_.Length -lt 512kb -and ('\' + (& $rel $_)) -notmatch '\\(tests?|probes?|fixtures?)\\' }
    foreach ($pf in $runFiles) {
        foreach ($m in [regex]::Matches((Get-Text $pf.FullName), '(["''`])([A-Za-z]:\\[^"''`\r\n<>|*?$%]*?)\\?\1')) {
            $abs = $m.Groups[2].Value
            if ($abs.Length -gt 3 -and -not (Test-Path -LiteralPath $abs)) { & $err 'PATH' "$(& $rel $pf): '$abs' does not exist." }
        }
    }
    return , $f
}

if (-not $Path -and -not $Root) { throw 'Give -Path <project> (one or more) or -Root <folder>.' }
$isProject = { param($d) (Test-Path -LiteralPath (Join-Path $d 'AGENTS.md')) -or (Test-Path -LiteralPath (Join-Path $d 'docs\progress.md')) }
$projects = @($Path)
if ($Root) {
    $rootFull = (Resolve-Path -LiteralPath $Root).Path
    if (& $isProject $rootFull) { $projects += $rootFull }
    # -Depth 2 = children, grandchildren and great-grandchildren of the root (3 levels below it).
    $projects += Get-ChildItem -LiteralPath $rootFull -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName.Substring($rootFull.TrimEnd('\').Length) -notmatch '\\(\.git|node_modules|\.venv|venv|__pycache__|dist|build|\.next|target)(\\|$)' -and (& $isProject $_.FullName) } |
        ForEach-Object FullName
}
$errTotal = 0
foreach ($proj in ($projects | Where-Object { $_ } | Select-Object -Unique)) {
    $found = Invoke-ProjectAudit $proj
    $e = @($found | Where-Object { $_ -like 'ERR*' }).Count
    $errTotal += $e
    Write-Host ("== {0}  ERR={1} WARN={2}" -f $proj, $e, ($found.Count - $e)) -ForegroundColor $(if ($e) { 'Red' } elseif ($found.Count) { 'Yellow' } else { 'Green' })
    $found | ForEach-Object { Write-Host "   $_" -ForegroundColor $(if ($_ -like 'ERR*') { 'Red' } else { 'Yellow' }) }
}
if ($Strict -and $errTotal) { Write-Host "STRICT: $errTotal error(s)." -ForegroundColor Red; exit 1 }
exit 0
