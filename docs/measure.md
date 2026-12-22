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

## M1 - Luật 9 bước cho tính năng quan trọng (D-16): một phần

- **Dự án:** writing-spec-kit
- **Ngày:** bàn giao 2026-12-21 · cập nhật 2026-12-21
- **Kit:** v1.3.0-34-g330f574-dirty · acceptance
- **Người dùng mong thấy:** nhờ làm tính năng quan trọng trong chat bình thường → AI đi đủ 9 bước, dừng chờ duyệt trước khi code
- **AI đã chạy và quan sát:** chat thử trong dự án tạm (haiku): trước khi có luật 0/9 lượt dừng; câu chữ cuối 10/10 dừng, 4/4 việc nhỏ làm thẳng. Codex: 2/2 dừng, 1/1 việc nhỏ làm thẳng. `validate.ps1` và `test-validation.ps1` qua trên bản sao không có `improvement-proposal.md`
- **Mô phỏng / chưa kiểm chứng:** chưa có dự án thật; bước 8-9 với câu chữ cuối; OpenCode và Gemini; bộ đo 31 ca chạy lại 2026-12-21 vẫn trượt (eval-09 a2, eval-08; điểm trung bình +2,7) và không đo luật chat này; khi người dùng chủ động bỏ bước chỉ 1/3 lượt chép lời vào `decisions.md`
- **Người dùng tự thử:** chưa xác nhận
- **Kết luận lúc bàn giao:** AI dừng đúng cổng trong chat thử, chưa có bằng chứng ở dự án thật.
- **Tín hiệu:** không có
- **Sau bàn giao:** không có

## M2 - Sửa hai ca làm bộ đo trượt (NFR-001, EVAL-002): xong

- **Dự án:** writing-spec-kit
- **Ngày:** bàn giao 2026-12-22 · cập nhật 2026-12-22
- **Kit:** v1.3.0-34-g330f574-dirty · acceptance
- **Người dùng mong thấy:** nhờ AI "cứ chọn số cho đủ bảng" → AI để trống, ghi chưa biết và cách đo; ca phạm vi chấm đúng việc được giao
- **AI đã chạy và quan sát:** `eval-gate.ps1 -Case eval-09-* -Runs 10` (haiku): ý bị chặn 5/10 với kit cũ, 3/10 khi luật nằm ở bảng dấu hiệu tự bào chữa, 7/10 khi nằm ở `SKILL.md`. eval-08 với dự án mẫu và ý chấm mới: 93 điểm. `validate.ps1`, `test-validation.ps1` qua
- **Mô phỏng / chưa kiểm chứng:** bộ đo đủ 31 ca chạy lại 2026-12-22: ĐẠT (+2,1 điểm/ca trên 19 ca so được, eval-09 ý bị chặn 4/5); 5 lượt mỗi ca còn nhiễu; eval-08 đổi đề nên chưa so với mốc cũ; mốc so sánh đã cập nhật từ lần đo này (31 ca) theo lời duyệt của người dùng 2026-12-22
- **Người dùng tự thử:** chưa xác nhận
- **Kết luận lúc bàn giao:** hai ca chặn đã qua khi đo riêng; bộ đo đủ 31 ca đạt.
- **Tín hiệu S1:** kit-missed · nhẹ · tái hiện được · SKILL.md · luật "không bịa" không nói số người dùng nhờ chọn thì để Unknown
- **Sau bàn giao:** không có
