# CHANGELOG — writing-spec-for-ai (base)

Mỗi phiên bản liệt kê ID luật đổi (Core `C-xx`, Pack `PK-…-Rnn`; sổ đăng ký: [references/base-kit.md](references/base-kit.md)). Dự án đang dùng base grep các ID này trong docs của mình để biết chỗ phải xem lại.

## Chưa phát hành — 2026-10-27

- **Bằng chứng từ dự án thật quay về bộ kit (`C18 bug-ledger`; D-11):** `templates/docs/measure.md` đổi từ bảng theo phiên sang mỗi mốc bàn giao một mục: phiên bản kit, luồng, việc AI đã chạy, phần mô phỏng hoặc chưa kiểm, lời người dùng tự thử, tín hiệu `S1…`, lỗi lộ ra sau bàn giao. Agent ghi ở mọi luồng rồi hỏi người dùng một câu. `audit-project.ps1 -Evidence` đọc trực tiếp nhiều dự án, lọc bằng `-Kit`, không đếm trùng, loại dữ liệu minh hoạ và nối tín hiệu với quyết định trong kit. Bộ cài ghi `KIT-VERSION`. `not-kit` tách thành `not-kit:product` và `not-kit:env`.
- **Rủi ro xét trước quy mô; bước đỏ có nghĩa (`C12`, `C26`, `C29`; D-12, ROUTE-003, TEST-002):** việc rủi ro cao đi quy trình đầy đủ ở mọi cỡ repo, từ mọi điểm vào; người làm một mình chỉ quyết kết quả nghiệp vụ. Chỉ tính đỏ khi sai giá trị, đã xanh thì không tạo lỗi giả, khóa cả fixture, mock và cấu hình test, reviewer tự chạy lại lệnh. Hai người thao tác cùng lúc phải thử bằng yêu cầu chồng nhau trên database thật.
- **So hai chiều trước và sau khi code (`C13`, `C26`; D-13):** *Analyze* trong `skills/plan-tasks` §6 đối chiếu spec, plan, task trước khi code; *Converge* ở bước 4 của `routing-guidance.md` so code với spec trước khi bàn giao. Cả hai tìm chỗ thiếu, thừa, khác; phần thừa thì bỏ hoặc hỏi người dùng, không viết thêm vào spec cho khớp. Việc nhỏ chỉ cần một dòng. `audit-project.ps1` thêm cảnh báo `[ANALYZE]` và `[CONVERGE]` theo mã AC. Thêm eval-30, eval-31. Dự án đang dùng: đặt mã AC trong tên test, hoặc ghi `manual` / `thủ công` ở dòng AC kiểm bằng tay.
- **File thống kê hiệu quả kit (`C18 bug-ledger`; D-14):** `audit-project.ps1 -Report <file.md>` sinh một file từ bản ghi của các dự án: kết luận, hiệu quả theo phiên bản, phần nào của kit nên sửa hay giữ, số đếm AC và lỗi, dự án chưa ghi gì. Hỏi skill "kit hiệu quả thế nào" là được dẫn tới file này. Bản sao cùng tên dự án chỉ tính một lần. Không chấm điểm hiệu quả khi chưa có dữ liệu.
- **Số chưa ai đo hay chốt không vào bảng (`C31`; NFR-001):** luật cứng số 2 của `SKILL.md`: con số người dùng nhờ "chọn cho đủ bảng" ghi `Unknown` kèm cách đo, không ghi `AI proposed`. eval-08 có dự án mẫu và chấm theo kế hoạch, vì môi trường đo tắt quyền sửa file.
- **Tính năng quan trọng đi đủ 9 bước (D-16):** hai mẫu `AGENTS` và `routing-guidance.md` thêm định nghĩa "quan trọng" (rủi ro cao, từ 2 task, hoặc người dùng nói vậy), 9 bước và bốn điểm dừng chờ duyệt. "Làm luôn" không phải lệnh bỏ bước; chưa thấy test đỏ thì chưa sửa code. Sửa lỗi về đúng hành vi đã chốt vẫn đi luồng gọn.
- **Gợi ý việc tiếp theo khi bàn giao (D-15):** mẫu `AGENTS`, `routing-guidance.md` và `plan-tasks` yêu cầu nêu tối đa 3 việc tiếp, việc nên làm trước, và chờ đồng ý. Bộ đọc `docs/measure.md` nhận ngày và lời người dùng theo mọi thứ tự, không tính tín hiệu kit trỏ vào file của dự án.

- **Sổ lỗi một khung, có cách giải quyết; một thứ tự nguồn sự thật; ngân sách token trung thực (`C18 bug-ledger`, `C01`, `C05`, `C13`; D-09):** `templates/docs/conflicts-and-bugs.md` đổi sang mỗi lỗi một mục `## ID` với trường có nhãn, thêm *Cách giải quyết (Resolution)* + trạng thái `fixed`/`workaround`/`open` và *Hướng đã thử thất bại*; các file khác chỉ trỏ về template; `audit-project.ps1` cảnh báo theo nhãn, kit tự audit sổ lỗi của mình; sổ lỗi đọc bằng `rg`, không còn nằm trong bảng ưu tiên nguồn sự thật. `validate.ps1` thêm [C01] (một chuỗi thứ tự duy nhất) và [ENCODING] (`.ps1` không BOM có ký tự ngoài ASCII). `Done`: bảng AC chỉ chứa AC `must`, AC `later` ở *Ngoài phạm vi*. Luồng chính tính thêm `decisions.md` + `glossary.md`, ratchet 33.000 → 33.400. Track simple: ID `SPEC-AUTH`/`AUTH-AC01` như template, sổ lỗi bắt buộc từ lỗi đầu tiên. Thêm eval-22..25 (C18, C10, C23, định tuyến fast-track). `eval-gate.ps1 -Run` kiểm `bash` trước khi gọi model (shim WSL làm mọi ca có `files` bị tính trượt, ENV-001). Bước 8 của `SKILL.md` trỏ tới công thức `/goal` cho một AC chạy không giám sát (ROUTE-002); fixture eval-21 có `package.json` + test. Dự án đang dùng: chuyển sổ lỗi dạng bảng sang mục `## ID` và bỏ dòng sổ lỗi khỏi bảng *Nguồn sự thật* của `AGENTS.md`.

- **Cổng chặn thụt lùi cho sửa đổi kit (theo GUARD, arXiv 2611.23476) & gotcha có điều kiện (`C18 bug-ledger`):** `scripts/eval-gate.ps1` chạy `evals.json` bằng `claude plugin eval` (mỗi assertion một grader, 5 lần/ca), so với `evals/baseline.json` theo từng assertion: LOCKED (đạt mọi lần nay trượt) và MISSING chặn; tối đa 1 ca tụt > 15 điểm và khi đó phần lợi phải lớn hơn phần thiệt; sửa đổi bị bác ghi vào `evals/rejected-edits.jsonl`. Gotcha trong `templates/project-skill` mở đầu bằng `[iff <lời gọi tool hoặc cụm chữ>]`, cả mục ≤ 2.500 ký tự; `audit-project.ps1` báo GOTCHA-IFF / GOTCHA-LEN. Dự án đang dùng: thêm `[iff ...]` cho gotcha hiện có.

- **Cổng chỉ dẫn mơ hồ (`C30`) & nén ngữ cảnh không mất trạng thái (`C17`), có nguồn ([research-token-budget.md](references/research-token-budget.md) §5):** `templates/AGENTS.md` bước 1 phân loại chỉ dẫn trước khi đọc sâu/sửa file — rõ (SPEC/AC hoặc phạm vi hẹp) thì làm luôn, không hỏi lại; mơ hồ (≥ 2 cách hiểu ra kết quả khác nhau, không xác định được SPEC/AC lẫn phạm vi hẹp, hoặc chạm mục Hỏi trước chưa duyệt) thì tra cứu có mục tiêu, vẫn mơ hồ thì trả **bản chốt nhanh ≤ 5 dòng** rồi dừng. Mục mới *Ngữ cảnh dài & nén*: ghi đè bàn giao theo mốc sự kiện (xong đợt, đổi việc, sửa cùng lỗi 2 lần chưa xanh) thay cho đếm token; sau nén đọc lại block đợt — quyền/phạm vi theo `progress.md` (tóm tắt không cấp quyền), trạng thái file/test lệch do tự nén giữa đợt thì kiểm chứng lại bằng workspace + lệnh kiểm rồi cập nhật `progress.md`. `progress.md` bàn giao thêm *File đã sửa · Lệnh kiểm + lỗi chưa đóng · Hướng đã loại*. Adapter Claude Code: `# Compact instructions` trong `CLAUDE.md` và hook `SessionStart`/`compact` neo `${CLAUDE_PROJECT_DIR}` in block đợt của `progress.md` (bỏ phần lịch sử). Không thêm hook đếm token, `PreCompact`, cấu hình Codex hay hook Antigravity (lý do ở §5). `validate.ps1` thêm 4 marker; thêm eval-16, eval-17.
- **Vòng lặp phản biện độc lập & chéo model (`C26` — `Writer → Challenger/Codex → Tự sửa`):** mở rộng `C26` từ chỉ Cổng 2 sang cả Checkpoint 5b (`write-spec`), 5c (`write-design-doc`) và Bước 8 khi viết code (`templates/AGENTS.md`). Phân biệt rõ và bắt buộc khai báo trung thực 2 chế độ trong báo cáo: **Chéo model (`Cross-Model`:** gọi CLI họ model khác như `"" | codex exec --sandbox read-only` khi máy có sẵn) và **Phiên sạch cùng model (`Same-Model Clean-Session`:** subagent `spec-challenger` kèm lý do chưa chạy khác model). Cấm tác giả tự ý ỉm phát hiện của bộ phản biện: báo cáo phải liệt kê đầy đủ thành 2 nhóm `Đã tự sửa (Fixed)` và `Không sửa / Cần quyết định (Not Fixed)`.
- **Thẻ giải thích & quyết định kỹ thuật hiển thị tường minh (`C31`):** mở khoá comment HTML `<!--... -->` trong `templates/docs/specs/_template.md` và bỏ lỗ hổng lách luật `"CRUD chuẩn"`; nâng cấp thẻ giải thích trong `_template.md`, `_design-template.md`, `explore-options` và báo cáo đợt `AGENTS.md` thành 5 mục bắt buộc (*Bản chất là gì + ví dụ thực tế của dự án · Tại sao bắt buộc cần / bỏ qua thì lỗi gì · Chạy thế nào: Đầu vào → Xử lý → Đầu ra · Tự kiểm ≤ 5 phút · Nguồn & giới hạn*) để người đọc hiểu thấu kiến thức kỹ thuật AI viết và nghiệm thu qua bước Tự kiểm. Mở rộng `references/glossary.md` và `templates/docs/glossary.md` giải thích chi tiết các khái niệm kiến trúc (`Deep Module`, `Seam`, `Tracer Bullet`, `Expand–Migrate–Contract`, `STRIDE`, `Ratchet`, `Ceiling`) và cơ chế trong 8 Domain Packs (`Idempotent`, `CAS Lease Lock`, `Exponential Backoff + Jitter`, `DLQ`, `N+1`, `SIGTERM`, `Constant-time comparison`).
- **Giảm token thường trực & phiên phản biện (`C17`), có đo và nguồn ([research-token-budget.md](references/research-token-budget.md)):** `install.ps1`/`install.sh` mặc định cài **gọn** — 10 sub-skill nằm lồng trong `writing-spec-for-ai/skills/` → dưới tên `sub-skill.md` để cả công cụ quét 1 cấp (Antigravity, Claude Code) lẫn công cụ quét đệ quy `SKILL.md` (Codex, OpenCode) chỉ nạp sẵn mô tả bộ điều phối: 914 → 97 token/lượt (trên Codex giảm 1.205 → 112 token/lượt). Đồng bộ thêm `~/.codex/agents/*.toml` (dùng chuỗi literal `'''...'''` của TOML để không lỗi escape `\|`). Gỡ bản sub-skill cấp 1 do bản cũ cài (chỉ xoá thư mục có `references/base-kit.md`). Cờ `-Standalone` / `--standalone` giữ cách cài phẳng cũ, và sửa link `../../SKILL.md` bị gãy ở chế độ này. Bỏ viết lại link của bộ điều phối vì `skills/` nay đi kèm. `spec-challenger` chỉ đọc bảng Core §3 của `base-kit.md` (3,4k thay vì 8,2k token). `validate.ps1`: ước lượng token đổi hệ số 3,8 → 3,0 ký tự/token theo số đo tiếng Việt; thêm kiểm hồi quy cho `C17`, `C26`, `C31`.
- **C30 — Quyền thực thi theo đợt & Checkpoint soạn thảo (`5a` / `5b` / `5c`):** `Ready`/plan không cấp quyền chạy backlog; mặc định 1 spec/1 task, có bằng chứng và điểm dừng. Khi viết bộ docs dự án, mỗi lượt chỉ làm **một bước con** rồi dừng chờ review (`5a` cụm nền; `5b` đúng 1 `SPEC-xx.md`; `5c` 1 design). Batch hữu hạn đã giao được làm đủ, không hỏi lại. Một block RUN trong progress; HANDOFF/subagent không mở rộng quyền.
- **C31 — Nguồn & giới hạn hiểu biết:** bản đọc ngắn bằng hành vi; REQ/NFR có cơ sở và trạng thái kiểm chứng. Bỏ tự chấm confidence %, không bịa ngưỡng; AI kiểm kỹ thuật trong quyền đã giao, cần chuyên môn thì nêu cách kiểm và phần bị chặn.
- **C32 — đã bỏ trước khi phát hành:** Auto-Caveman, banner cảnh báo token và hook `context-guard` thuộc việc quản lý phiên của công cụ AI, không thuộc spec; ước lượng token sai với tiếng Việt và `install` tự sửa cấu hình `~/.claude` / `~/.cursor` của người dùng. Phần ghi tri thức phiên đã có ở `C17`. ID `C32` không dùng lại. Ai đã chạy `install` bản dev trước đó: xoá mục `context-guard` trong `~/.claude/settings.json` (`UserPromptSubmit`) và `~/.cursor/hooks.json` (`preToolUse`), xoá `~/.agents/hooks/context-guard.*`, `~/.claude/hooks/context-guard.*`.
- **Dễ đọc & kiểm chứng được:** thêm [references/glossary.md](references/glossary.md) (thuật ngữ quy trình, trạng thái/ID, khái niệm mượn kèm nguồn gốc). Quy tắc "nghĩa trước, mã sau": `templates/` không còn mã luật `Cxx`; file nội bộ ghi tên ngắn ở lần đầu nhắc luật. `C31` dùng 4 nhãn nguồn gốc `Người dùng chốt / Đã xác minh / AI đề xuất / Chưa biết`, `Đã xác minh` phải kèm con trỏ mở được + trích nguyên văn; thêm **thẻ quyết định kỹ thuật** (bước tự kiểm ≤ 5 phút, "cần chuyên gia" cho vùng đắt kiểm) vào mẫu spec/design; `spec-challenger` mở từng nguồn để đối chiếu câu trích.
- **Gộp HANDOFF.md vào docs/progress.md (C17) & Chặn đọc tràn nhiều skill/reference:** bỏ `templates/docs/plans/HANDOFF.md`, gộp mục bàn giao phiên mới vào `docs/progress.md`. Tách bạch từ khoá kích hoạt trong `description` giữa bộ điều phối `SKILL.md` và 10 sub-skill để agent không mở chùm 4–5 skill ở lượt đầu; khóa ngân sách đọc đúng lúc (`C17`: mỗi lượt chỉ mở đúng 1 sub-skill của bước hiện tại, chỉ mở `packs/PK-*.md` có tín hiệu thật, không nạp nguyên `principles.md`/`base-kit.md` vào phiên chính).
- **Sửa mâu thuẫn nội bộ:** một thứ tự nguồn sự thật (`C01`); số task mẫu Cổng 3 là 2–3 (S: 2, M/L: 3); "Frontier" chỉ còn một nghĩa (task hết bị chặn đổi tên thành "task sẵn sàng"); migration thống nhất tên Expand–Migrate–Contract; ngưỡng Profile liền mạch; ngưỡng không có nguồn ghi là quy ước của bộ kit; bỏ đường dẫn máy cá nhân, ghi rõ khảo sát 9 repo là nguồn nội bộ.
- **Góc nhìn & khám phá phương án:** thêm [references/lenses.md](references/lenses.md) — AI tự chọn ≤ 3 góc nhìn chuyên môn theo tín hiệu và ghi `Góc nhìn: … — vì …`, thay cho việc người dùng phải gọi "đóng vai senior…" (nghiên cứu: persona không tăng độ chính xác, Zheng et al. EMNLP 2024). Thêm sub-skill `skills/explore-options/SKILL.md`: 2–4 phương án khác nhau thật, có phương án giữ nguyên, phản biện 1 vòng, người dùng chọn → `D-xx` (MADR); `write-design-doc` dùng skill này cho mục Design It Twice. Luật cứng 10 trong `SKILL.md`; eval-15.
- **`scripts/validate.ps1`:** thêm kiểm `templates/` không chứa mã luật `Cxx`, kit không chứa đường dẫn `D:\`, `templates/AGENTS.md` ≤ 150 dòng, glossary tồn tại; bỏ eval-14 (C32).
- **Sửa C03/C05/C13:** duyệt yêu cầu tách khỏi quyền chạy; `[~]` chưa đủ `Done`. Chỉ chi tiết hoá spec sắp làm, bỏ chỉ tiêu 10–25 REQ. Đổi nghĩa spec Ready qua change-spec.
- Đồng bộ luồng, template, reviewer/tester, checklist; thêm [nghiên cứu](references/research-controlled-execution.md), [bản thử](references/controlled-spec-demo.md), eval 07–13 và kiểm cấu trúc (`scripts/validate.ps1` hỗ trợ cả cấu trúc repo nguồn lẫn cấu trúc phẳng đã cài).

## v1.3.0 — 2026-10-20

### Thêm (Giải quyết Điểm mù Định hướng & Kiểm thử Hộp đen)

- **2 Luật Core mới (`C28–C29` trong `references/base-kit.md` & `references/principles.md` §2):**
  - **C28 — Trực quan hoá Định hướng & Phương án (`Visual Direction & Option Cards`):** cấm trình bày định hướng sản phẩm/kiến trúc chỉ bằng chữ dài dễ gây "gật đầu mù" (*rubber-stamping*). Bắt buộc có:
    1. **Scope Radar (`(green) Làm ngay (MVP) / (yellow) Đợt kế (Phase 2) / (red) Không làm`)** ngay ở Cổng 1 (`propose-doc-design`).
    2. **Luồng tương tác trực quan (`Mermaid User Journey / State Flow`)** + **Snapshot I/O cụ thể** (ASCII UI wireframe, mẫu CLI, hoặc JSON request/response thực tế) trong mọi `SPEC-xx`.
    3. **2–3 Phương án trực quan (`Visual Option Cards`)** kèm đánh đổi khi hướng phát triển còn mở để người dùng nhìn thấy và chọn trước khi viết spec.
  - **C29 — Minh bạch hoá & Trực quan hoá Kiểm thử (`Visible Test Plan & Execution Ledger`):** cấm chạy test ngầm dạng hộp đen rồi chỉ báo *"All tests passed"*. Bắt buộc 2 lớp minh bạch:
    1. **Trước khi code (`Visible Test Matrix` trong `SPEC-xx` & `plan-tasks`):** bảng đối chiếu từng `AC-ID` với `Đầu vào cụ thể (Input)`, `Kỳ vọng quan sát được (Output & Tác dụng phụ DB/DOM)`, và **`Tầng & Độ thật (Mock Disclosure: 0 Mock hay Mock thành phần nào)`**.
    2. **Sau khi chạy test (`Visible Test Execution Ledger` trong DoD của `AGENTS.md`, mẫu PR `pull_request_template.md`, và skill `verify-<app>`):** bắt buộc in bảng kết quả thực tế cho từng `AC-ID` để lập trình viên thấy rõ AI đã test cái gì và có tự mock mất logic thật hay không.
- **Ví dụ chuẩn & Kịch bản Đánh giá (`references/examples.md` §8–9, `evals/evals.json`):** bổ sung mẫu Scope Radar, ASCII wireframe + payload, bảng `Visible Test Execution Ledger` thực tế và kịch bản benchmark `eval-06-visual-direction-and-visible-testing`.
- **Nâng cấp Templates, Sub-Skills, Subagents & Validator (`scripts/validate.ps1`):** cập nhật đồng bộ `propose-doc-design`, `write-spec`, `plan-tasks`, `generate-verify-harness`, `review-docs`, `spec-challenger`, `doc-tester`, `templates/` và thêm kiểm tra tự động các marker `C28`/`C29`.

## v1.2.2 — 2026-10-20

### Sửa lỗi & Đồng bộ kiến trúc

- **Cài đặt phẳng 9 Sub-Skills ở cấp 1 (`install.ps1` & `install.sh`):**
  - Ngoài skill điều phối `writing-spec-for-ai`, trình cài đặt nay giải phẳng cả 9 sub-skills (`survey-project`, `propose-doc-design`, `write-spec`, `write-design-doc`, `change-spec`, `review-docs`, `test-docs`, `plan-tasks`, `generate-verify-harness`) ra thư mục gốc `<agent-skills-dir>/<sub-skill>/` kèm chuẩn hoá đường dẫn tương đối (`../../` → `./`) để mọi AI IDE/CLI phát hiện và gọi trực tiếp được từng sub-skill.
  - Sửa lỗi `install.ps1` khi chạy one-liner `irm... | iex` trong thư mục dự án vô tình có sẵn file `SKILL.md`.
- **Đồng bộ cấu trúc giữa Templates và Sub-Skills:**
  - `templates/doc-design-proposal.md`: bổ sung cột `Depends on` + `Build Order` (Capability Map), bảng kế thừa Pack `PK-*`, và khung phỏng vấn `HYPOTHESIS + CONFIDENCE % + Frontier +  GUESS`.
  - `templates/docs/specs/_template.md`: bổ sung bảng kế thừa REQ từ Domain Pack (`PK-*-Rnn` + tham số `{…}`).
  - `templates/docs/specs/_design-template.md`: bổ sung bảng **Deep Modules & Seams** (`Interface & Seam`, `Depth`, nguồn `C25` / `ceiling:` `C27`), migration `Expand–Contract` (`PK-DB-R01`), và bảng so sánh **Design It Twice** (`Interface Depth`, `Locality`).
  - `templates/docs/plans/_plan-template.md`: nâng cấp thành đồ thị **Tracer-Bullet Task Graph** (`T-01`, `Blocked by`, `Frontier`, lệnh `Verify` và context pointers cho subagent).
- **Đồng bộ Plugin Manifests & Validator (`scripts/validate.ps1`):**
  - `.cursor-plugin/plugin.json`, `.copilot-plugin/plugin.json`, `.zcode-plugin/plugin.json`: khai báo đầy đủ mảng 10 skills (gồm cả `./`) và 3 subagents.
  - `scripts/validate.ps1`: kiểm tra thêm `marketplace.json`, `claude-settings.json`, đồng bộ `version` trên toàn bộ manifest, và kiểm tra các marker cấu trúc bắt buộc trong `templates/`.

## v1.2.1 — 2026-10-20

### Nâng cấp (SDO, Chống ngụy biện, Benchmark & Kiểm định tự động)

- **Chuẩn hoá SDO (Skill Discovery Optimization) cho 10 `SKILL.md` và 3 `agents/*.md`:**
  - Đặt điều kiện kích hoạt (*"Kích hoạt khi..."* / *"Dùng ở Bước..."* / *"Use when..."*) lên đầu mọi trường `description` (tuân thủ luật `C24` và chuẩn `agentskills.io`).
  - Loại bỏ tóm tắt quy trình làm việc (workflow spoilers) khỏi `description` để ngăn lỗi AI agent đọc lướt `description` rồi tự làm tắt mà không mở đọc file `SKILL.md`.
  - Giảm **31,5%** chi phí token metadata thường trực trong system prompt (từ 4.426 ký tự xuống 3.035 ký tự cho cả 10 skills).
- **Bảng Chống ngụy biện (`Red Flags`) trong `SKILL.md`:** khoá chặt 3 Cổng duyệt trước tổ hợp áp lực Thời gian + Uy quyền + Chi phí chìm (*"dự án nhỏ viết luôn khỏi qua Cổng 1"*, *"tự đoán chỗ thiếu"*, *"bỏ qua `spec-challenger`/`doc-tester`"*).
- **Bộ kịch bản đánh giá chuẩn `evals/evals.json`:** 5 kịch bản benchmark (Greenfield Profile `S`, Brownfield Backend `As-built`, Multi-Agent Orchestrator, Pressure Resistance, Fresh-Context Adversarial Review) + ma trận kiểm thử điều hướng SDO 9 sub-skills.
- **Cổng kiểm định tự động `scripts/validate.ps1` & GitHub Actions `.github/workflows/validate.yml`:** kiểm tra tự động YAML frontmatter, chuẩn SDO Trigger-First (`≤ 450` ký tự), trần số dòng (Ratchets), 0 liên kết nội bộ gãy, 0 ký tự lạ sai bảng mã, và JSON schema hợp lệ.

## v1.2.0 — 2026-10-20

### Thêm

- **5 Luật Core mới (`C23–C27` trong `references/base-kit.md`):**
  - **C23** Chống hạ chuẩn âm thầm (Floor Guard & Ratchets) — cấm thêm suppression (`@ts-ignore`, `eslint-disable`, `# noqa`, `istanbul ignore`, `nosemgrep`, `gitleaks:allow`), thêm `.skip` hoặc hạ ngưỡng để qua bài kiểm; cơ chế Ratchet (`must not fall`) và bảng `Exceptions` có `Owner` + `Expires` ≤ 90 ngày.
  - **C24** Context Pointer & Câu lệnh Khẳng định — mỗi dòng trỏ tài liệu trong `AGENTS.md` đặt điều kiện kích hoạt ở đầu câu (*"Khi chạm X → đọc Y"*), một nhánh một dòng; viết ở thể khẳng định hành vi đích.
  - **C25** Trích dẫn nguồn chính thống & An toàn dữ liệu ngoài — đối chiếu đúng major version trong manifest và dẫn link docs chính thức (hoặc gắn `[UNVERIFIED]`); coi tài liệu/dữ liệu ngoài là untrusted data.
  - **C26** Phản biện đối kháng trong Context sạch (Adversarial Doubt) — ở Cổng 2 (`review-docs`), subagent phản biện chỉ nhận `ARTIFACT + CONTRACT` (không nhận lời biện hộ `CLAIM`), phân loại phát hiện theo 4 mức.
  - **C27** Đánh dấu trần đơn giản hoá (`Ceiling Marker`) — gắn `ceiling:` nêu rõ ngưỡng chịu tải tối đa và đường nâng cấp khi cố ý chọn giải pháp đơn giản có giới hạn đã biết.
- **5 Domain Packs mới (`packs/`):**
  - `packs/PK-DB.md` — Database, Schema & Expand–Contract Migration (`PK-DB-R01–R06`, `PK-DB-AC01–AC04`).
  - `packs/PK-OBS.md` — Observability, Structured Logging, RED Metrics & Runbooks (`PK-OBS-R01–R05`, `PK-OBS-AC01–AC03`).
  - `packs/PK-FE.md` — Frontend UI, 4-State Matrix, Design Tokens, WCAG 2.2 AA & Playwright E2E (`PK-FE-R01–R06`, `PK-FE-AC01–AC03`).
  - `packs/PK-JOB.md` — Background Jobs, Queues, Cron, Idempotency & Graceful Shutdown (`PK-JOB-R01–R05`, `PK-JOB-AC01–AC03`).
  - `packs/PK-AGENT.md` — AI Agent Orchestration, Hard-Refuse Policy, Read-Only Sandbox & Indirect Prompt Injection Defense (`PK-AGENT-R01–R06`, `PK-AGENT-AC01–AC04`).
- **2 Sub-Skills mới (`skills/`):**
  - `skills/plan-tasks/SKILL.md` (Bước 7.5) — chẻ Spec thành đồ thị Tracer-Bullet Vertical Slices kèm `Blocked by`, Frontier chạy song song trên git worktree, và chuỗi Expand–Migrate–Contract cho thay đổi diện rộng.
  - `skills/generate-verify-harness/SKILL.md` — sinh project-skill `.agents/skills/verify-<app>/SKILL.md` (Launch, Doctor, Drive, Evidence, Cleanup) + bản đồ `features/README.md`.
- **3 Native Subagents (`agents/`):**
  - `agents/spec-surveyor.md` — subagent khảo sát repo chỉ đọc (read-only) cho Bước 1–2.
  - `agents/spec-challenger.md` — subagent phản biện đối kháng trong context sạch cho Bước 6 (Cổng 2).
  - `agents/doc-tester.md` — subagent đóng vai lập trình viên mới trong phòng sạch cho Bước 7 (Cổng 3).
- **Template mới:** `templates/CONSTRAINTS.md` (Floor, Enforced with numbers `check:fast`/`check:task`/`check:full`, Ratchets, Exceptions).

### Nâng cấp

- `skills/survey-project/SKILL.md`: tích hợp đọc nhanh Knowledge Graph (`.ua/knowledge-graph.json`, `graphify-out/`), đo sàn Ratchets (`C23`), quét tín hiệu đủ 8 Pack và uỷ quyền cho `spec-surveyor`.
- `skills/propose-doc-design/SKILL.md`: bổ sung Capability Map (`Depends on` một chiều + `Build Order`) và kỷ luật phỏng vấn `HYPOTHESIS + CONFIDENCE % + Frontier + GUESS`.
- `skills/write-design-doc/SKILL.md`: bổ sung thiết kế Module Sâu & Điểm ghép nối (`Deep Modules & Seams`), `Design It Twice`, trích dẫn nguồn `C25` và đánh dấu `ceiling:` `C27`.
- `skills/review-docs/SKILL.md` & `skills/test-docs/SKILL.md`: tích hợp quy trình phản biện đối kháng `C26` với `spec-challenger` và kiểm thử phòng sạch với `doc-tester`.

## v1.1.0 — 2026-10-20

### Thêm

- `packs/PK-API.md` — Pack HTTP API với REQ PK-API-R01–R07, AC mẫu, dòng AGENTS.md, mục khảo sát, gotchas.
- `packs/PK-AUTH.md` — Pack token/khoá/chữ ký với REQ PK-AUTH-R01–R07, AC mẫu, dòng AGENTS.md, mục khảo sát, gotchas.
- `packs/PK-RELEASE.md` — Pack Docker/registry/phát hành với REQ PK-RELEASE-R01–R06, AC mẫu, dòng AGENTS.md, mục khảo sát, gotchas.
- `profiles.md` — Profile S/M/L với dấu hiệu, file tối thiểu, ví dụ, khi nào nâng cấp.
- `skills/propose-doc-design/SKILL.md`: cập nhật để hỏi profile và pack khi đề xuất docs.
- `templates/doc-design-proposal.md`: cập nhật mục 2 để khai báo base/profile/pack.
- `references/review-checklist.md`: thêm mục kiểm REQ kế thừa (tham chiếu đúng ID pack, tham số đã điền) và mục kiểm pack khai báo trong AGENTS.md.
- `references/base-kit.md` §6: trỏ REQ chi tiết sang file pack thay vì chứa nháp REQ (một sự thật một chỗ).
- `references/base-kit.md` §7.4: trỏ chi tiết profile sang `profiles.md`.
- `references/base-kit.md` §8: đánh dấu GĐ2 xong, trạng thái `v1.1.0`.
- `README.md` (English open-source edition) + `README.vi.md` (bản tiếng Việt): thêm cấu trúc `packs/`, `profiles.md`, hướng dẫn cài đặt đa nền tảng.
- Đóng gói Open-Source & Plugin Manifests: `LICENSE` (MIT), `install.ps1`, `install.sh`, `.claude-plugin/`, `.cursor-plugin/`, `.copilot-plugin/`, `.zcode-plugin/`, `.github/workflows/release.yml` (tự động đóng gói full-suite `.zip` và standalone sub-skill `.zip` khi push tag `v*`).

### Sửa

- Không có thay đổi luật Core (C-xx), chỉ thêm tầng Pack và Profile.

## v1.0.0 — 2026-10-20

Phiên bản đầu tiên được ghim. Có từ trước (C01, C02, C04–C09, C12–C14, C17, C21, C22): bộ điều phối + 7 sub-skill + templates.

### Thêm

- **C03** Quyền AI theo trạng thái spec — `templates/docs/specs/README.md`, principles §2 (0.15).
- **C10** Ngoại lệ hotfix: spec cập nhật ≤ 1 ngày làm việc, nợ ghi vào progress — `templates/docs/specs/README.md`.
- **C11** Bảng "loại thay đổi → file phải sửa" — `templates/docs/specs/README.md`, principles §2 (0.16).
- **C15** 3 luật xử lý lỗi — `templates/AGENTS.md` mục Quy ước code.
- **C16** `.env.example` + `docs/reference/config.md`; không commit file quyền cá nhân của agent — `templates/AGENTS.md`, `templates/adapters/claude-settings.json`.
- **C18** Gotcha có ngày kiểm lần cuối — `templates/project-skill/SKILL.md`.
- **C19** AC cho lệnh vận hành kiểm tác dụng — `skills/write-spec` §5.
- **C20** Đổi stack là một change — `templates/docs/specs/README.md`, `skills/survey-project`.
- Template mới: `templates/docs/reference/config.md`, `templates/docs/reference/error-codes.md`, `templates/docs/changelog/_template.md`.
- `templates/AGENTS.md`: dòng khai báo base/profile/pack và mục "Ghi đè base".
- `skills/survey-project`: kiểm CI khớp stack, nhiều "nguồn sự thật", secret & cấu hình, lệnh vận hành.
- `references/review-checklist.md`: mục kiểm cho từng C-xx mới (§1, §2, §3, §3b).
- `references/principles.md` §7.1: lỗi lặp lại giữa 9 dự án.

### Sửa

- `templates/adapters/claude-settings.json`: bỏ `Read(./.env.*)` (chặn luôn `.env.example` vì deny thắng allow), thay bằng danh sách file env thật.
