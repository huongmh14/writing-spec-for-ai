# Run with: powershell -NoProfile -ExecutionPolicy Bypass -File scripts/test-kit-evidence.ps1   (also run by test-validation.ps1)
# One made-up project goes through handoff, the user's reply, a copied folder, a bug after handoff and a kit decision.
# Every record is demo or fixture data in a temp folder; nothing is written to the kit or to real projects.
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$tmp = Join-Path ([IO.Path]::GetTempPath()) ('kit-evidence-test-' + [guid]::NewGuid().ToString('N'))
$utf8 = New-Object System.Text.UTF8Encoding($false)
function Save($rel, $text) { $p = Join-Path $tmp $rel; New-Item -ItemType Directory -Force -Path (Split-Path $p) | Out-Null; [IO.File]::WriteAllText($p, $text, $utf8) }
function View([hashtable]$More = @{}) { (& (Join-Path $tmp 'kit/scripts/audit-project.ps1') -Root (Join-Path $tmp 'work') -Evidence @More 6>&1 | Out-String -Width 400) }
function Need($out, [string[]]$Want, [string[]]$Not = @()) {
    foreach ($w in $Want) { if (-not $out.Contains($w)) { throw "missing: $w`n$out" } }
    foreach ($w in $Not) { if ($out.Contains($w)) { throw "unexpected: $w`n$out" } }
}
# Fill the shipped template, so a renamed label breaks this test instead of silently hiding records.
$tpl = [IO.File]::ReadAllText((Join-Path $root 'templates/docs/measure.md'), [Text.Encoding]::UTF8) -replace "`r", ''
$tpl = $tpl.Substring($tpl.IndexOf('## M1 - ')) -replace '(?s)\s*<!--.*?-->', ''
function Entry($project, $kit = 'v9-1-gabc1234', $signal = 'kit-caught · nhẹ · tái hiện được · rules/a.md · chặn được') {
    $t = $tpl -replace '<tên mốc>.*', 'mốc thử: xong' -replace '(\*\*Dự án:\*\*).*', "`$1 $project" -replace '(\*\*Ngày:\*\*).*', '$1 bàn giao 2026-01-10 · cập nhật 2026-01-10'
    $t = $t -replace '(\*\*Kit:\*\*).*', "`$1 $kit · simple" -replace '(\*\*Tín hiệu S1:\*\*).*', "`$1 $signal"
    $t -replace '<[^<>\n]+>', 'x'
}
try {
    Save 'kit/scripts/audit-project.ps1' ''
    Copy-Item -LiteralPath (Join-Path $root 'scripts/audit-project.ps1') -Destination (Join-Path $tmp 'kit/scripts/audit-project.ps1') -Force
    Save 'work/blank/docs/measure.md' ([IO.File]::ReadAllText((Join-Path $root 'templates/docs/measure.md'), [Text.Encoding]::UTF8))  # unfilled template: no record
    Save 'work/silent/AGENTS.md' "# S`n`n> Base: writing-spec-for-ai v1.3.0 · Profile: S`n"
    Save 'work/shown/docs/measure.md' ((Entry 'demo-x') + "- **Dữ liệu:** minh hoạ`n")

    # 1. Handoff without a user trial.
    $app = Entry 'app'
    Save 'work/app/docs/measure.md' $app
    Need (View) 'Dự án có bản ghi: 1 · mốc: 1 · mốc người dùng đã tự thử: 0 · mốc chưa xác nhận: 1', 'CHƯA XÁC NHẬN', 'bản ghi minh hoạ đã loại: 1', 'chưa có bản ghi: 1', 'work\silent', 'rules/a.md <- app/M1/S1' 'demo-x', 'cần sửa bản ghi'
    Need (View @{ Demo = $true }) 'DỮ LIỆU MINH HOẠ', '[demo-x/M1]' '[app/M1]'

    # 2. "ok" is not a trial; the user's dated words are. The same entry is updated and the folder has an older copy.
    Save 'work/copy/docs/measure.md' $app
    Save 'work/app/docs/measure.md' ($app -replace '(tự thử:\*\*).*', '$1 ok rồi')
    Need (View) 'mốc: 1 · mốc người dùng đã tự thử: 0', 'tính là chưa xác nhận'
    Save 'work/app/docs/measure.md' ($app -replace '(tự thử:\*\*).*', '$1 "bấm thử 2026-01-12 chưa đạt đâu"')  # a date inside the quote is not the trial date
    Need (View) 'mốc người dùng đã tự thử: 0'
    Save 'work/app/docs/measure.md' ($app -replace '(tự thử:\*\*).*', '$1 "bấm bài 2, thấy số 2" (2026-01-12)')
    Need (View) 'mốc người dùng đã tự thử: 1'
    $app = $app -replace 'cập nhật 2026-01-10', 'cập nhật 2026-01-12' -replace '(tự thử:\*\*).*', '$1 2026-01-12 · đạt · "bấm bài 2, thấy số 2"'
    Save 'work/app/docs/measure.md' $app
    Need (View) 'mốc: 1 · mốc người dùng đã tự thử: 1 · mốc chưa xác nhận: 0', 'bấm bài 2, thấy số 2', 'bỏ qua 1 bản sao' 'CHƯA XÁC NHẬN'

    # 3. A bug after handoff: a severe reproduced signal must be acted on; one minor case is a hypothesis until a second project repeats it.
    $app = $app -replace 'cập nhật 2026-01-12', 'cập nhật 2026-01-20' -replace '- \*\*Sau bàn giao:\*\*.*', "- **Tín hiệu S2:** kit-missed · nặng · tái hiện được · rules/b.md · mất dữ liệu khi tải lại`n- **Tín hiệu S3:** kit-missed · nhẹ · tái hiện được · rules/c.md · thiếu một bước`n- **Sau bàn giao:** 2026-01-20 · BUG-03 · tải lại thì mất"
    Save 'work/app/docs/measure.md' $app
    Need (View) 'mốc: 1 ·', 'SỬA NGAY, chưa có quyết định: 1', 'app/M1/S2 -> rules/b.md', 'GIẢ THUYẾT, chưa đủ để sửa: 1', 'app/M1/S3 -> rules/c.md', 'sau bàn giao: 2026-01-20 · BUG-03'
    Save 'work/other/docs/measure.md' (Entry 'other' 'v9-2-gdef5678' 'kit-ignored · nhẹ · tái hiện được · rules/c.md · bỏ qua bước đó')
    Need (View) 'SỬA NGAY, chưa có quyết định: 3', '2 dự án cùng gặp', 'v9-1-gabc1234: dự án 1, đã tự thử 1, chưa xác nhận 0', 'v9-2-gdef5678: dự án 1, đã tự thử 0, chưa xác nhận 1'
    Need (View @{ Kit = 'gdef5678' }) '[other/M1]' '[app/M1]'

    # 4. A kit decision that names the signal closes it; S2 must not close S20, and other signals stay open.
    Save 'kit/docs/decisions.md' "# D`n`n## D-90 - Reload check`n`n- Evidence: ``app/M1/S2```n- Outcome in a later project: waiting`n`n## D-91 - Other`n`n- Evidence: ``app/M1/S30```n"
    Need (View) 'ĐÃ QUYẾT ĐỊNH: 1', 'app/M1/S2 -> docs/decisions.md · D-90 - Reload check · kết quả ở dự án sau: waiting', 'SỬA NGAY, chưa có quyết định: 2'

    # A product bug blamed on the kit (the target is a project file) is reported, not counted.
    Save 'work/blame/docs/specs/SPEC-B.md' 'x'
    Save 'work/blame/docs/measure.md' (Entry 'blame' 'v9-2-gdef5678' 'kit-missed · nặng · tái hiện được · `docs/specs/SPEC-B.md` · sai tên trường')
    Need (View) "S1 trỏ vào 'docs/specs/SPEC-B.md' là file của dự án", 'SỬA NGAY, chưa có quyết định: 2' 'blame/M1/S1 ->'
    Remove-Item -LiteralPath (Join-Path $tmp 'work/blame') -Recurse -Force

    # 4b. The stats file: same records, plus AC and bug counts per project; a copy with the same AGENTS.md title counts once.
    $file = Join-Path $tmp 'out/kit-stats.md'
    function Report([hashtable]$More = @{}) { $null = View (@{ Report = $file } + $More); [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8) }
    $agents = "# AGENTS.md - Shop`n`n> Base: writing-spec-for-ai v1.3.0`n"
    $spec = '| SHOP-AC01 | a | `[x]` |', '| SHOP-AC02 | b | `[x]` |', '| SHOP-AC03 | c | `[]` |' -join "`n"
    $bugs = "# L`n`n## BUG-01 - a`n- x kit-caught`n`n## 2026-01-02 - b`n- x`n`n## Notes`nkit-missed`n`n| **BUG-02** | not-kit:env |`n| BUG-03 | x |`n"
    foreach ($d in 'shop', 'shop-copy') { Save "work/$d/AGENTS.md" $agents; Save "work/$d/docs/specs/SPEC-SHOP.md" $spec; Save "work/$d/docs/conflicts-and-bugs.md" $bugs }
    Save 'work/shop/.git/HEAD' 'x'; Save 'work/shop/tests/a.test.js' 'SHOP-AC01 SHOP-AC07'
    $md = Report
    Need $md 'Người dùng đã tự thử 1/2 mốc:** 1 đạt, 0 không đạt', '| v9-1-gabc1234 | 1 | 1 | 1 | 0 | 0 | 1 | 1 | 2 | 0 | chưa: 1/3 dự án đã tự thử |', '| rules/c.md | SỬA NGAY | app/M1/S3 |', '| rules/b.md | ĐÃ QUYẾT ĐỊNH | app/M1/S2 |', '| rules/a.md | ĐÁNG GIỮ | app/M1/S1 |', 'đã loại 1 bản ghi minh hoạ',
        'work\shop (bỏ qua 1 bản sao) | có | 3 | 2 | 1 | 1 | 4 | 0 | 0 | 1 | 1 | 2 |', '- `' 'demo-x', 'shop-copy'
    Need (Report @{ Demo = $true }) 'DỮ LIỆU MINH HOẠ', 'chưa tự thử mốc nào'
    Need (Report @{ Kit = 'none-such' }) 'chưa có mốc bàn giao nào được ghi', 'chưa có căn cứ để sửa'
    # It only overwrites its own file.
    $file = Join-Path $tmp 'work/shop/docs/conflicts-and-bugs.md'; $threw = $false
    try { $null = View @{ Report = $file } } catch { $threw = "$_" -match 'not a stats file' }
    if (-not $threw -or [IO.File]::ReadAllText($file) -ne $bugs) { throw 'the report overwrote a file it did not create' }

    # 5. The ordinary audit warns about an entry that cannot be used.
    Save 'work/bad/docs/measure.md' ((Entry 'bad' '' 'kit-missed: lỗi gì đó') -replace '(tự thử:\*\*).*', '$1 đã thử')
    $out = & (Join-Path $tmp 'kit/scripts/audit-project.ps1') -Path (Join-Path $tmp 'work/bad') 6>&1 | Out-String -Width 400
    Need $out '[MEASURE]', 'S1 không đúng khung', 'thiếu ngày hoặc câu trả lời nguyên văn'
    Write-Host 'PASS: kit evidence - record, reply, copy, later bug, decision, demo data and the stats file are counted correctly.'
} finally { if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force } }