# Baobao · Tự học tiếng Trung (iOS)

App tự học từ vựng tiếng Trung cho iPhone và iPad: học từ theo giáo trình New HSK (HSK 3.0), phát âm, nét chữ và ôn tập ngắt quãng bằng FSRS-6. Không cần tài khoản. Tiến độ lưu trên máy và có thể đồng bộ với bản web.

- Bản web: https://nguyen-tuan-hiep.github.io/learn-chinese/ ([mã nguồn](https://github.com/nguyen-tuan-hiep/learn-chinese))
- Cách tính lịch ôn: xem [fsrs.md](fsrs.md)

## Tính năng

| Nơi | Nội dung |
|---|---|
| **Home** | Từ của ngày, chuỗi ngày học, bài học tiếp theo và tiến độ từng cấp. |
| **Review** | Ôn các từ đến hạn bằng nút hoặc vuốt. Có thể hiện nghĩa trước, gõ pinyin trước khi lật thẻ, và ôn tự do (Custom study) mà không đổi lịch. |
| **Lessons** | Các bài theo cấp, xem dạng đường đi hoặc danh sách. Mỗi từ có âm đọc, nghĩa tiếng Việt và thứ tự nét; in được phiếu tập viết. Mỗi bài có hai phần: Vocabulary và Grammar (từng điểm ngữ pháp, hỏi thêm AI). |
| **Chat** | Hỏi Baobao (AI Gemini, cần API key miễn phí) bất cứ điều gì về tiếng Trung; mỗi câu hỏi gửi kèm 5 tin nhắn gần nhất. |
| **Search** | Tìm theo chữ Hán, pinyin hoặc nghĩa. |
| **Saved** | Từ đã lưu, theo bộ sưu tập. |
| **Practice** | Trò chơi ngắn: ghép cặp, nghe, thanh điệu và các từ hay quên. Không đổi lịch ôn. |
| **Live Translate** | Hướng camera vào chữ Trung (giản thể, phồn thể, ngang hoặc dọc) hay chọn một ảnh: bản dịch tiếng Việt hoặc tiếng Anh nằm đè lên chữ. Chụm hai ngón để zoom, dừng hình, bật đèn, xem lại chữ gốc; chạm vào một câu để nghe, sao chép và xem các từ có trong giáo trình. Không tính giờ học, không đổi lịch ôn. |
| **Explore** | Bản đồ Trung Quốc với 507 địa danh, món ăn, nét văn hóa và loài vật vẽ minh họa; zoom vào thì hiện thêm 353 vùng (thành phố, châu, huyện) trong các tỉnh: kéo, zoom, tìm, lọc, nghe phát âm, không cần mạng. Tách khỏi phần học: thời gian xem không tính vào phút học. |
| **Radicals, Pronunciation** | Bộ thủ; thanh mẫu, vận mẫu, thanh điệu và bảng pinyin. |
| **Stats, Achievements** | Thời gian học (chỉ tính ở Lessons, Review, Practice, Radicals, Pronunciation), số từ, đường cong trí nhớ; huy hiệu. |
| **Settings** | Mục tiêu ngày, nhắc ôn, cài đặt FSRS, giọng đọc, giao diện, đồng bộ và sao lưu. |

Ngoài ra có widget (Review, Streak, Word of the day) cho màn hình chính và màn hình khóa, và Live Activity. Widget Review cỡ vừa cho chấm thẻ ngay trên màn hình chính.

### Giáo trình

Hiện có HSK 1, 2, 3, 4A và 4B: 68 bài, 1.810 từ. Mỗi quyển có hai file cùng tên `hsk<cấp>[tập].json`: từ vựng trong `App/Resources/Data/vocabulary/` và ngữ pháp trong `App/Resources/Data/grammar/`, giống hệt file của bản web. Ngữ pháp chỉ để đọc, không lưu tiến độ. Thêm file từ vựng mới (ví dụ `hsk5a.json`) cùng cấu trúc rồi build lại là app tự hiện quyển đó (chưa có file ngữ pháp thì tab Grammar hiện "coming soon"); quyển chưa có file hiện "Coming soon".

Font chữ Hán chỉ chứa các chữ app đang dùng, nên khi thêm quyển mới hãy kiểm tra các chữ mới có hiện đúng kiểu chữ không.

### Optimize: lịch ôn theo trí nhớ của bạn

Ban đầu lịch ôn dùng tham số chung cho mọi người. **Settings › Optimize** tính lại tham số từ chính lịch sử ôn của bạn.

- **Khi nào:** khi có ít nhất 1.000 lượt ôn, trong đó 400 lượt cách lần trước từ 7 ngày trở lên. Trước đó nút bị khóa; đủ rồi thì tab Review hiện nút nhắc.
- **An toàn:** bộ mới chỉ được dùng nếu nó đoán đúng hơn bộ đang dùng. Thẻ đã xếp lịch giữ nguyên ngày, và có nút quay về bộ chuẩn.

Chi tiết ở [fsrs.md, mục 4.1](fsrs.md#41-tham-số).

## Dữ liệu và quyền riêng tư

- **Trên máy:** tiến độ lưu bằng SwiftData, không có tài khoản.
- **Đồng bộ (tùy chọn):** các thiết bị dùng chung một Sync Key. Dữ liệu được mã hóa đầu cuối nên server không đọc được nội dung. Ai có key đều xem và sửa được tiến độ, nên hãy giữ kín. Bản trên server bị xóa nếu 15 ngày không thiết bị nào sync. Server nằm ở thư mục `worker/` của repo web; muốn chạy server riêng thì xem [hướng dẫn deploy](https://github.com/nguyen-tuan-hiep/learn-chinese/blob/main/worker/README.md).
- **Live Translate** đọc chữ và dịch ngay trên máy (Apple Vision, Apple Translation), không gửi ảnh hay chữ đi đâu, không lưu lại gì. Mỗi cặp ngôn ngữ cần tải một lần qua iOS, sau đó dùng được khi không có mạng. Simulator không có camera và không dịch được: ở đó chỉ thử được phần đọc chữ trong ảnh.
- **Sao lưu:** xuất và khôi phục bằng file JSON, dùng chung định dạng với web.
- **Lượt ôn cũ hơn 90 ngày** được gộp lại để dữ liệu không phình to mà không đổi lịch ôn.
- **Khi không có mạng** app vẫn học và ôn được. Nét chữ của từ chưa xem lần nào cần tải qua mạng.

## Chạy app

Cần Xcode 26 và thiết bị hoặc simulator chạy iOS 26 trở lên. Project không dùng thư viện ngoài.

```bash
open Baobao.xcodeproj
```

Chọn scheme **Baobao** rồi bấm Run. Để cài lên iPhone bằng tài khoản Apple khác, đổi Team, bundle id và App Group `group.app.baobao.hanyu` (có trong hai file `.entitlements` và `Shared/Model/WidgetSnapshot.swift`).

Build từ dòng lệnh:

```bash
xcodebuild -project Baobao.xcodeproj -scheme Baobao -destination 'generic/platform=iOS Simulator' build
```

**Kiểm tra:** bản Debug tự chạy các `selfCheck()` (FSRS, gộp lượt ôn, widget, Optimize…) lúc mở app và dừng ngay nếu có bài sai. Project không có test target riêng.

## Cấu trúc

```
App/                    điểm vào, SwiftData container
  Model/                thẻ, lượt ôn, giáo trình, sao lưu, huy hiệu, Optimize
  Services/             đồng bộ, Gemini, nhắc ôn, giọng đọc, Live Activity, camera, đọc chữ, dịch
  Design/               thành phần dùng chung: nút, thẻ, chuyển động, theme
  Views/                các màn hình, mỗi tính năng một thư mục
    Shell/              khung app: tab, menu, điều hướng, màn mở đầu
    Home/  Lessons/  Review/  Practice/  Chat/  Stats/  Settings/
    Words/              từ đã lưu, tìm kiếm, thứ tự nét, tập viết
    Reference/          phát âm, bảng pinyin, bộ thủ
    Explore/            bản đồ
    Translate/          Live Translate
    Events/             cảnh theo mùa và lễ hội
  Resources/            dữ liệu giáo trình và âm thanh
Shared/                 dùng chung cho app và widget
  Model/                FSRS, cài đặt, dữ liệu cho widget
  Design/               màu, font, icon, bề mặt
  Mascots/              các linh vật
Widgets/                widget và Live Activity
```

Tài liệu khác:

- [fsrs.md](fsrs.md): thuật toán và lịch ôn
- [widgets-plan.md](widgets-plan.md): thiết kế widget
- [explore-plan.md](explore-plan.md): bản đồ Explore, và cách thêm địa danh

## Công nghệ

SwiftUI, SwiftData, Swift Charts, WidgetKit, ActivityKit, CryptoKit, AVFoundation, Vision, Translation. Server đồng bộ chạy trên Cloudflare Workers và D1.

Nguồn dữ liệu và giấy phép: xem [LICENSES.md](App/Resources/Data/LICENSES.md). Font: LXGW WenKai GB và Nunito (SIL OFL). Nét chữ: [hanzi-writer-data](https://github.com/chanind/hanzi-writer-data).
