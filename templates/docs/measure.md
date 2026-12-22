# Kết quả dùng bộ kit (`measure.md`)

> Agent ghi **một mục `## <mã mốc>`** khi bàn giao một mốc, kết thúc dự án hoặc dừng giữa chừng. Lần sau cùng mốc thì sửa mục cũ, không thêm mục mới. Cuối dự án dùng lại các mốc đã ghi, không chép lại.
>
> Ngắn: tối đa ~15 dòng một mục. Chỉ ghi lệnh, kết quả và đường dẫn. Không chép secret, dữ liệu khách hàng, log dài hay mã nguồn.
>
> **Ba loại kết quả không trộn vào nhau:** AI đã chạy và quan sát · người dùng xác nhận đã tự thử · chưa kiểm chứng. Dòng *Người dùng tự thử* chỉ đổi khi có câu trả lời thật, chép nguyên văn trong ngoặc kép. Im lặng, "ok" chung chung hay lời duyệt spec không phải là đã thử.
>
> Ghi xong, hỏi người dùng đúng một câu: **"Bạn thử bước nào, thấy gì, còn vướng gì?"**
>
> **Phiên bản kit:** chép nguyên văn file `KIT-VERSION` nằm cạnh `SKILL.md` của bộ kit. Không có file đó thì ghi `chưa xác định`, không suy từ số phiên bản trong README.
>
> **Tín hiệu** (mỗi vấn đề một dòng `S1`, `S2`…, hoặc `không có`): loại · mức · độ chắc · file của kit · một câu.
> Loại: `kit-missed` hướng dẫn của kit thiếu hoặc sai · `kit-ignored` kit có luật nhưng bị bỏ qua · `kit-caught` kit giúp chặn lỗi · `not-kit:product` lỗi của sản phẩm, không do hướng dẫn · `not-kit:env` lỗi môi trường. Mức: `nặng` (mất dữ liệu, sai tiền, lộ thông tin, báo xong khi chưa xong) hoặc `nhẹ`. Độ chắc: `tái hiện được` (có lệnh hoặc bước lặp lại) hoặc `phỏng đoán`.
>
> **Lỗi phát hiện sau bàn giao:** thêm dòng *Sau bàn giao* có ngày và mã lỗi trong `conflicts-and-bugs.md`, thêm tín hiệu mới nếu có, đổi ngày cập nhật. Giữ nguyên *Kết luận lúc bàn giao*.
>
> Xem nhiều dự án cùng lúc: `scripts/audit-project.ps1 -Root <thư mục chứa các dự án> -Evidence` của bộ kit.

## M1 - <tên mốc>: <xong | một phần | dừng giữa chừng>

- **Dự án:** <mã ngắn cố định, vd. lesson-app; không dùng tên khách hàng>
- **Ngày:** bàn giao <YYYY-MM-DD> · cập nhật <YYYY-MM-DD>
- **Kit:** <nội dung KIT-VERSION | chưa xác định> · <acceptance | fast-track | simple | full>
- **Người dùng mong thấy:** <đầu vào → kết quả, theo ví dụ đã chốt>
- **AI đã chạy và quan sát:** <lệnh → kết quả thật · đường dẫn test hoặc commit của dự án>
- **Mô phỏng / chưa kiểm chứng:** <phần dùng mock, phần chưa chạy, vì sao>
- **Người dùng tự thử:** chưa xác nhận <!-- có trả lời: 2026-12-20 · đạt | không đạt · "nguyên văn câu trả lời" -->
- **Kết luận lúc bàn giao:** <một câu, không sửa về sau>
- **Tín hiệu S1:** <kit-missed | kit-ignored | kit-caught | not-kit:product | not-kit:env> · <nặng | nhẹ> · <tái hiện được | phỏng đoán> · <file của kit> · <một câu>
- **Sau bàn giao:** không có <!-- có lỗi: 2026-12-22 · BUG-03 · một câu -->
