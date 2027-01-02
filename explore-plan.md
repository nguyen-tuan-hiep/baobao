# Explore: bản đồ văn hóa Trung Quốc

Bản đồ văn hóa Trung Quốc vẽ minh họa, tương tác, chạy offline, tách khỏi phần học.
Trạng thái: xong cả 7 phase. 507 địa danh, món ăn, nét văn hóa và loài vật, cùng 28 thành phố, 14 sông, núi, hồ, sa mạc và 33 tỉnh, vùng.

## 1. Kiến trúc hiện tại

- SwiftUI + SwiftData, iOS 26, iPhone (chỉ dọc) và iPad (mọi hướng), không thư viện ngoài. Xcode tự nhận file mới trong `App/`.
- `RootView` giữ 5 tab (`AppTab`) và các trang menu (`MenuPage`). iPhone: menu trượt `MenuShell`. iPad: `Sidebar`.
- Không có test target: mỗi phần có `selfCheck()`, chạy lúc mở bản Debug.
- Không có hệ thống localization: nhãn giao diện là tiếng Anh, nghĩa của từ là tiếng Việt.

**Vị trí của Explore (đã chốt): một trang trong side menu**, `MenuPage.explore`, không phải tab. Đã thử trên iPhone 17 Pro, iOS 26.5: thêm tab thứ sáu thì iOS giấu cả tab mới lẫn Search vào "More".

File cũ phải sửa:

| File | Thay đổi |
|---|---|
| `Shell/Navigation.swift` | `MenuPage.explore`, trang và icon của nó; `MainPage`: trang mở từ menu iPhone là trang chính, có nút menu, không có nút quay lại; `studyTime()` đánh dấu trang học |
| `Shell/MenuShell.swift` | một dòng trong menu iPhone, một dòng trong sidebar iPad |
| `Shell/RootView.swift` | đồng hồ học chỉ chạy khi có trang học trên màn hình (mục 4) |
| `Shared/Design/Icons.swift` | icon Explore và các icon điều khiển |
| `BaobaoApp.swift` | gọi `selfCheck()` của Explore |
| `Shared/Fonts/LXGWWenKaiGB-Baobao.ttf` | bổ sung chữ (mục 12) |

## 2. Hệ thiết kế dùng lại

- Màu `Ink`, `Palette`; chữ `.display`, `.ui`, `.pinyin`, `.han`.
- Thẻ `glassCard`, nút `SoftStyle` / `.inkPill`, `SearchField`, `SpeakButton`, `Segmented`, sheet `[.medium, .large]` trên nền `Ink.paper`.
- Hình vẽ: icon và cảnh lễ hội đã là vector vẽ bằng code (`GraphicsContext.shape/line/box`, `SVGPath`, `Flat.shaded`), lưới 48 điểm, mảng phẳng, một sắc tối ở cạnh dưới hoặc bên phải. Explore vẽ tiếp theo kiểu này.
- Ảnh các cấp HSK (`scene-hsk*.jpg`) là raster, có gradient và khối 3D: không dùng lại, không vẽ đồ lại.

## 3. Kiến trúc Explore

```
App/Model/ExploreMap.swift             phép chiếu, camera, hình học bản đồ, selfCheck
App/Model/ExplorePlaces.swift          địa danh, tìm kiếm, lọc; MapLabels xếp hình và nhãn theo mức zoom
App/Views/Explore/ExploreView.swift    trang và trạng thái (MapModel)
App/Views/Explore/ExploreCanvas.swift  lớp vẽ, màu, ảnh nhãn
App/Views/Explore/ExploreGestures.swift  cử chỉ (UIScrollView rỗng)
App/Views/Explore/ExploreSheets.swift  sheet chi tiết và danh sách tìm kiếm
App/Design/Explore/*.swift             hình minh họa, chia theo nhóm; danh sách ở ExploreArt.swift
App/Resources/Data/explore-map.json    tạo bằng scripts/build-explore-map.py
App/Resources/Data/explore-places.json địa danh: viết tay, nguồn ở từng mục
scripts/add-font-characters.py         thêm chữ Hán còn thiếu vào font
```

`Albers`, `MapCamera`, `ExploreMap` không đụng tới SwiftData. Thêm địa danh không cần sửa engine.

### Thêm một địa danh

1. Thêm một dòng vào `landmarks` trong `explore-places.json`: `id`, tên `zh`/`pinyin`/`en`/`vi`, `kind` (`history`, `nature`, `cities`, `food`, `culture`, `wildlife`), `at` [kinh độ, vĩ độ], `from`, `text`, `sources` (tên bài Wikipedia tiếng Anh). Thêm `"wide": true` nếu là món ăn, loài vật hay nét văn hóa của cả một vùng: sheet sẽ ghi "Shown in" thay cho "Location".
2. `from` là số điểm màn hình trên mỗi km mà từ đó hình được phép hiện: 0 là từ toàn quốc, 0,12 cấp vùng, 0,16 sâu hơn. Trong cùng mức, mục đứng trước trong tệp được ưu tiên chỗ.
3. Thêm một `case` cùng tên `id` vào `ExploreArt` và vẽ hình theo mục 8.
4. Nếu có chữ Hán mới, chạy `scripts/add-font-characters.py` (hướng dẫn ở đầu tệp).
5. Mở app bản Debug. `selfCheck()` dừng app và nói rõ lỗi nếu: thiếu hình, thiếu nguồn, thiếu chữ trong font, điểm nằm ngoài các tỉnh, hoặc hai hình đè nhau. Bản Release không chạy các kiểm tra này.

## 4. Tách khỏi dữ liệu học

- Explore không dùng `Card`, `CardStore`, `Catalog`, `Progress`, `ModelContext`. `SearchView` tra từ vựng nên không dùng lại, chỉ dùng ô `SearchField`.
- Vị trí camera và bộ lọc lưu trong UserDefaults với tiền tố `explore.`. Sync và Backup liệt kê từng khóa nên không mang theo.
- `Speech.shared.say` không ghi gì vào dữ liệu học, dùng lại được. Nó đọc tốc độ giọng trong Settings.
- `RootView.clock()` trước đây tính *mọi* phút mở app thành thời gian học. Giờ nó chỉ chạy ở Lessons, Review, Practice, Radicals, Pronunciation và trang con của chúng, nên Explore không cần báo gì cho đồng hồ.
- Đã kiểm tra trên simulator: chạm tỉnh, mở sheet, phát âm, tìm, lọc rồi so từng dòng của mọi bảng SwiftData trước và sau. Không dòng nào đổi, số giây học đứng yên khi ở trong Explore và chạy tiếp khi ra ngoài.

## 5. Dựng hình

SwiftUI `Canvas`, một phép biến đổi camera chung cho mọi lớp. Path được chiếu một lần rồi giữ lại; khi kéo chỉ đổi ma trận. Hình địa danh được raster một lần theo cỡ hiển thị (như `Drawn`). Cử chỉ dùng một `UIScrollView` rỗng nằm trên bản đồ, nên kéo, chụm, trôi và nảy ở biên là của hệ thống; vị trí cuộn và mức zoom chính là camera. Không MapKit, không Metal. Nếu đo thấy Canvas rớt khung thì lớp hình học chuyển sang `CAShapeLayer`.

## 6. Phép chiếu

Albers đồng diện tích, vĩ tuyến chuẩn 25°B và 47°B, kinh tuyến giữa 105°Đ. Giữ đúng tỉ lệ diện tích giữa các tỉnh và có công thức ngược. Hạn chế: hướng bắc nghiêng dần ở rìa đông và tây.

## 7. Dữ liệu địa lý

**Chọn Natural Earth 10m** (bản 5.2.0-pre trên GitHub, public domain).
**Loại geoBoundaries CHN ADM1:** metadata ghi là số hóa từ một file SVG trên Wikimedia, trung bình 173 điểm mỗi tỉnh.

Kết quả kiểm tra file thật:

- Hoàng Sa nằm trong dữ liệu Trung Quốc ở **cả hai** lớp: tỉnh (`CN-X01~`, 6 vòng) và quốc gia (7 vòng trong khung tọa độ quần đảo). Vì vậy không dùng đường viền quốc gia có sẵn; viền được ghép từ các tỉnh sau khi bỏ `CN-X01~`.
- Sau khi bỏ: điểm cực nam là 18,17°B (đảo Hải Nam), không còn vòng nào ở Biển Đông.
- Trường Sa là đối tượng riêng (`PGA`), không nạp. Lớp đường biên trên biển không nạp, nên không có đường chín đoạn.
- Các tỉnh kề nhau dùng chung điểm biên (19.557 cạnh chung), nên đơn giản hóa theo từng cung sẽ không hở. Tổng cộng 55.706 điểm trước khi giảm.
- Script tạo dữ liệu và `selfCheck()` đều báo lỗi nếu có điểm nào trong hai khung quần đảo.

**Đài Loan (đã chốt): không vẽ.** Không nạp hình học (`TWN`), không nhãn, không địa danh, kể cả ở lớp vùng xung quanh.

Biên giới tranh chấp trên đất liền: Natural Earth vẽ theo bên đang quản lý (Aksai Chin phía Trung Quốc, Arunachal Pradesh phía Ấn Độ). Đề xuất giữ vậy, ghi rõ trong `LICENSES.md`.

## 8. Hình minh họa

- Khung 96 × 96 điểm, nhìn chính diện, chân hình ở (48, 88) là điểm neo tọa độ.
- 2 sắc cho mỗi vật liệu (sáng, tối), không viền, không gradient, không bóng đổ; góc bo 2–4; chi tiết nhỏ nhất 2 điểm; phải nhận ra được ở cỡ 40 điểm.
- Màu bản đồ lấy từ bảng màu của app (`MapInk`), và đất có mép dưới dày như thẻ và nút của app.
- Dark mode có bảng màu đất, nước riêng; hình giữ nguyên màu ở cả hai chế độ (đã xem trên nền tối).
- Nguồn gốc: vẽ bằng code trong `App/Design/Explore/` và `Icons.swift`, không đồ lại ảnh nào; file code cũng là bản vector gốc để sửa.
- Mẫu đầu tiên: Thiên Đàn, Tháp Minh Châu, Trương Gia Giới, gấu trúc, dãy núi, rừng, icon về toàn cảnh, icon Explore.

## 9. Camera và cử chỉ

- Camera gồm tâm, tỉ lệ và khung nhìn. Điểm dưới ngón tay đứng yên khi chụm hoặc chạm đúp. Có giới hạn biên, trôi quán tính (tắt khi Reduce Motion), chạm vào là dừng chuyển động.
- Trên iPhone, Explore là trang chính như mọi trang trong menu. Vuốt giữa trang là kéo bản đồ; chỉ dải khoảng 20 pt ở mép trái mở menu, giống trang Review.
- Trên iPad, bản đồ nằm cạnh sidebar. Bản đồ giữ nguyên kích thước và chạy tiếp bên dưới một nền trơn trượt theo sidebar: đổi kích thước theo từng khung hình thì bản đồ giật.
- Khi mở, đất liền hiện ngay, không đợi menu iPhone đóng. Địa danh đến sau khoảng 0,3 giây, bật ra vài hình mỗi khung, nơi đang thấy và quan trọng trước (Reduce Motion: hiện luôn).
- Chạm vào một nơi thì nó lớn lên ngay; sheet mở, hoặc camera bay tới, sau 0,3 giây nếu không có chạm thứ hai. Chạm đúp thì trả lại mục đang chọn cũ và phóng to. Đóng sheet hoặc chạm chỗ khác thì hình thu về.
- iPhone đóng trang menu khi đổi tab, nên camera được lưu để mở lại đúng chỗ.

## 10. Semantic zoom

Mỗi hình và mỗi nhãn có một khung trên màn hình và **một** ngưỡng zoom để hiện, tính một lần bằng `MapLabels.arrange`: xét theo thứ tự ưu tiên, ngưỡng là mức zoom mà từ đó khung không chạm vào thứ gì đã xếp trước. Nhờ vậy khi kéo không phải tính lại, không nhấp nháy, và hai hình ở cỡ đầy đủ không đè nhau ở bất kỳ mức zoom nào.

- Dưới ngưỡng, địa danh vẫn hiện ở cỡ nhỏ (15 điểm trên iPhone, 20 trên iPad; thành phố là chấm 5 điểm) và lớn dần khi zoom tới gần ngưỡng. Hình nhỏ có thể chồng lên nhau ở vùng dày như Bắc Kinh, Thượng Hải.
- Tên hiện dần trong 12% zoom đầu sau ngưỡng. Chấm thành phố và cảnh nền mờ đi khi đã vào rất gần (`Place.until`).
- Hình địa danh rộng 54 điểm trên iPhone, 70 trên iPad, và to dần tới 1,35 lần khi phóng gấp 5. Nhãn giữ nguyên cỡ, to theo cỡ chữ hệ thống tới 1,35 lần.
- Zoom gần nhất là 40 điểm mỗi km, đủ để tách Thiên Đàn khỏi Tử Cấm Thành (4 km).
- Mục đang chọn luôn hiện, to hơn và nằm trên cùng. Bật bộ lọc thì xếp lại chỉ với các mục còn lại.

## 11. Đã bỏ qua

Bookmark (tùy chọn trong yêu cầu) và nút zoom +/−: VoiceOver chỉnh zoom bằng thao tác tăng, giảm trên bản đồ, và đi tới địa danh qua danh sách tìm kiếm.

## 12. Hiệu năng, giới hạn và việc còn mở

- **Giấy phép.** Repo công khai nhưng chưa có file LICENSE. Natural Earth không ràng buộc gì, nhưng hình vẽ mới cần một giấy phép để ghi vào tài liệu.
- **Vị trí của mục "wide".** Món ăn, loài vật và nét văn hóa đặt ở một nơi tiêu biểu trong vùng, không phải tọa độ chính xác; vài hình được xê dịch để không đè lên tên tỉnh. Địa danh nằm quá sát nhau được dời ra, tối đa khoảng 6 km, để phóng gần là tách được. Cổ Lãng Tự nhỏ hơn mức bản đồ giữ lại nên hình đứng ở bờ Hạ Môn, lệch khoảng 1,6 km.
- **Nội dung.** Viết lại bằng lời riêng, chủ yếu từ phần mở đầu của bài Wikipedia ghi ở mỗi mục. Một số chi tiết phổ biến (ví dụ nghề đèn lồng Tự Cống, mũ bạc của người Miêu, rối bóng Hoa Châu) và vài tọa độ đến từ kiến thức chung, chưa có người đọc duyệt.
- **Ảnh tham khảo.** Yêu cầu có nhắc tới, nhưng không có ảnh nào được gửi kèm.
- **Giọng đọc.** Dùng giọng zh-CN có trên máy; chất lượng tùy giọng đã tải.
- **Hiệu năng.** Bản Release trên simulator iPhone (máy Mac, 31/12/2026), đủ 534 điểm:

  | Việc | Kết quả |
  |---|---|
  | Đọc bản đồ và địa danh (chạy nền; đo khi có 307 điểm) | 37 ms |
  | Xếp hình và nhãn lần đầu | 51 ms |
  | Kéo và zoom liên tục 7 giây, mức toàn quốc tới vùng | 411 khung, 3 khung trễ: 121 và 29 ms ở đầu, khi bài đo nhảy thẳng từ rất gần ra toàn quốc, và một khung 37 ms |
  | Kéo và zoom liên tục 7 giây, tới mức rất gần | 419 khung, 1 khung trễ 33 ms |
  | Bộ nhớ của app: lúc mở bản đồ, sau khi kéo, sau 16 lần mở sheet | 137, 154, 154 MB |
  | Từ lúc bấm Explore tới lúc menu iPhone bắt đầu đóng (bản Debug, đo trước khi bản đồ hiện ngay) | khoảng 35 ms |
  | Từ lúc bấm Explore tới lúc bản đồ bắt đầu hiện trên iPad (đang lọc Cities) | khoảng 0,2 giây |

  Số này đo nhịp của main thread trên máy Mac. Chưa đo trên iPhone, iPad thật. Tên và hình chưa hiện được vẽ sẵn từng cái một sau khi trang mở, để zoom không phải vẽ dồn.
- **Chưa thử.** VoiceOver bật thật (mới xem cây trợ năng), Reduce Motion, máy thật.
