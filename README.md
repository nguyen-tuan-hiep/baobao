# Baobao · Tự học tiếng Trung (iOS)

App tự học từ vựng tiếng Trung cho iPhone và iPad: học từ theo giáo trình New HSK (HSK 3.0), phát âm, nét chữ và ôn tập ngắt quãng bằng FSRS-6. Không cần tài khoản. Tiến độ lưu trên máy và có thể đồng bộ với bản web.

- Bản web: https://nguyen-tuan-hiep.github.io/learn-chinese/ ([mã nguồn](https://github.com/nguyen-tuan-hiep/learn-chinese))
- Cách tính lịch ôn: xem [fsrs.md](fsrs.md)

## Tính năng

| Nơi | Nội dung |
|---|---|
| **Home** | Từ của ngày, chuỗi ngày học, bài học tiếp theo và tiến độ từng cấp. |
| **Review** | Ôn các từ đến hạn bằng nút hoặc vuốt. Có thể hiện nghĩa trước, gõ pinyin trước khi lật thẻ, và ôn tự do (Custom study) mà không đổi lịch. |
| **Lessons** | Các bài theo cấp, xem dạng đường đi hoặc danh sách. Mỗi từ có âm đọc, nghĩa tiếng Việt và thứ tự nét; in được phiếu tập viết. |
| **Pronunciation** | Thanh mẫu, vận mẫu, thanh điệu và bảng pinyin. |
| **Search** | Tìm theo chữ Hán, pinyin hoặc nghĩa. |
| **Practice** | Trò chơi ngắn: ghép cặp, nghe, thanh điệu và các từ hay quên. Không đổi lịch ôn. |
| **Radicals, Saved** | Bộ thủ; từ đã lưu theo bộ sưu tập. |
| **Stats, Achievements** | Thời gian học, số từ, đường cong trí nhớ; huy hiệu. |
| **Settings** | Mục tiêu ngày, nhắc ôn, cài đặt FSRS, giọng đọc, giao diện, đồng bộ và sao lưu. |

Ngoài ra có widget (Review, Streak, Word of the day) cho màn hình chính và màn hình khóa, và Live Activity. Widget Review cỡ vừa cho chấm thẻ ngay trên màn hình chính.

### Giáo trình

Hiện có HSK 1, 2, 3, 4A và 4B: 68 bài, 1.810 từ. Mỗi quyển là một file `hsk<cấp>[tập].json` trong `Baobao/Resources/Data/`. Thêm file mới (ví dụ `hsk5a.json`) cùng cấu trúc rồi build lại là app tự hiện quyển đó; quyển chưa có file hiện "Coming soon".

Font chữ Hán chỉ chứa các chữ app đang dùng, nên khi thêm quyển mới hãy kiểm tra các chữ mới có hiện đúng kiểu chữ không.

### Optimize: lịch ôn theo trí nhớ của bạn

Ban đầu lịch ôn dùng tham số chung cho mọi người. **Settings › Optimize** tính lại tham số từ chính lịch sử ôn của bạn.

- **Khi nào:** khi có ít nhất 1.000 lượt ôn, trong đó 400 lượt cách lần trước từ 7 ngày trở lên. Trước đó nút bị khóa; đủ rồi thì tab Review hiện nút nhắc.
- **An toàn:** bộ mới chỉ được dùng nếu nó đoán đúng hơn bộ đang dùng. Thẻ đã xếp lịch giữ nguyên ngày, và có nút quay về bộ chuẩn.

Chi tiết ở [fsrs.md, mục 4.1](fsrs.md#41-tham-số).

## Dữ liệu và quyền riêng tư

- **Trên máy:** tiến độ lưu bằng SwiftData, không có tài khoản.
- **Đồng bộ (tùy chọn):** các thiết bị dùng chung một Sync Key. Dữ liệu được mã hóa đầu cuối nên server không đọc được nội dung. Ai có key đều xem và sửa được tiến độ, nên hãy giữ kín. Bản trên server bị xóa nếu 15 ngày không thiết bị nào sync. Server nằm ở thư mục `worker/` của repo web; muốn chạy server riêng thì xem [hướng dẫn deploy](https://github.com/nguyen-tuan-hiep/learn-chinese/blob/main/worker/README.md).
- **Sao lưu:** xuất và khôi phục bằng file JSON, dùng chung định dạng với web.
- **Lượt ôn cũ hơn 90 ngày** được gộp lại để dữ liệu không phình to mà không đổi lịch ôn.
- **Khi không có mạng** app vẫn học và ôn được. Nét chữ của từ chưa xem lần nào cần tải qua mạng.

## Chạy app

Cần Xcode 26 và thiết bị hoặc simulator chạy iOS 26 trở lên. Project không dùng thư viện ngoài.

```bash
open Baobao.xcodeproj
```

Chọn scheme **Baobao** rồi bấm Run. Để cài lên iPhone bằng tài khoản Apple khác, đổi Team, bundle id và App Group `group.app.baobao.hanyu` (có trong hai file `.entitlements` và `Shared/WidgetSnapshot.swift`).

Build từ dòng lệnh:

```bash
xcodebuild -project Baobao.xcodeproj -scheme Baobao -destination 'generic/platform=iOS Simulator' build
```

**Kiểm tra:** bản Debug tự chạy các `selfCheck()` (FSRS, gộp lượt ôn, widget, Optimize…) lúc mở app và dừng ngay nếu có bài sai. Project không có test target riêng.

## Cấu trúc

```
Baobao/App/         điểm vào, SwiftData container
Baobao/Model/       thẻ, lượt ôn, giáo trình, sao lưu, huy hiệu, Optimize
Baobao/Support/     đồng bộ, nhắc ôn, giọng đọc, Live Activity, chuyển động, theme
Baobao/Views/       các màn hình
Baobao/Resources/   dữ liệu giáo trình và âm thanh
BaobaoWidgets/      widget và Live Activity
Shared/             dùng chung cho app và widget: FSRS, cài đặt, icon, màu, font
tools/              xuất dữ liệu từ repo web, tạo font và âm thanh
```

Tài liệu khác:

- [fsrs.md](fsrs.md): thuật toán và lịch ôn
- [widgets-plan.md](widgets-plan.md): thiết kế widget
- [flat-art-prompts.md](flat-art-prompts.md): prompt vẽ hình cũ, để tham khảo

## Công nghệ

SwiftUI, SwiftData, Swift Charts, WidgetKit, ActivityKit, CryptoKit, AVFoundation. Server đồng bộ chạy trên Cloudflare Workers và D1.

Nguồn dữ liệu và giấy phép: xem [LICENSES.md](Baobao/Resources/Data/LICENSES.md). Font: LXGW WenKai GB và Nunito (SIL OFL). Nét chữ: [hanzi-writer-data](https://github.com/chanind/hanzi-writer-data).
