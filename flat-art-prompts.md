# Baobao: vẽ lại hình theo style flat

> **Chỉ để tham khảo.** Nhân vật, icon và hình các cấp trong app giờ được vẽ bằng code (`Shared/BaobaoMark.swift`, `Shared/PosedBaobao.swift`, `Shared/Icons.swift`, `Baobao/Views/Scenes.swift`), không dùng ảnh từ các prompt này.

Bộ prompt để nhờ ChatGPT vẽ lại toàn bộ hình trong app Baobao (iOS), theo style flat bo tròn giống Duolingo, thay cho style đất sét 3D (claymorphism) hiện tại.

## Tham khảo style
- [Duolingo: Illustration](https://design.duolingo.com/illustration). Mọi hình chỉ ghép từ 3 khối cơ bản: hình chữ nhật bo góc, hình tròn và tam giác bo góc. Không có góc nhọn, và dùng càng ít khối càng tốt.
- [Duolingo: Characters](https://design.duolingo.com/illustration/characters). Cách vẽ mặt nhân vật: mũi gồm 1–2 hình chữ nhật bo góc, miệng hơi lệch sang một bên để có cảm xúc. Nhân vật vẽ phẳng, nhìn thẳng.
- [Duolingo blog: Shape language](https://blog.duolingo.com/shape-language-duolingos-art-style/). Bài viết giải thích vì sao họ dùng khối tròn, cách phối khối to nhỏ khác nhau và cách cường điệu hình dáng.

Chỉ mượn **ngôn ngữ hình khối** (flat, bo tròn, ít khối, không bóng). **Không** dùng cú Duo, màu xanh lá thương hiệu hay bất kỳ nhân vật nào của Duolingo. Nhân vật vẫn là bánh bao Baobao.

## Cách làm với ChatGPT
1. **Vẽ model sheet trước** (prompt 0). Chọn bản ưng nhất rồi **đính kèm nó vào mọi prompt sau**, kèm câu "Keep Baobao exactly like the attached character sheet." Nhờ vậy nhân vật giống nhau ở mọi hình.
2. Mỗi lần gửi đều dán **khối STYLE** ở dưới, rồi thêm prompt riêng của hình đó.
3. Hình nhân vật và icon nhỏ: xin nền trong suốt (`transparent background, PNG`). Banner: xin đúng tỉ lệ đã ghi.
4. Nếu ChatGPT vẫn vẽ có bóng hoặc khối 3D, nhắn thêm: "flatter: remove all gradients, highlights and soft shadows; only solid fills."

## Khối STYLE (dán vào mọi prompt)
```
Flat vector illustration in a friendly, rounded "shape language" style.
Build everything from a few simple geometric shapes: circles, rounded rectangles and rounded triangles. No sharp corners.
Solid flat colour fills only. At most one darker flat shade per shape for a simple cut shadow, and one small flat highlight shape. No gradients, no soft or ambient-occlusion shadows, no glossy shine, no texture, no 3D, no clay or plastic look.
No outlines (or, if needed, the same thick rounded outline everywhere). Big simple forms, few details, clean silhouette, readable at small size.
Palette: bun cream #FFF1DC, bun shade #F3D6B0, pleats #E7B676, cheeks #FF9DA7, eyes/mouth #3A2A22, green #3CC57A, light green #C8F7A6, blue #4B9DFF, light blue #C6EBFF, purple #9A7BFF, light purple #ECE4FF, orange #FF9D35, yellow #FED756, red lantern #F2545B.
```

## 0. Model sheet nhân vật Baobao
```
[STYLE]
Character model sheet of "Baobao", a cute steamed bun (baozi) mascot.
Body: one wide dome shape (flat bottom, rounded top), cream colour, a flat shade on the lower-right side.
On top: a small pleated knot made of 7 rounded petal shapes meeting in a small circle.
Face in the lower half: two small dark oval eyes, a small open smile that leans slightly to one side, two pink oval cheeks. Tiny rounded-rectangle arms, no legs.
Show: front view, 3/4 view, and 6 expressions (happy, cheering, sleepy, surprised, thinking, sad).
White background, evenly spaced, no text.
```

## 1. App icon (1024×1024)
Icon chính hiện tại: bánh bao cười, có hơi nóng bốc lên và hai ngôi sao lấp lánh, trên nền nâu đậm.
```
[STYLE]
iOS app icon, 1024x1024, full-bleed square (no rounded corners, no border; iOS masks it).
Baobao (attached sheet) centred and large, about 70% of the canvas, happy face with an open smile.
Three simple rounded steam lines above the knot, two small 4-point sparkles left and right.
Background: one flat colour, warm dark brown #2B211B (or try: green #3CC57A).
No text, no gradient, no drop shadow.
```
Icon phụ, mỗi icon một prompt. Giữ nguyên 4 dòng đầu ở trên, chỉ thay câu chủ đề:
- **Panda:** "a round panda face built from circles, white face, black ears and eye patches, pink cheeks, on flat green #3CC57A". Thay Baobao bằng gấu trúc.
- **Lantern:** "Baobao holding a red round Chinese lantern with a yellow tassel, on flat red-orange".
- **Tea:** "Baobao next to a small cup of green tea with steam, on flat cream".
- **Fan:** "Baobao with a round folding fan, on flat purple".
- **Brush:** "Baobao holding a calligraphy brush, a single ink stroke beside it, on flat light blue".
- **Steamer:** "Baobao peeking out of a round bamboo steamer basket, on flat green".
- **Hello:** "Baobao waving one hand, a speech bubble with 你好, on flat yellow".

## 2. Các tư thế của Baobao (nền trong suốt, 1024×1024)
Mỗi tư thế một prompt: `[STYLE]` + "Baobao (attached sheet), transparent background, centred, no text," rồi thêm câu riêng:
- **cheer:** "jumping with joy, holding a gold medal with a red ribbon, flat confetti pieces around".
- **books:** "sitting and reading an open book, a small stack of two books beside it".
- **brush:** "holding a big calligraphy brush, a black ink stroke on a small paper sheet".
- **empty:** "looking around curiously with a magnifying glass, slightly puzzled".
- **sleep:** "sleeping on a small flat cloud, eyes closed, 'Zzz' as rounded letters, a tiny cup of tea beside it".

## 3. Banner trang (tỉ lệ ngang 2:1 hoặc 16:9)
Chừa trống nửa trái để đặt chữ, đặt cảnh ở nửa phải.
```
[STYLE]
Wide banner illustration, 2:1, left half mostly empty flat background for text, scene on the right half.
Flat layered scenery: background hills as simple rounded flat shapes in 2–3 tones, flat sky colour, simple round clouds.
No gradients in the sky (flat bands are fine). No text.
Scene: <CẢNH>
```
| Hình | `<CẢNH>` | Màu trời |
|---|---|---|
| home-hero | Baobao reading a book on grass, a cherry-blossom branch at the top right, falling petals | flat peach #FFD9B8 |
| path-hero | Baobao walking up a stone path over a green hill, a small pavilion and the sun at the top | flat mint #CFF3E2 |
| level-1 | Temple of Heaven (round 3-tier blue roof) on white steps, pink blossom bushes | flat mint |
| level-2 | Great Wall winding over green hills, one watchtower | flat light blue #C6EBFF |
| level-3 | red pavilion on a lake with a stone bridge, lotus leaves and pink lotus, willow branch | flat lavender #ECE4FF |
| level-4 | Potala Palace (white and red walls) on a hill, a snowy mountain behind | flat lilac |
| level-5 | Guilin karst mountains by a river, a small bamboo raft | flat pink #FFE0EA |
| level-6 | Forbidden City gate with yellow roof and red walls, red lanterns hanging at the top right | flat coral #FFD2C4 |

## 4. Banner nhóm bộ thủ (1400×493, tỉ lệ ≈ 3:1)
Giữ màu nền của từng banner như bản cũ (màu lấy mẫu từ hình hiện tại), để màu từng nhóm bộ thủ trong app không đổi. Nền là **một màu phẳng duy nhất, phủ kín cả khung**. Vật nằm gọn ở 1/3 bên phải, 2/3 bên trái để trống.
```
[STYLE]
Wide 3:1 banner (1400x493). The whole background is ONE flat solid colour <MÀU NỀN>, edge to edge, no gradient, no vignette, no pattern.
Left two-thirds empty. One small group of simple, iconic objects on the right third, sitting on a flat rounded ground shape in a slightly darker tint of the background.
No text.
Objects: <VẬT>
```
| Tên file | `<MÀU NỀN>` | `<VẬT>` |
|---|---|---|
| `radical-nature.jpg` | mint `#BCF2E0` | a green hill with a waterfall and a small river, a round tree, a small sun with a cloud, a little cream horse, bamboo |
| `radical-mind.jpg` | lavender `#E8D3FC` | a big red heart and a white speech bubble, two small yellow sparkles |
| `radical-things.jpg` | periwinkle `#D4D6FD` | a small Chinese house with a grey tiled roof and red door, an open book, a rice bowl, a little wooden cart |
| `radical-action.jpg` | sky blue `#BDE6FE` | a friendly white hand character waving (simple face on the palm), a small open book, two round oranges, green leaves |
| `radical-body.jpg` | peach `#FFCCC1` | a round cream face with a smile, one ear on its side and a small foot next to it, on a flat pink round pedestal |
| `radical-people.jpg` | pink `#FFD7E8` | a small family of three (dad, mum, child) holding hands on a grass patch, pink blossoms |

## Sau khi có hình
Gửi lại hình cho Claude. Claude sẽ cắt nền, thay vào `Assets.xcassets` (giữ nguyên tên file) và dùng lại hình cho bản web.
