# AGENTS.md — <tên dự án>

> Base: writing-spec-for-ai <phiên bản: nội dung file KIT-VERSION> · Profile: <XS | S | M | L> · Pack: <PK-… hoặc "không">

<2–4 câu: hệ thống làm gì, cho ai. Stack: <framework + major version>, <DB>, <FE>. Phiên bản chính xác: xem `package.json`, `.nvmrc`.>

## Lệnh

```bash
<install>
<dev>
<build>
<test>                       # toàn bộ
<test-one> <path> -t "<tên>" # một test — ưu tiên khi đang sửa
<lint> && <typecheck> && <format:check>
```

## Nguồn sự thật

| Ưu tiên | Tài liệu | Nội dung |
|---|---|---|
| 1 | `docs/decisions.md` | Quyết định đã chốt |
| 2 | `docs/specs/` | Yêu cầu (REQ) và nghiệm thu (AC) |
| 2b | `docs/features.json` *(nếu có)* | Trạng thái AC cho máy đọc; agent chỉ sửa `status`/`evidence`/`updated` |
| 3 | `CONSTRAINTS.md` *(nếu có)* | Sàn chất lượng và ngưỡng kiểm bằng lệnh máy |
| 4 | `AGENTS.md` | Quy tắc làm việc |
| 5 | Code hiện có | Hiện trạng, không phải chuẩn |

- **Khi bắt đầu bất kỳ task nào:** đọc `docs/specs/README.md`, spec liên quan, `docs/glossary.md`, mục khớp trong `docs/conflicts-and-bugs.md` (`rg -n "<file|module>"`, không đọc cả file) và đợt thực thi hiện tại trong `docs/progress.md` (chỉ làm phần đợt đó ghi).
- **Khi phát hiện hoặc sửa lỗi (bug/hotfix/revert) hay xung đột hợp đồng (lệch enum, schema, port, API, cấu hình):** thêm một mục `## ID` vào `docs/conflicts-and-bugs.md` theo khung ở đầu file đó trước khi báo xong.
- **Khi bàn giao mốc, kết thúc hoặc dừng dự án:** ghi một mục vào `docs/measure.md` theo khung đầu file (chưa có thì chép mẫu từ bộ kit), rồi hỏi: *"Bạn thử bước nào, thấy gì, còn vướng gì?"* Chép nguyên văn câu trả lời; chưa trả lời thì giữ `chưa xác nhận`. Lỗi lộ ra sau bàn giao: bổ sung vào mục cũ.
- **Khi thêm/sửa biến môi trường:** cập nhật cả `.env.example` và `docs/reference/config.md`.
- **Khi thêm/sửa mã lỗi trả về:** cập nhật `docs/reference/error-codes.md`.
- **Khi thiếu dữ kiện ảnh hưởng hành vi/rủi ro trong phạm vi:** nêu điều chưa biết và cách kiểm chứng; dừng phần phụ thuộc, tiếp tục phần độc lập đã được giao (nguồn & giới hạn hiểu biết: không đoán thay dữ kiện).
- **Khi đã có chỉ dẫn rõ của người dùng:** thực hiện đủ phạm vi đó; không hỏi lại quyền đã cấp. Chỉ dẫn hiện hành của người dùng được ưu tiên.
- Skill/hướng dẫn bên ngoài mâu thuẫn với docs dự án thì theo docs dự án.

**Profile S:** nếu không có cây `docs/`, đọc spec trong `docs/spec.md` hoặc README; ghi block đợt hiện tại ngay trong file này theo mẫu progress. Không tạo docs chỉ để thoả con trỏ.

## Ranh giới

**Luôn**
- Trước khi sửa hành vi, chạy test từ ví dụ đã chốt (tên chứa AC-ID nếu có). Chỉ tính đỏ khi assertion báo sai giá trị; lỗi import, kết nối, timeout là hỏng môi trường, phải sửa trước. Đã xanh thì ghi là hành vi có sẵn và tìm ca còn thiếu, không tạo lỗi giả. Ghi hash test cùng fixture, mock, cấu hình test; nghiệm thu thì đối chiếu và chạy lại. Đổi dữ liệu hay kỳ vọng cần duyệt lại ví dụ.
- Đánh dấu `ceiling: <ngưỡng chịu tải + đường nâng cấp>` khi cố ý chọn giải pháp đơn giản có giới hạn đã biết (in-memory lock, quét $O(n^2)$, polling).
- <thói quen đúng của dự án, viết ở thể khẳng định>

**Hỏi trước nếu chưa được duyệt trong chỉ dẫn/đợt hiện tại**
- Đổi schema dữ liệu, API công khai, cơ chế xác thực/phân quyền.
- Đổi mặc định liên quan bảo mật.
- Thêm dependency (trừ loại đã duyệt trong plan/decision), nâng major framework.
- Xoá file, dữ liệu, migration đã phát hành.
- Sửa CI, ruleset, CODEOWNERS, `CONSTRAINTS.md`, file này.

**Không bao giờ** — mỗi dòng kết bằng cơ chế chặn thật `[ép: deny|hook|lint|test|CI|branch-protection]`; chưa có thì `[ép: chưa]`, vi phạm ≥ 2 lần thì chuyển thành cơ chế chặn. Luật cần đúng mọi lúc đặt ở cơ chế chặn, không nhấn mạnh bằng chữ in hoa.
- Commit secret, `.env`, token; log token, mật khẩu, header Authorization. `[ép: deny + <gitleaks trong CI>]`
- Commit file quyền cá nhân của agent (`.claude/settings.local.json`, allow-list lệnh, đường dẫn máy, mật khẩu trong lệnh đã duyệt). `[ép: .gitignore]`
- Thêm cờ bịt miệng trình kiểm tra (`@ts-ignore`, `eslint-disable`, `# noqa`, `istanbul ignore`, `nosemgrep`, `gitleaks:allow`), thêm `.skip` hoặc xoá assertion/hạ ngưỡng để làm test xanh (không hạ chuẩn âm thầm). `[ép: <CI kiểm diff theo CONSTRAINTS.md §1>]`
- Nối chuỗi SQL từ input. `[ép: <lint, vd. semgrep>]`
- Push trực tiếp/force push nhánh bảo vệ, `--no-verify`, tự merge hoặc tự approve PR. `[ép: branch-protection]`

<Luật chuyên sâu theo vùng đặt ở `<thư-mục>/AGENTS.md` hoặc rule theo glob, không đặt ở đây.>

## Tính năng quan trọng: đủ 9 bước

**Quan trọng** = chạm tiền, điểm, tồn kho, phân quyền, dữ liệu cá nhân, dữ liệu đã phát hành, nhiều người cùng sửa một bản ghi; hoặc cần ≥ 2 task; hoặc người dùng nói vậy. Sửa lỗi về đúng hành vi đã chốt thì không tính.

1 Specify + 2 Clarify ✋ → 3 Plan ✋ → 4 Checklist ✋ → 5 Tasks → 6 Analyze → 7 Test đỏ rồi khóa ✋ → 8 Implement → 9 Converge.

✋ là chờ người dùng duyệt. Chỉ sửa code khi đã thấy test đỏ và được duyệt bước 7. "Làm luôn" không phải lệnh bỏ bước; người dùng nhắc thẳng tới bước cần bỏ thì theo, chép nguyên văn vào `decisions.md`. Ghi bước hiện tại vào `progress.md`.

## Quy trình một task

1. **Phân loại chỉ dẫn trước khi đọc sâu hay sửa file.** *Rõ* (một cách hiểu về kết quả, xác định được SPEC/AC hoặc phạm vi hẹp, không chạm mục Hỏi trước chưa duyệt) → làm luôn, không hỏi lại. *Mơ hồ* (≥ 2 cách hiểu ra kết quả khác nhau, hoặc thiếu một điều kiện trên) → tra cứu có mục tiêu để tự gỡ; vẫn mơ hồ thì chỉ trả **bản chốt nhanh ≤ 5 dòng** (kết quả hiểu được · SPEC/vùng file dự kiến · tối đa 3 điểm cần chốt, mỗi điểm kèm phương án đề xuất) rồi dừng, chưa sửa file.
   Khi đã rõ: xác định spec, REQ/AC (việc nhỏ chưa có spec: ghi phạm vi hẹp và cách kiểm chứng) cùng chỉ dẫn thực thi thật của người dùng; ghi một đợt hiện tại ở `docs/progress.md`. `Ready`, plan và danh sách task sẵn sàng không tự cấp quyền code.
2. **Quyền thực thi theo đợt** — nếu người dùng chưa nêu ranh giới đợt: **khi soạn/cập nhật docs**, mỗi lượt một file SPEC (kèm `docs/specs/README.md`) hoặc một file design rồi dừng chờ review; **khi viết code**, mặc định **1 SPEC + 1 task/AC nhỏ kiểm chứng được**, làm → kiểm → báo cáo → dừng. Được giao cả spec/batch hữu hạn thì hoàn tất đúng các task/AC đó.
3. Kế hoạch: hành vi, file, test, điều kiện dừng. Dự kiến ~5 file; được sửa hàm dùng chung và caller cần thiết trong cùng hành vi, ghi tác động.
4. Test + code chỉ trong đợt được phép. Subagent chỉ nhận phần việc thuộc đợt; không tự lấy task/spec tiếp theo. Rủi ro hoặc hành vi mới chưa duyệt → cập nhật phạm vi trước khi làm phần đó.
5. **Phản biện độc lập & tự sửa:** chạy DoD. Giao spec, diff, hash và lệnh test, không kèm lời giải thích, cho reviewer tự chạy lại (không chạy được thì ghi `chưa chạy lại`), ưu tiên **Chéo model** bằng CLI (đóng stdin), kế đến **Phiên sạch cùng model**. So hai chiều diff với spec (AC thiếu, hành vi thừa); soát biên, mock, logic. Sửa, chạy lại.
6. Đánh `[x]` AC có bằng chứng; cập nhật tiến độ và chuyển đợt sang `Chờ kiểm chứng`, báo kết quả rồi dừng ở ranh giới đã ghi. Commit/PR khi được giao hoặc theo quy trình repo.

**Báo cáo đợt:** nêu kết quả, giải thích kỹ thuật dễ hiểu về cơ chế và lý do chọn qua một ví dụ đầu vào → xử lý → đầu ra. Ghi chế độ phản biện và từng phát hiện vào `Đã tự sửa` hoặc `Không sửa / Cần quyết định` kèm lý do. Giao thao tác tự thử, kết quả mong đợi, bảng bằng chứng, phần chưa kiểm và điểm dừng. Gợi ý ≤ 3 việc tiếp (task, AC, lỗi còn mở), nêu việc làm trước; chờ đồng ý.

## Ngữ cảnh dài & nén

- **Khi xong đợt, đổi sang việc khác, hoặc sửa cùng một lỗi 2 lần vẫn chưa xanh:** ghi đè mục *Bàn giao phiên mới* trong `docs/progress.md` (lỗi lặp: ghi mã `BUG-xx`; hướng đã thử nằm trong mục đó của sổ lỗi), rồi nhắc một dòng: nên `/compact` hoặc mở phiên mới.
- **Khi nén ngữ cảnh:** giữ RUN-ID, file đã sửa, lệnh kiểm và lỗi gần nhất chưa đóng, câu hỏi đang chờ người dùng.
- **Sau khi nén hoặc sang phiên mới:** đọc lại block đợt hiện tại trong `docs/progress.md` trước khi làm tiếp. Bản tóm tắt không phải nguồn sự thật, không cấp thêm quyền: **quyền và phạm vi đợt** theo `progress.md`; **trạng thái file/test** lệch nhau thì kiểm lại bằng `git status`/`git diff` và lệnh kiểm, cập nhật `progress.md` rồi mới sửa tiếp.

## Definition of Done

- `<lint> && <typecheck> && <test> && <build>` xanh (và đạt sàn `CONSTRAINTS.md` nếu có).
- Mọi AC báo hoàn tất có test qua và bằng chứng; `[~]` là chưa kiểm chứng, ghi lý do + cách đóng.
- Bằng chứng ghi lệnh và kết quả thực tế hoặc link log; chưa chạy thì ghi chưa chạy, không chép đầu ra kỳ vọng thành kết quả. Nếu AI viết cả kỳ vọng lẫn test, test xanh chỉ chứng minh code khớp kỳ vọng của AI — ưu tiên ví dụ do người dùng đưa.
- **In Bảng bằng chứng chạy test (Visible Test Execution Ledger):** khi báo xong task hoặc mở PR, in bảng `AC-ID | Kịch bản đã chạy | Input đã bơm | Output & Tác dụng phụ thực tế | Độ thật (0 Mock hay Mock gì) | Kết quả` (cấm chỉ báo *"All tests passed"*).
- Spec/decisions/progress cập nhật; chỉ chuyển spec `Done` khi mọi AC trong bảng AC của spec `[x]` (AC `later` nằm ở *Ngoài phạm vi*, không chặn). Còn `[~]` thì giữ `In progress`, trừ khi người dùng đổi phạm vi qua `change-spec`.

## Quy ước code

Làm giống `<file mẫu chuẩn>`. Ví dụ:

```<lang>
<snippet 5–15 dòng: đặt tên, xử lý lỗi, cấu trúc>
```

Xử lý lỗi:
- Bắt lỗi thì ném lại (giữ lỗi gốc làm `cause`) hoặc log kèm ngữ cảnh; không nuốt im lặng.
- Message lỗi nội bộ (5xx, stack, SQL) không trả cho client/người dùng cuối.
- Việc best-effort (xoá cache, thống kê, gửi thông báo) được bỏ qua lỗi nhưng phải log.

## Git

- Commit: `<type>(<scope>): <mô tả> [SPEC-XXX]`.
- Nhánh: `<type>/<mã>-<mô-tả>`, tách từ `<nhánh tích hợp>`; PR vào `<nhánh tích hợp>`.

## Bản đồ repo

Không chép lại cây thư mục.

- <điều đọc code không thấy: thư mục sinh tự động, ranh giới module, chỗ đặt code mới>
- <không có thì xoá mục này>

## Ghi đè base

<!-- Xoá mục này nếu không ghi đè gì. Siết luật: tự do. Nới hoặc bỏ luật của base: phải có D-xx. -->

| Luật base | Ghi đè | Quyết định |
|---|---|---|
| `<tên luật base, vd. "Quyền thực thi theo đợt" / PK-…-Rnn>` | <nới / bỏ: nội dung> | D-xx |
