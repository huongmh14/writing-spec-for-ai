<#
.SYNOPSIS
    Audit a USER project's docs (validate.ps1 checks this kit, not user projects).
.EXAMPLE
    powershell -File scripts/audit-project.ps1 <path-to-your-project>
    powershell -File scripts/audit-project.ps1 <path-to-your-project> -Strict   # CI gate: exit 1 on ERR
    powershell -File scripts/audit-project.ps1 -Root <folder-with-many-projects> # it and up to 3 levels below
    powershell -File scripts/audit-project.ps1 -Root <folder> -Evidence            # what each project says about the kit
    powershell -File scripts/audit-project.ps1 -Root <folder> -Evidence -Kit 330f574   # only that kit version
    powershell -File scripts/audit-project.ps1 -Root <folder> -Report <folder>\kit-stats.md   # same data as one Markdown file
.NOTES
    ERR (blocks with -Strict): docs/features.json invalid / missing features[] / bad status / passing without
        evidence / duplicate, template or undefined id; an AC id twice in one table or defined in two spec files;
        must-fill template slots left in AGENTS.md or CONSTRAINTS.md; quoted absolute paths in scripts and
        AGENTS/CLAUDE/CONSTRAINTS that no longer exist; scripts/... named in AGENTS.md that do not exist.
    WARN (never blocks): docs/code ratio, same-topic duplicate docs, bug-ledger entry quality and kit signal
        (references/kit-evidence.md), AGENTS.md > 150 lines, progress.md older than code, hard rules without
        an enforcement tag, features without verify_cmd, project-skill gotchas without [iff ...] or over 2,500 chars,
        docs/measure.md entries that miss a field or claim a user trial without the user's words,
        ANALYZE: plans and specs that name different ACs; CONVERGE: finished ACs no test names, tests for unknown ACs.
        Both compare IDs only: they cannot see whether a test checks the right thing or the code does extra work.
    -Evidence reads docs/measure.md live and stores nothing, so re-running or updating an entry never counts twice.
        Entries marked as demo data are left out of every count; -Demo shows only those. Rules: references/kit-evidence.md.
    This file has a UTF-8 BOM: -Evidence prints Vietnamese, and Windows PowerShell 5.1 needs the BOM to read it.
#>
param([string[]]$Path, [string]$Root, [switch]$Strict, [int]$StaleDays = 7, [switch]$Evidence, [string]$Kit, [switch]$Demo, [string]$Report)
$ErrorActionPreference = 'Stop'
$skipDir = '^(\.git|node_modules|\.venv|venv|__pycache__|dist|build|models|data|\.next|target)$'
$statuses = 'todo', 'failing', 'unverified', 'passing'
$acId = '[A-Z][A-Z0-9-]*-AC\d+'
$facts = @{}  # AC counts per project, filled by Invoke-ProjectAudit for -Report

function Get-Text($file) { [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8) }

# Walks the project without entering skipped folders, so the parent path never matters and node_modules is not read.
function Get-ProjectFiles([string]$Dir) {
    foreach ($i in (Get-ChildItem -LiteralPath $Dir -ErrorAction SilentlyContinue)) {
        if ($i.PSIsContainer) { if ($i.Name -notmatch $skipDir) { Get-ProjectFiles $i.FullName } } else { $i }
    }
}

# One record per '## <milestone> - <title>' entry of docs/measure.md (format: templates/docs/measure.md).
function Get-KitRecords([string]$Project) {
    $file = Join-Path $Project 'docs/measure.md'; $folder = $Project  # $project below is the same variable: names ignore case
    if (-not (Test-Path -LiteralPath $file)) { return }
    $text = ((Get-Text $file) -replace '(?s)<!--.*?-->', '' -replace "`r", '').Normalize()
    foreach ($m in [regex]::Matches($text, '(?ms)^## +([^\n]+)\n(.*?)(?=^## |\z)')) {
        $title = $m.Groups[1].Value.Trim(); $body = $m.Groups[2].Value
        $field = { param($label) [regex]::Match($body, "(?m)^\s*-\s*\*\*${label}:\*\*[ \t]*(.*?)[ \t]*$").Groups[1].Value }
        $project = & $field 'Dự án'
        if ($project -match '^<') { continue }  # the unfilled template
        $days = @([regex]::Matches((& $field 'Ngày'), '\d{4}-\d{2}-\d{2}') | ForEach-Object Value)
        $user = & $field 'Người dùng tự thử'
        $kitField = & $field 'Kit'
        $id = ($title -split '\s')[0]
        $bad = @()
        foreach ($label in 'Dự án', 'Ngày', 'Kit', 'Người dùng mong thấy', 'AI đã chạy và quan sát', 'Mô phỏng / chưa kiểm chứng', 'Người dùng tự thử', 'Kết luận lúc bàn giao') {
            $v = & $field $label
            if (-not $v -or $v -match '^<') { $bad += "thiếu '$label'" }
        }
        if (-not $days) { $bad += 'không có ngày bàn giao' }
        # Only the user's dated, quoted words count as a user trial; anything else stays unconfirmed.
        $quote = '["\u201C][^"\u201D]{3,}["\u201D]'; $around = $user -replace $quote, ''  # any order: agents write the date before or after the quote
        $confirmed = $user -match $quote -and $around -match '\d{4}-\d{2}-\d{2}' -and $user -notmatch '^chưa'
        if (-not $confirmed -and $user -and $user -notmatch '^chưa') { $bad += 'ghi người dùng đã thử nhưng thiếu ngày hoặc câu trả lời nguyên văn; tính là chưa xác nhận' }
        if ($body.Length -gt 3000) { $bad += 'dài quá 3000 ký tự; chỉ giữ lệnh, kết quả và đường dẫn' }
        $signals = @(foreach ($s in [regex]::Matches($body, '(?m)^\s*-\s*\*\*Tín hiệu (S\d+):\*\*[ \t]*(.*?)[ \t]*$')) {
            if ($s.Groups[2].Value -match '^không có') { continue }
            $v = $s.Groups[2].Value; $part = @($v -split '\s+·\s+')
            $kind = [regex]::Match($part[0], '^(kit-missed|kit-ignored|kit-caught|not-kit:product|not-kit:env)$').Value
            if (-not $kind -or $part.Count -lt 5 -or $part[1] -notin 'nặng', 'nhẹ' -or $part[2] -notin 'tái hiện được', 'phỏng đoán') { $bad += "$($s.Groups[1].Value) không đúng khung 'loại · mức · độ chắc · file của kit · một câu'; không tính" ; continue }
            # A kit signal must name a kit file; a project file there means a product bug was blamed on the kit.
            $target = ($part[3] -replace '[`:].*$', '').Trim(); if (-not $target) { $target = $part[3].Trim('`') }
            if ($kind -like 'kit-*' -and (Test-Path -LiteralPath (Join-Path $folder $target)) -and -not (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $PSScriptRoot) $target))) { $bad += "$($s.Groups[1].Value) trỏ vào '$target' là file của dự án, không phải của kit; lỗi của dự án ghi not-kit:product. Không tính"; continue }
            [pscustomobject]@{ Key = "$project/$id/$($s.Groups[1].Value)"; Kind = $kind; Severe = $part[1] -eq 'nặng'; Repro = $part[2] -eq 'tái hiện được'
                Target = $part[3].Trim('`'); Text = $v; Project = $project }
        })
        if (-not $signals -and $body -notmatch '(?m)^\s*-\s*\*\*Tín hiệu( S\d+)?:\*\*\s*không có') { $bad += "không có tín hiệu nào đọc được (không có gì thì ghi '- **Tín hiệu:** không có')" }
        [pscustomobject]@{
            Key = "$project/$id"; Project = $project; Title = $title; Handoff = "$($days | Select-Object -First 1)"; Updated = "$($days | Sort-Object | Select-Object -Last 1)"
            Kit = ($kitField -split '\s+·\s+')[0].Trim('`'); KitField = $kitField; Confirmed = $confirmed; User = $user; Verdict = if ($confirmed) { [regex]::Match($around, '(?<!\w)(không đạt|đạt)(?!\w)').Value } else { '' }; Signals = $signals; Bad = $bad
            After = @([regex]::Matches($body, '(?m)^\s*-\s*\*\*Sau bàn giao:\*\*[ \t]*(.*?)[ \t]*$') | ForEach-Object { $_.Groups[1].Value } | Where-Object { $_ -notmatch '^không có' })
            Demo = [bool](& $field 'Dữ liệu'); File = $file; Line = ($text.Substring(0, $m.Index) -split "`n").Count; Time = (Get-Item -LiteralPath $file).LastWriteTime
        }
    }
}

# One folder per project: the same title in AGENTS.md means a copy or a fork. The git checkout wins, then the latest progress.md or AGENTS.md.
# The kit itself, its installed copies and everything inside them are not projects.
function Select-LiveProject([string[]]$Projects) {
    $kitHomes = @($Projects | Where-Object { Test-Path -LiteralPath (Join-Path $_ 'references/kit-evidence.md') } | ForEach-Object { $_.TrimEnd('\') + '\' })
    $Projects | Where-Object { $p = $_.TrimEnd('\') + '\'; -not ($kitHomes | Where-Object { $p.StartsWith($_, [StringComparison]::OrdinalIgnoreCase) }) } | Group-Object {
        $a = Join-Path $_ 'AGENTS.md'
        $name = if (Test-Path -LiteralPath $a) { [regex]::Match((Get-Text $a), '(?m)^# +(?:AGENTS(?:\.md)?)?[ :–—-]*([^\r\n]*)').Groups[1].Value.Trim() }
        if ($name) { $name } else { $_ }
    } | ForEach-Object {
        $best = $_.Group | Sort-Object { Test-Path -LiteralPath (Join-Path $_ '.git') }, { foreach ($f in 'docs/progress.md', 'AGENTS.md') { $q = Join-Path $_ $f; if (Test-Path -LiteralPath $q) { (Get-Item -LiteralPath $q).LastWriteTime; break } } } -Descending | Select-Object -First 1
        [pscustomobject]@{ Path = $best; Copies = $_.Count - 1 }
    }
}

function Show-KitEvidence([string[]]$Projects) {
    $say = { param($text, $color = 'Gray') Write-Host $text -ForegroundColor $color }
    $read = @($Projects | ForEach-Object { Get-KitRecords $_ })
    $records = @($read | Where-Object { $_.Demo -eq [bool]$Demo })
    # A project folder copied elsewhere repeats its entries: same project, milestone and handoff date = one record, newest wins.
    $kept = @($records | Group-Object { "$($_.Key)|$($_.Handoff)" } | ForEach-Object {
        $g = @($_.Group | Sort-Object Updated, Time -Descending)
        $g[0] | Add-Member -NotePropertyName Copies -NotePropertyValue ($g.Count - 1) -PassThru })
    $clash = @($kept | Group-Object Key | Where-Object Count -gt 1)
    if ($Kit) { $kept = @($kept | Where-Object { $_.Kit.Contains($Kit) }) }
    # A project that names the kit in AGENTS.md but has no entry is missing evidence.
    $live = @(Select-LiveProject $Projects)
    $silent = @($live | ForEach-Object Path | Where-Object {
        $a = Join-Path $_ 'AGENTS.md'
        (Test-Path -LiteralPath $a) -and (Get-Text $a) -match 'Base:\s*writing-spec-for-ai\s+[^<\s]' -and -not (Get-KitRecords $_ | Where-Object { -not $_.Demo }) })
    if ($Demo) { & $say '=== DỮ LIỆU MINH HOẠ, không phải dự án thật ===' 'Magenta' } else { & $say '=== Bằng chứng dùng bộ kit từ dự án thật ===' 'Cyan' }
    $count = { param($rows) @($rows | ForEach-Object Project | Select-Object -Unique).Count }
    & $say ("Dự án có bản ghi: {0} · mốc: {1} · mốc người dùng đã tự thử: {2} · mốc chưa xác nhận: {3}" -f (& $count $kept), $kept.Count, @($kept | Where-Object Confirmed).Count, @($kept | Where-Object { -not $_.Confirmed }).Count)
    if (-not $Demo) {
        & $say ("Thư mục khai dùng kit nhưng chưa có bản ghi: {0} · bản ghi minh hoạ đã loại: {1}" -f $silent.Count, @($read | Where-Object Demo).Count)
        $silent | ForEach-Object { & $say "   chưa có docs/measure.md: $_" 'DarkGray' }
    }
    foreach ($c in $clash) { & $say "CẢNH BÁO: mã $($c.Name) có nhiều ngày bàn giao; hai dự án trùng mã hoặc ngày bàn giao bị sửa." 'Yellow' }

    & $say "`nTheo phiên bản kit:" 'Cyan'
    foreach ($v in ($kept | Group-Object Kit | Sort-Object Name)) {
        $sig = @($v.Group | ForEach-Object { $_.Signals }); $n = { param($kind) @($sig | Where-Object Kind -like $kind).Count }
        $note = if ($v.Name -match '-dirty') { '  (kit có sửa đổi chưa commit: không lấy lại được đúng nội dung)' } elseif ($v.Name -match '^(chưa|unknown)') { '  (không truy được về bản nào)' } else { '' }
        & $say ("  {0}: dự án {1}, đã tự thử {2}, chưa xác nhận {3} | missed {4}, ignored {5}, caught {6}, lỗi sản phẩm {7}, môi trường {8}{9}" -f $v.Name, (& $count $v.Group),
            (& $count @($v.Group | Where-Object Confirmed)), (& $count @($v.Group | Where-Object { -not $_.Confirmed })), (& $n 'kit-missed'), (& $n 'kit-ignored'), (& $n 'kit-caught'), (& $n 'not-kit:product'), (& $n 'not-kit:env'), $note)
    }

    & $say "`nTừng mốc:" 'Cyan'
    foreach ($x in ($kept | Sort-Object Handoff -Descending)) {
        & $say "  [$($x.Key)] $($x.Title) · bàn giao $($x.Handoff) · cập nhật $($x.Updated) · kit $($x.KitField)" 'White'
        & $say "     bằng chứng gốc: $($x.File):$($x.Line)$(if ($x.Copies) { " (bỏ qua $($x.Copies) bản sao)" })"
        if ($x.Confirmed) { & $say "     người dùng: $($x.User)" 'Green' } else { & $say '     người dùng: CHƯA XÁC NHẬN' 'Yellow' }
        $x.Signals | Where-Object { $_ } | ForEach-Object { & $say "     $($_.Key): $($_.Text)" }
        $x.After | ForEach-Object { & $say "     sau bàn giao: $_" 'Yellow' }
        $x.Bad | ForEach-Object { & $say "     cần sửa bản ghi: $_" 'Yellow' }
    }

    # A signal is decided when the kit's decision log or bug ledger names its key; the same section carries the outcome line.
    $kitRoot = Split-Path -Parent $PSScriptRoot
    $sections = @(foreach ($doc in 'docs/decisions.md', 'docs/conflicts-and-bugs.md') {
        $p = Join-Path $kitRoot $doc
        if (Test-Path -LiteralPath $p) { (Get-Text $p) -split '(?m)^## ' | Select-Object -Skip 1 | ForEach-Object { [pscustomobject]@{ Doc = $doc; Head = ($_ -split "`n")[0].Trim(); Body = $_ } } }
    })
    $now = @(); $watch = @(); $keep = @(); $done = @()
    $signals = @($kept | ForEach-Object { $_.Signals } | Where-Object { $_ -and $_.Kind -like 'kit-*' })
    foreach ($s in $signals) {
        $hit = $sections | Where-Object { $_.Body -match ([regex]::Escape($s.Key) + '(?![\w-])') } | Select-Object -First 1
        $peers = & $count @($signals | Where-Object { $_.Target -eq $s.Target -and $_.Repro -and $_.Kind -ne 'kit-caught' })
        $had = $done.Count, $keep.Count, $now.Count
        if ($hit) { $done += "$($s.Key) -> $($hit.Doc) · $($hit.Head) · kết quả ở dự án sau: $(([regex]::Match($hit.Body, '(?m)^- Outcome in a later project:\s*(.+?)\s*$').Groups[1].Value, '(chưa ghi)' | Where-Object { $_ })[0])" }
        elseif ($s.Kind -eq 'kit-caught') { $keep += "$($s.Target) <- $($s.Key)" }
        elseif ($s.Repro -and ($s.Severe -or $peers -ge 2)) { $now += "$($s.Key) -> $($s.Target) ($(if ($s.Severe) { 'nặng, tái hiện được' } else { "$peers dự án cùng gặp" }))" }
        else { $watch += "$($s.Key) -> $($s.Target) (cần: $(if ($s.Repro) { 'thêm 1 dự án khác gặp lại' } else { 'cách tái hiện' }))" }
        $status, $line = if ($done.Count -gt $had[0]) { 'ĐÃ QUYẾT ĐỊNH', $done[-1] } elseif ($keep.Count -gt $had[1]) { 'ĐÁNG GIỮ', 'giữ, đừng cắt' } elseif ($now.Count -gt $had[2]) { 'SỬA NGAY', $now[-1] } else { 'GIẢ THUYẾT', $watch[-1] }
        $s | Add-Member -NotePropertyMembers @{ Status = $status; Note = $line -replace '^.*? -> ', '' }
    }
    foreach ($b in @('SỬA NGAY, chưa có quyết định', $now, 'Red'), @('GIẢ THUYẾT, chưa đủ để sửa', $watch, 'Yellow'), @('ĐÁNG GIỮ, kit đã chặn lỗi', $keep, 'Green'), @('ĐÃ QUYẾT ĐỊNH', $done, 'Gray')) {
        & $say "`n$($b[0]): $(@($b[1]).Count)" 'Cyan'
        $b[1] | ForEach-Object { & $say "  $_" $b[2] }
    }
    if ($Report) { Write-KitReport $kept $signals $silent @($read | Where-Object Demo).Count $live }
}

# One Markdown file from the same records plus counts from the projects' own docs. Section 2-3 judge the kit; section 4 only counts.
function Write-KitReport($Kept, $Signals, $Silent, $DemoCount, $Live) {
    $mark = '# Thống kê hiệu quả bộ kit'
    $out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Report)
    if ([IO.Path]::GetExtension($out) -ne '.md') { throw "-Report needs a .md file: $out" }
    if ((Test-Path -LiteralPath $out) -and -not (Get-Text $out).StartsWith($mark)) { throw "$out exists and is not a stats file; choose another name." }
    $L = [Collections.Generic.List[string]]::new()
    $row = { param($cells) $L.Add('| ' + ((@($cells) | ForEach-Object { "$_" -replace '\|', '\|' -replace '\s*\n\s*', ' ' }) -join ' | ') + ' |') }
    $table = { param($heads) $L.Add(''); & $row $heads; $L.Add('|' + ('---|' * @($heads).Count)) }
    $uniq = { param($rows) @($rows | ForEach-Object Project | Select-Object -Unique).Count }
    $n = { param($rows, $name, $value) @($rows | Where-Object { $_.$name -eq $value }).Count }
    $tried = @($Kept | Where-Object Confirmed); $fix = @($Signals | Where-Object Status -eq 'SỬA NGAY')

    $L.Add($mark); $L.Add('')
    $L.Add("Sinh lúc $(Get-Date -Format 'yyyy-MM-dd HH:mm') · quét: $(if ($Root) { $Root } else { $Path -join ', ' })$(if ($Kit) { " · chỉ phiên bản chứa '$Kit'" }) · $(if ($Demo) { '**DỮ LIỆU MINH HOẠ, không phải dự án thật**' } else { "đã loại $DemoCount bản ghi minh hoạ" }).")
    $L.Add('File này do máy ghi đè mỗi lần chạy, đừng sửa tay. Có tên dự án của bạn: không đưa vào repo công khai.')
    $L.Add(''); $L.Add('## 1. Kết luận'); $L.Add('')
    if (-not $Kept) { $L.Add('- **Chưa kết luận được kit có hiệu quả hay không:** chưa có mốc bàn giao nào được ghi.') }
    elseif (-not $tried) { $L.Add("- **Chưa kết luận được kit có hiệu quả hay không:** có $($Kept.Count) mốc nhưng người dùng chưa tự thử mốc nào.") }
    else { $L.Add("- **Người dùng đã tự thử $($tried.Count)/$($Kept.Count) mốc:** $(& $n $tried 'Verdict' 'đạt') đạt, $(& $n $tried 'Verdict' 'không đạt') không đạt, $(& $n $tried 'Verdict' '') không ghi rõ.") }
    $L.Add("- **Lỗi lộ ra sau bàn giao:** $(@($Kept | Where-Object { $_.After }).Count) mốc.")
    $L.Add("- **Cần sửa trong kit ngay:** $($fix.Count) tín hiệu$(if ($fix) { ' (mục 3)' }).")
    $L.Add("- **Dự án dùng kit nhưng chưa ghi gì:** $($Silent.Count)$(if ($Silent) { ' (mục 5)' }).")

    $L.Add(''); $L.Add('## 2. Hiệu quả theo phiên bản kit')
    if ($Kept) {
        & $table @('Phiên bản', 'Dự án', 'Mốc', 'Tự thử: đạt', 'Tự thử: không đạt', 'Chưa xác nhận', 'Có lỗi sau bàn giao', 'Kit chặn được', 'Kit bỏ sót', 'Bị bỏ qua', 'So sánh được chưa')
        foreach ($v in ($Kept | Group-Object Kit | Sort-Object Name)) {
            $g = $v.Group; $s = @($g | ForEach-Object { $_.Signals } | Where-Object { $_ }); $p = & $uniq $g; $pt = & $uniq @($g | Where-Object Confirmed)
            $can = if ($v.Name -match '-dirty|^(chưa|unknown)|^$') { 'không: không truy được đúng phiên bản' } elseif ($pt -lt 3) { "chưa: $pt/3 dự án đã tự thử" } else { 'được' }
            & $row @($v.Name, $p, $g.Count, (& $n $g 'Verdict' 'đạt'), (& $n $g 'Verdict' 'không đạt'), @($g | Where-Object { -not $_.Confirmed }).Count, @($g | Where-Object { $_.After }).Count, (& $n $s 'Kind' 'kit-caught'), (& $n $s 'Kind' 'kit-missed'), (& $n $s 'Kind' 'kit-ignored'), $can)
        }
    } else { $L.Add(''); $L.Add('Chưa có dữ liệu.') }

    $L.Add(''); $L.Add('## 3. Nên sửa hay giữ phần nào của kit')
    if ($Signals) {
        & $table @('File của kit', 'Trạng thái', 'Bằng chứng', 'Nội dung', 'Bước tiếp')
        $order = 'SỬA NGAY', 'GIẢ THUYẾT', 'ĐÁNG GIỮ', 'ĐÃ QUYẾT ĐỊNH'
        foreach ($s in ($Signals | Sort-Object { $order.IndexOf($_.Status) }, Target, Key)) { & $row @($s.Target, $s.Status, $s.Key, $s.Text, $s.Note) }
    } else { $L.Add(''); $L.Add('Chưa có tín hiệu nào về kit, nên chưa có căn cứ để sửa hay bỏ phần nào.') }

    $L.Add(''); $L.Add('## 4. Số đếm từ tài liệu dự án'); $L.Add('')
    $L.Add('Máy đếm theo mã, kể cả dự án không dùng kit. Số này cho biết chỗ cần xem lại, không chứng minh kit tốt hay dở. "Lỗi chưa phân loại" là lỗi chưa ghi do kit hay không.')
    $rows = @(foreach ($one in $Live) {
        $p = $one.Path
        $x = [pscustomobject]@{ Ac = @(); Done = 0; NoTest = 0; Unknown = 0 }
        if ((Test-Path -LiteralPath (Join-Path $p 'docs/specs')) -or (Test-Path -LiteralPath (Join-Path $p 'docs/spec.md'))) { $null = Invoke-ProjectAudit $p; $x = $script:facts[$p] }
        $ledger = Join-Path $p 'docs/conflicts-and-bugs.md'; $bugs = @{}
        if (Test-Path -LiteralPath $ledger) {
            # An entry is a heading or table row that starts with an id, or a heading that starts with a date.
            $id = ''
            foreach ($text in ((Get-Text $ledger) -split "`r?`n")) {  # not $l: names ignore case, so it would replace $L
                $m = [regex]::Match($text, '^(?:#{2,4}\s+|\|\s*)\W*([A-Z][A-Z0-9-]*-\d+)')
                if (-not $m.Success) { $m = [regex]::Match($text, '^#{2,4}\s+(\d{4}-\d\d-\d\d.*)') }
                if ($m.Success) { $id = $m.Groups[1].Value.Trim(); if (-not $bugs.ContainsKey($id)) { $bugs[$id] = '' } }
                elseif ($text -match '^#{1,4}\s') { $id = '' }
                if ($id -and -not $bugs[$id]) { $bugs[$id] = [regex]::Match($text, 'kit-missed|kit-ignored|kit-caught|not-kit').Value }
            }
        }
        if (-not $x.Ac.Count -and -not $bugs.Count) { continue }
        $a = Join-Path $p 'AGENTS.md'
        [pscustomobject]@{ Project = $p; Uses = if ((Test-Path -LiteralPath $a) -and (Get-Text $a) -match 'Base:\s*writing-spec-for-ai\s+[^<\s]') { 'có' } else { 'không' }
            F = $x; Bugs = $bugs; Copies = $one.Copies }
    })
    if ($rows) {
        & $table @('Dự án', 'Khai dùng kit', 'Tiêu chí (AC)', 'Đã đánh dấu xong', 'Xong nhưng không test nào mang mã', 'Test mang mã ngoài spec', 'Lỗi trong sổ', 'Kit bỏ sót', 'Bị bỏ qua', 'Kit chặn được', 'Không do kit', 'Lỗi chưa phân loại')
        foreach ($q in ($rows | Sort-Object Project)) {
            $k = @($q.Bugs.Values)
            & $row (@("$($q.Project)$(if ($q.Copies) { " (bỏ qua $($q.Copies) bản sao)" })", $q.Uses, $q.F.Ac.Count, $q.F.Done, $q.F.NoTest, $q.F.Unknown, $k.Count) + @(foreach ($kind in 'kit-missed', 'kit-ignored', 'kit-caught', 'not-kit', '') { @($k | Where-Object { $_ -eq $kind }).Count }))
        }
    } else { $L.Add(''); $L.Add('Chưa có dự án nào có tiêu chí hoặc sổ lỗi đọc được.') }

    $L.Add(''); $L.Add('## 5. Dự án khai dùng kit nhưng chưa có bản ghi'); $L.Add('')
    if ($Silent) { $Silent | ForEach-Object { $L.Add("- ``$_``") } } else { $L.Add('Không có.') }
    $L.Add(''); $L.Add('## 6. Dùng file này để cải thiện kit'); $L.Add('')
    $L.Add('1. Có dòng **SỬA NGAY** ở mục 3: giao AI sửa đúng file đó của kit. **GIẢ THUYẾT** thì chờ thêm bằng chứng, chưa sửa. **ĐÁNG GIỮ** thì đừng cắt bỏ.')
    $L.Add('2. AI ghi quyết định vào `docs/decisions.md` của kit kèm mã ở cột *Bằng chứng*. Lần sinh sau, dòng đó chuyển sang **ĐÃ QUYẾT ĐỊNH**.')
    $L.Add('3. Dùng bản kit mới cho dự án sau rồi sinh lại file. Chỉ so hai phiên bản ở mục 2 khi cả hai ghi *được*.')
    $L.Add('4. Mục 2 và 3 còn trống: hoàn tất một mốc, tự thử và trả lời AI một câu. Lỗi chưa phân loại ở mục 4: nhờ AI trong dự án đó ghi tín hiệu kit cho từng lỗi.')
    $null = [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($out))  # New-Item fails on a drive root
    [IO.File]::WriteAllText($out, ($L -join "`n") + "`n", (New-Object Text.UTF8Encoding($false)))
    Write-Host "`nĐã ghi file thống kê: $out" -ForegroundColor Green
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
            # The resolution is a labelled field (template: templates/docs/conflicts-and-bugs.md), so status words in a title do not count.
            if ($e -notmatch '(?im)^\s*-\s*(\*\*)?(resolution|fix|c\u00E1ch gi\u1EA3i quy\u1EBFt)\b') { & $warn 'LEDGER' "'$title': no resolution field ('- Resolution:', '- Fix:' or the Vietnamese label from the template)." }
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
    foreach ($x in (Get-KitRecords $Project | Where-Object Bad)) { & $warn 'MEASURE' "docs/measure.md '$($x.Title)': $($x.Bad -join '; ')." }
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
    $acFiles = @{}; $acDone = @{}; $acByHand = @{}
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
                if ($l -match '\[x\]') { $acDone[$id] = 1 }
                if ($l -match '(?i)manual|by hand|thủ công|bằng tay') { $acByHand[$id] = 1 }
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
                if ("$($it.status)" -eq 'passing') { $acDone[$id] = 1 }
                if ("$($it.status)" -eq 'passing' -and -not "$($it.evidence)".Trim()) { & $err 'FEATURES' "$id is passing without evidence; add command + real result, or set unverified." }
                if (-not "$($it.verify_cmd)".Trim() -or "$($it.verify_cmd)" -match '^<') { & $warn 'NO-VERIFY' "$id has no verify_cmd; an unattended run cannot check it." }
            }
        }
    }

    # Analyze (spec vs plan) and Converge (spec vs tests), by AC id. Only prefixes a spec defines count, so foreign ids stay silent.
    $prefixes = @($acFiles.Keys | ForEach-Object { $_ -replace '-AC\d+$', '' } | Sort-Object -Unique)
    $findAcs = {
        param($files)
        $found = @{}
        foreach ($file in $files) {
            # test_APP_AC01 names APP-AC01; a range such as APP-AC01..AC03 names all three.
            foreach ($m in [regex]::Matches((Get-Text $file.FullName).Replace('_', '-'), '(?<![A-Za-z0-9])([A-Z][A-Z0-9-]*)-AC(\d+)(?:\s*(?:\.\.|\u2013)\s*(?:\1-)?AC(\d+))?')) {
                if ($prefixes -cnotcontains $m.Groups[1].Value) { continue }
                $from = [int]$m.Groups[2].Value; $to = if ($m.Groups[3].Success) { [int]$m.Groups[3].Value } else { $from }
                for ($n = $from; $n -le [Math]::Min($to, $from + 200); $n++) { $found["$($m.Groups[1].Value)-AC$("$n".PadLeft($m.Groups[2].Length, '0'))"] = 1 }
            }
        }
        $found
    }
    $list = { param($ids) $s = @($ids | Sort-Object); ($s | Select-Object -First 8) -join ', '; if ($s.Count -gt 8) { "and $($s.Count - 8) more" } }
    $plans = @($md | Where-Object { (& $rel $_) -like 'docs\plans\*' -and $_.Name -notmatch '^(_|README|index)' })
    $tests = @($all | Where-Object { $_.Extension -ne '.md' -and $_.Length -lt 512kb -and ((& $rel $_) -match '(^|\\)(tests?|__tests__|specs?|e2e)\\' -or $_.Name -match '(?i)(^|[._-])(test|spec)s?[._-]|Tests?\.\w+$') -and (& $rel $_) -notlike 'docs\*' })
    $inPlan = & $findAcs $plans; $inTest = & $findAcs $tests
    $bad = @($inPlan.Keys | Where-Object { -not $acFiles.ContainsKey($_) })
    if ($bad) { & $warn 'ANALYZE' "plans name ACs no spec defines: $(& $list $bad). Fix the id, or agree the AC with the user first." }
    # A spec no plan mentions is simply not planned yet; finished ACs need no task.
    $planned = @($inPlan.Keys | Where-Object { $acFiles.ContainsKey($_) } | ForEach-Object { $acFiles[$_].Keys } | Sort-Object -Unique)
    $bad = @($acFiles.Keys | Where-Object { -not $inPlan[$_] -and -not $acDone[$_] -and @($acFiles[$_].Keys | Where-Object { $planned -contains $_ }) })
    if ($bad) { & $warn 'ANALYZE' "ACs of a planned spec that no plan covers: $(& $list $bad). Add a task, or say in the plan why they wait." }
    $bad = @($acDone.Keys | Where-Object { $acFiles.ContainsKey($_) -and -not $inTest[$_] -and -not $acByHand[$_] })
    $noTest = $bad.Count
    if ($bad) { & $warn 'CONVERGE' "marked done but no test names them: $(& $list $bad). Put the id in the test name, or write 'manual' in the AC row with the evidence." }
    $bad = @($inTest.Keys | Where-Object { -not $acFiles.ContainsKey($_) })
    $script:facts[$Project] = [pscustomobject]@{ Ac = @($acFiles.Keys); Done = @($acDone.Keys | Where-Object { $acFiles.ContainsKey($_) }).Count; NoTest = $noTest; Unknown = $bad.Count }
    if ($bad) { & $warn 'CONVERGE' "tests name ACs no spec defines: $(& $list $bad). The AC was dropped, renamed or never agreed." }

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
$isProject = { param($d) foreach ($marker in 'AGENTS.md', 'docs\progress.md', 'docs\measure.md') { if (Test-Path -LiteralPath (Join-Path $d $marker)) { return $true } }; $false }
$projects = @($Path)
if ($Root) {
    $rootFull = (Resolve-Path -LiteralPath $Root).Path
    if (& $isProject $rootFull) { $projects += $rootFull }
    # -Depth 2 = children, grandchildren and great-grandchildren of the root (3 levels below it).
    $projects += Get-ChildItem -LiteralPath $rootFull -Directory -Recurse -Depth 2 -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName.Substring($rootFull.TrimEnd('\').Length) -notmatch '\\(\.git|node_modules|\.venv|venv|__pycache__|dist|build|\.next|target)(\\|$)' -and (& $isProject $_.FullName) } |
        ForEach-Object FullName
}
if ($Evidence -or $Report) { Show-KitEvidence @($projects | Where-Object { $_ } | ForEach-Object { (Resolve-Path -LiteralPath $_).Path } | Select-Object -Unique); exit 0 }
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
