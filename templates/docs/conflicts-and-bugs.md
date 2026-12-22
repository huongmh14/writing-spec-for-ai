# Sổ tay Lỗi, Xung đột Hợp đồng & Bài học Lịch sử (`conflicts-and-bugs.md`)

> Mục đích: ghi **mọi** lỗi thực tế (bug/hotfix/revert) và xung đột hợp đồng liên module/repo (Enum DB, API route, Port, Schema, giới hạn phần cứng/UI) để AI Agent và Reviewer không lặp lại lỗi cũ, và làm nguồn cho kiểm tra cơ học (`Gate 0`) cùng test hồi quy.
>
> Cách đọc: không đọc cả file; trước khi sửa một vùng, chạy `rg -n "<file|module|enum>" docs/conflicts-and-bugs.md` rồi chỉ mở mục khớp.
>
> Cách ghi: mỗi lỗi **một mục `## ID`** theo khung dưới, thêm trước khi báo xong đợt (nghĩa các tín hiệu bộ kit: đầu file `measure.md`; lỗi lộ ra sau bàn giao thì thêm cả dòng *Sau bàn giao* ở đó). Sửa dứt điểm một mục `workaround`/`open` thì cập nhật mục cũ, không thêm mục mới. `scripts/audit-project.ps1` của bộ kit cảnh báo mục thiếu commit, tín hiệu, lệnh kiểm hoặc cách giải quyết.

## BUG-01 - <tiêu đề ngắn>: <fixed | workaround | open>

- **Ngày / Commit:** <YYYY-MM-DD> · `<sha>` (hoặc `no commit: <lý do>`)
- **Phân loại · Vùng file:** <Enum | API | DB | Port | UI | Logic> · `<path/to/file>`
- **Triệu chứng:** <chuyện gì đã xảy ra, xung đột với cái gì>
- **Nguyên nhân gốc:** <vì sao AI/người viết gây lỗi>
- **Cách giải quyết (Resolution):** <đã sửa gì, ở file/hàm/cấu hình nào>; `workaround`/`open` ghi phần còn lại + link issue
- **Hướng đã thử thất bại (Failed attempts):** <cách đã thử, vì sao không được> hoặc `không có`
- **Dấu hiệu trong diff (Smell) · Hợp đồng đúng:** <mẫu code/cấu hình sai> · <SPEC-xx / D-xx / file SQL / OpenAPI>
- **Lệnh kiểm (Check, 0 token):** `<lệnh grep / test / lint chặn lỗi này>`
- **Kiểm lần cuối:** <YYYY-MM-DD>
- **Tín hiệu bộ kit:** <kit-missed | kit-ignored | kit-caught | not-kit:product | not-kit:env> · <fast-track | simple | full> · <nội dung KIT-VERSION | chưa xác định>
