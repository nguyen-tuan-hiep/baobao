# Widget màn hình chính và màn hình khóa: plan và design

> **Đã làm xong.** Đây là bản thiết kế ban đầu, giữ để hiểu lý do. Mã hiện tại nằm ở `Widgets/` và `Shared/Model/WidgetSnapshot.swift`. Những điểm đã khác:
>
> - **Review** có thêm cỡ medium, chấm thẻ ngay trên widget. Snapshot mang theo các thẻ đến hạn trong 30 ngày tới cùng cài đặt và trọng số FSRS; app nhận lại các lượt chấm khi mở hoặc khi bấm nút sync trên widget.
> - **Streak** có thêm cỡ medium.
> - Đã có **Live Activity** (`StudyLiveActivity.swift`).
> - Hình Baobao và icon được vẽ bằng code, không dùng ảnh. Màu theo giao diện mới của app (`Shared/Design/Tokens.swift`).

## Mục tiêu
Giúp người học thấy ngay hôm nay cần làm gì mà không phải mở app. Chạm vào widget sẽ đi thẳng tới đúng màn hình.

## Bộ widget (3 loại)

| Widget | Kích thước | Nội dung | Chạm để mở |
|---|---|---|---|
| **Review** | small, accessoryCircular, accessoryRectangular, accessoryInline | Số từ đang đến hạn và mốc kế tiếp ("+5 by 20:00"). Baobao đổi mood: còn thẻ thì `happy`, hết thẻ thì `sleep` ("All done"). | Tab Review |
| **Streak** | small, accessoryCircular | Vòng tròn phút học hôm nay so với mục tiêu ngày, số ngày streak ở giữa | Tab Home |
| **Today** | medium, accessoryRectangular | Từ của ngày (chữ Hán, pinyin, nghĩa) cùng 2 ô nhỏ Due và Streak | Mở word sheet của từ đó |

Không làm (YAGNI): systemLarge, widget có cấu hình (chọn HSK hay chọn từ), Control Center. (Chấm thẻ trên widget và Live Activity ban đầu cũng nằm ở đây, sau đó đã làm.)

## Design

**Màu.** Dùng lại token của app: nền `Ink.card` (trắng / #161616), chữ `Ink.label`. Ô Review có nền tint vàng nhạt giống hero, mép vòng streak tô màu cam như `StreakFlame`. Hỗ trợ cả light và dark như app.

**Chữ.** Số dùng Nunito heavy. Chữ Hán dùng LXGW WenKai (font đã subset, 1.3 MB, nhúng vào extension).

**Màn hình khóa.** Hệ thống tự vẽ đơn sắc, nên chỉ dùng chữ hệ thống, `Gauge` và `AccessoryWidgetBackground`. Không dùng ảnh.

**iOS 26 tinted/clear.** Phần nhấn (số, vòng tiến độ) đặt `.widgetAccentable()`. Ảnh Baobao đặt `.widgetAccentedRenderingMode(.desaturated)` để không bị tô thành một khối màu.

**Trạng thái rỗng.**
- Chưa học từ nào: "Start your first lesson" và nút mở tab Lessons.
- Không có thẻ đến hạn: "All done · next at 08:00".

**Placeholder và preview** (trong widget gallery): dùng dữ liệu mẫu 12 / 2 ngày / 好吃.

## Luồng dữ liệu

Widget không đọc SwiftData. App ghi một snapshot JSON nhỏ vào App Group, và widget tự tính các con số theo thời gian từ snapshot đó.

```
App (RootView)
  ├─ scenePhase → background   ┐
  ├─ hết một phiên Review       ├─► WidgetSnapshot.write(...) ─► App Group UserDefaults
  └─ đổi Settings (goal, HSK)  ┘          └─► WidgetCenter.reloadAllTimelines()
Widget extension
  └─ TimelineProvider đọc snapshot ─► tạo entry ở mỗi mốc thay đổi
```

**`WidgetSnapshot`** (Codable, dùng chung cho cả 2 target):
- `due: [Date]`: hạn của các thẻ thuộc khóa đang chọn. Thẻ learning được kéo sớm theo learn-ahead, giống `Progress.isDue`.
- `studied: [String]`: dayKey của những ngày học ≥ 1 phút trong 60 ngày gần nhất. Widget tự tính streak như `Progress.streak`.
- `minutesToday`, `todayKey`, `goal`.
- `words: [(day, hanzi, pinyin, meaning)]`: từ của ngày cho 7 ngày tới, lấy cùng công thức với `wordsOfDay`. Nhờ vậy widget không phải nạp `courses.json` (811 KB).
- `learnedCount`: dùng cho trạng thái rỗng.

**Timeline:**
- Tạo entry tại: bây giờ, mỗi mốc mà số thẻ đến hạn thay đổi (làm tròn lên theo giờ như `Reminders.slot`, tối đa khoảng 24 mốc), 0h (streak và từ của ngày đổi) và 4h (sang ngày học mới).
- Policy là `.atEnd`.
- Nếu người dùng không mở app trong nhiều ngày, widget vẫn tự đếm thêm số thẻ đến hạn và streak tự về 0. Riêng từ của ngày chỉ có sẵn cho 7 ngày.

**Deep link.**
- Các URL: `baobao://review`, `baobao://home`, `baobao://lessons`, `baobao://word/<hanzi>`.
- `RootView` nhận qua `.onOpenURL` để đổi tab. Với `word/…` thì mở `WordSheet`, dùng lại đường đi của launch arg `-word`.
- Cần khai báo `CFBundleURLTypes`.

## Thay đổi project

1. **Target mới `BaobaoWidgets`** (Widget Extension):
   - Bundle id `app.baobao.hanyu.widgets`, iOS 26.
   - Thư mục `Widgets/` là synchronized group.
   - Sửa `project.pbxproj` bằng tay: target, phase embed `.appex` vào app, dependency.
2. **App Group `group.app.baobao.hanyu`**:
   - Thêm `.entitlements` cho cả 2 target.
   - Đặt `CODE_SIGN_ENTITLEMENTS`.
3. **File dùng chung**, đặt trong thư mục `Shared/` thuộc cả 2 target:
   - `WidgetSnapshot.swift` (model, đọc/ghi, các hàm tính `dueCount(at:)` và `streak(at:)`, kèm self-check);
   - một phần nhỏ token màu.
4. **App:**
   - Trong `RootView`, gọi `WidgetSnapshot.write` ở chỗ đang gọi `Reminders.schedule`, và khi kết thúc phiên review.
   - Thêm `onOpenURL`.
   - Thêm URL scheme.
5. **Widget:**
   - `WidgetBundle` gồm 3 widget, 1 `TimelineProvider`, các view theo family.
   - Đăng ký font bằng `CTFontManagerRegisterFontsForURL`.
   - Asset gồm 2 ảnh Baobao nhỏ (`happy`, `sleep`).

## Kiểm chứng
- DEBUG self-check cho `WidgetSnapshot`: số thẻ đến hạn theo từng mốc, streak qua nửa đêm, và streak bị đứt khi bỏ một ngày.
- Build cả hai target. Trên simulator: thêm widget vào Home và Lock screen, chụp màn hình cả light và dark, kiểm tra tinted mode.
- Chạm vào từng widget và xác nhận mở đúng tab hoặc đúng từ.
- Ôn vài thẻ, đưa app xuống nền, xác nhận số trên widget giảm.

## Rủi ro
- **Simulator build với `CODE_SIGNING_ALLOWED=NO`** không nhúng entitlements. App Group trên simulator thường vẫn chạy, nhưng chạy trên máy thật cần Xcode tự đăng ký App Group cho team `9GVAFGF999`; việc này bạn bấm trong Xcode.
- Sửa `pbxproj` bằng tay có thể lỗi. Mình sẽ backup và kiểm tra bằng `xcodebuild -list`.
- Widget chỉ cập nhật khi app ghi snapshot hoặc tới mốc trong timeline, tức là không theo thời gian thực từng phút. Hệ thống cũng giới hạn số lần reload.
