# AGENTS.md — writing-spec-for-ai

Repo này chứa skill `writing-spec-for-ai` (bộ điều phối) cùng các skill phụ trợ cho người mới. Dogfood chính bộ docs mình tạo ra.

## Cấu trúc

- `SKILL.md` — entry point, bộ điều phối 3 cổng (chỉ 65 dòng, không thêm logic vào đây)
- `skills/` — sub-skills của bộ điều phối + skill người mới (`auto-guide`, `writing-spec-simple`, `idea-to-spec`, `fast-track`)
- `agents/` — subagent definitions (`spec-surveyor`, `spec-challenger`, `doc-tester`)
- `references/` — core laws `C01–C31`, principles, glossary, examples
- `templates/` — mẫu `AGENTS.md`, `CONSTRAINTS.md`, spec, decisions, progress
- `profiles.md` — cấu hình theo quy mô dự án (XS/S/M/L)
- `docs/` — research, phân tích, evaluation logs
- `scripts/` — health check, evaluation checklist
- `packs/` — skill packs mở rộng (API, DB, auth, observability...)

## Skill loading rules (chống tràn context)

- Mỗi lượt chỉ mở **1 file `SKILL.md`** của bước đang làm; cấm đọc trước bước sau.
- Frontmatter YAML (`description`, `trigger_phrases`, `do_not_use`) là tầng luôn nạp — giữ < 100 token.
- `SKILL.md` giữ < 500 dòng; nội dung dài → `references/`; mẫu tái dùng → `templates/`; tác vụ có đáp án đúng → `scripts/`.
- Skills hot (~39) tự nạp; skills cold tra bằng `skillctl search <keyword>`, bật bằng `skillctl add`, gỡ bằng `skillctl remove`. Không đưa skill vào hot tier chỉ để dùng một lần.
- Routing: `auto-guide` là bộ định tuyến duy nhất; `references/guides/` (starter-guide, cheat-sheet) chỉ là tài liệu tham khảo, không phải skill.

## Verify

```bash
bash scripts/skill-health-check.sh   # validate license, When-NOT-to-use, cấu trúc
```

Sửa hành vi skill (SKILL.md, sub-skill, references, packs): trước khi đề xuất, chạy `scripts/audit-project.ps1 -Root <thư mục dự án> -Report <thư mục dự án>\kit-stats.md` để lấy bằng chứng từ dự án thật (cách quyết định: `references/kit-evidence.md`) và đọc `evals/rejected-edits.jsonl` (12 dòng cuối) để không lặp sửa đổi đã bị bác. Trước khi commit, chạy `powershell -File scripts/eval-gate.ps1 -Run -Promote -Note "<IMP-xx: sửa gì>"` (gọi model, tốn phí). FAIL: sửa ca LOCKED/REGRESSED trước, ca UNSOLVED là mục tiêu kế tiếp.

## Quy ước

- Một sự thật một chỗ: file khác trỏ bằng link/ID, không copy nội dung.
- Không bịa requirement; mơ hồ → `[CẦN LÀM RÕ]`.
- File `templates/` không chứa mã luật `Cxx`; file gốc dùng ID luật.
