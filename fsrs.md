# Lịch ôn FSRS trong app iOS

Tài liệu này giải thích cách app Baobao (iOS) quyết định **khi nào một từ quay lại để ôn**. Toàn bộ thuật toán nằm trong `Shared/Model/FSRS.swift`; phần dùng nó nằm ở `Model/Progress.swift`, `Views/Review/ReviewView.swift`, `Views/Shell/RootView.swift` và `Services/Reminders.swift`.

App dùng **FSRS-6**, cùng thuật toán với web (thư viện `ts-fsrs` 5.4.2) và Anki. Công thức và tham số giống hệt web, kể cả cách tính ngày (mục 6).

---

## 1. Ý tưởng chính

Mỗi từ đã học là một **thẻ** (`Card`). FSRS mô tả trí nhớ của bạn về thẻ đó bằng hai con số:

| Con số | Ý nghĩa | Khoảng |
|---|---|---|
| **Stability (S)** | Số ngày cho tới khi khả năng nhớ còn 90%. S = 10 nghĩa là sau 10 ngày, bạn còn 90% khả năng nhớ. | 0,001 – 36500 |
| **Difficulty (D)** | Độ khó của từ với bạn. Càng khó thì S càng tăng chậm sau mỗi lần nhớ. | 1 – 10 |

Từ hai con số này, FSRS tính được **Retrievability (R)**: xác suất bạn còn nhớ từ đó sau *t* ngày.

Mục tiêu: hẹn thẻ quay lại **đúng lúc R rơi xuống mức bạn chọn** (Desired retention, mặc định 90%). Quá sớm thì phí công ôn; quá muộn thì đã quên.

Mỗi lần ôn, bạn chọn một trong 4 mức:

| Nút | Nghĩa |
|---|---|
| **Again** | Không nhớ |
| **Hard** | Nhớ nhưng rất vất vả |
| **Good** | Nhớ bình thường |
| **Easy** | Nhớ ngay, không cần nghĩ |

Trên màn Review, bạn bấm nút hoặc vuốt: trái = Again, xuống = Hard, phải = Good, lên = Easy. Dòng chữ nhỏ dưới mỗi nút (ví dụ `10m`, `3d`, `2mo`) là thời gian thẻ sẽ quay lại nếu bạn chọn nút đó.

---

## 2. Bốn trạng thái của thẻ

```mermaid
flowchart LR
    New([New]) -- "Again / Hard / Good" --> Learning([Learning])
    Learning -- "Again / Hard /<br>Good (bước 1)" --> Learning
    Learning -- "Good (bước cuối) / Easy" --> Review([Review])
    New -- Easy --> Review
    Review -- "Hard / Good / Easy<br>(hẹn theo ngày)" --> Review
    Review -- Again --> Relearning([Relearning])
    Relearning -- "Good / Easy" --> Review
    Relearning -- "Again / Hard" --> Relearning
```

| Trạng thái | Khi nào | Hẹn lại theo |
|---|---|---|
| **New** | Vừa đánh dấu "đã học" trong bài, chưa ôn lần nào. Đến hạn ngay. | — |
| **Learning** | Đang qua các bước học ngắn lần đầu. | Phút |
| **Review** | Đã thuộc, đang được giãn ra theo ngày. | Ngày |
| **Relearning** | Thẻ Review bị quên (Again), đang học lại. | Phút |

Một thẻ được coi là **"known" (đã nhớ lâu)** khi ở trạng thái Review và S ≥ 21 ngày, giống web.

---

## 3. Các bước học ngắn (tính bằng phút)

Giống mặc định của ts-fsrs, web và Anki: **bước học 1 phút, 10 phút**; **bước học lại 10 phút**.

**Bước là gì:** bước cho biết từ đã đi được bao xa trong buổi học hôm đó, tức còn mấy lần bấm Good nữa thì app hẹn nó sang ngày khác. Từ mới có hai bước: bước 1 và bước 2 (bước cuối). Bấm **Good ở bước cuối** thì từ "tốt nghiệp" và được hẹn theo ngày.

Bước và thời gian chờ là hai chuyện riêng: **thời gian chờ do nút bạn bấm quyết định**.

| Nút | Bước | Gặp lại sau |
|---|---|---|
| Again | về bước 1 | **1 phút** |
| Hard | đứng yên ở bước hiện tại (bước 1 hay bước 2 đều vậy) | **6 phút**, trung bình của 1 và 10 phút |
| Good | lên bước 2 | **10 phút** |
| Good ở bước 2 | tốt nghiệp | hẹn theo ngày |
| Easy | bỏ qua mọi bước | hẹn theo ngày |

Hard nghĩa là nhớ được nhưng chật vật: không cho lên bước, nhưng cũng không bắt chờ ngắn như Again. Ví dụ đang ở bước 2 mà bấm Hard thì vẫn ở bước 2 và gặp lại sau 6 phút, không phải 10 phút.

Sơ đồ từng nút ở từng bước (số phút là thời gian chờ tới lần gặp lại):

**Từ mới**

```mermaid
flowchart LR
    S(("Từ mới"))
    S -- Again --> R1["Bước 1 · 1 phút"]
    S -- Hard --> R2["Bước 1 · 6 phút"]
    S -- Good --> R3["Bước 2 · 10 phút"]
    S -- Easy --> R4["Review · hẹn theo ngày"]
```

**Đang ở bước 1**

```mermaid
flowchart LR
    S(("Bước 1"))
    S -- Again --> R1["Bước 1 · 1 phút"]
    S -- Hard --> R2["Bước 1 · 6 phút"]
    S -- Good --> R3["Bước 2 · 10 phút"]
    S -- Easy --> R4["Review · hẹn theo ngày"]
```

**Đang ở bước 2** (bước cuối)

```mermaid
flowchart LR
    S(("Bước 2"))
    S -- Again --> R1["Bước 1 · 1 phút"]
    S -- Hard --> R2["Bước 2 · 6 phút"]
    S -- Good --> R3["Review · hẹn theo ngày"]
    S -- Easy --> R4["Review · hẹn theo ngày"]
```

**Relearning** (từ bị quên khi ôn, một bước 10 phút)

```mermaid
flowchart LR
    S(("Relearning"))
    S -- Again --> R1["Relearning · 10 phút"]
    S -- Hard --> R2["Relearning · 15 phút"]
    S -- Good --> R3["Review · hẹn theo ngày"]
    S -- Easy --> R4["Review · hẹn theo ngày"]
```

Ví dụ, học từ 你好 lúc 10:00:

| Trường hợp | Diễn biến |
|---|---|
| Nhớ ngay | 10:00 **Good** → bước 2 (bỏ qua bước 1), gặp lại 10:10 · 10:10 **Good** → tốt nghiệp, gặp lại khoảng 2 ngày sau |
| Lần đầu chưa nhớ | 10:00 **Again** → bước 1, gặp lại 10:01 · 10:01 **Good** → bước 2, gặp lại 10:11 · 10:11 **Good** → tốt nghiệp |
| Quên giữa chừng | 10:00 **Good** → bước 2 · 10:10 **Again** → về bước 1, gặp lại 10:11 · 10:11 **Good** → bước 2 · 10:21 **Good** → tốt nghiệp |

Từ đã hẹn theo ngày mà bạn quên (bấm Again khi ôn) sang **Relearning**, chỉ có **một bước 10 phút**: bấm Good là được hẹn theo ngày trở lại.

Chi tiết từng nút theo trạng thái:

### Thẻ New

| Bấm | Kết quả |
|---|---|
| Again | Learning, bước 1, quay lại sau **1 phút** |
| Hard | Learning, bước 1, quay lại sau **6 phút** (trung bình của 1 và 10) |
| Good | Learning, bước 2, quay lại sau **10 phút** |
| Easy | Bỏ qua các bước, sang **Review**, hẹn theo ngày |

### Thẻ Learning

| Bấm | Kết quả |
|---|---|
| Again | Về bước 1, sau **1 phút** |
| Hard | Giữ nguyên bước, sau **6 phút** |
| Good ở bước 1 | Lên bước 2, sau **10 phút** |
| Good ở bước 2 / Easy | **Tốt nghiệp** sang Review, hẹn theo ngày |

### Thẻ Relearning (chỉ có một bước 10 phút)

| Bấm | Kết quả |
|---|---|
| Again | Ở lại, sau **10 phút** |
| Hard | Ở lại, sau **15 phút** (1,5 × 10) |
| Good / Easy | Đã qua bước cuối, về **Review**, hẹn theo ngày |

Vì vậy bấm Good ở bước cuối là thẻ được hẹn sang ngày. Các lần ôn trong cùng ngày giúp trí nhớ rất ít, nên app chỉ cần vài bước ngắn để chắc bạn đã nhớ lại, rồi để FSRS giãn ra theo ngày.

### Thẻ Review bị quên

Bấm **Again** trên thẻ Review: số lần quên (`lapses`) tăng 1, thẻ sang **Relearning** và quay lại sau **10 phút**.

---

## 4. Công thức FSRS-6

### 4.1. Tham số

21 trọng số mặc định của FSRS-6 (giống `generatorParameters().w` của ts-fsrs):

```
w = [0.212, 1.2931, 2.3065, 8.2956, 6.4133, 0.8334, 3.0194, 0.001, 1.8722, 0.1666, 0.796,
     1.4835, 0.0614, 0.2629, 1.6483, 0.6014, 1.8729, 0.5425, 0.0912, 0.0658, 0.1542]
```

App có thể tính bộ trọng số riêng cho bạn từ lịch sử ôn (Settings › Optimize, `Optimizer.swift`):

- **Khi nào:** khi có ít nhất 1.000 lượt ôn và 400 lượt cách lần trước từ 7 ngày trở lên. Lúc đó trong Review có nút nhắc. Các lần sau chờ số lượt ôn tăng gấp đôi.
- **Cách tính:** tìm bộ trọng số đoán đúng nhất các lượt nhớ/quên, nhưng không đi quá xa bộ mặc định khi dữ liệu còn ít.
- **Kiểm tra trước khi dùng:** chia từ thành 5 nhóm, lần lượt tính trên 4 nhóm và thử trên nhóm còn lại; chỉ dùng bộ mới nếu nó đoán đúng hơn bộ đang dùng.
- **Áp dụng:** từ lượt chấm kế tiếp, các thẻ đã xếp lịch giữ nguyên ngày. Bộ trọng số được sync sang web, có trong backup, và widget cũng dùng.

Kí hiệu: $G$ là mức bấm (Again = 1, Hard = 2, Good = 3, Easy = 4), $t$ là số ngày đã trôi qua kể từ lần ôn trước, $w_i$ là trọng số thứ $i$ trong mảng trên (đếm từ 0).

### 4.2. Đường quên (retrievability)

```math
\begin{aligned}
\text{DECAY} &= -w_{20} = -0.1542 \\
\text{FACTOR} &= 0.9^{1/\text{DECAY}} - 1 \\
R(t, S) &= \left(1 + \text{FACTOR} \cdot \frac{t}{S}\right)^{\text{DECAY}}
\end{aligned}
```

FACTOR được chọn để **$R(S, S) = 90\%$**. Ví dụ với S = 10 ngày:

| t (ngày) | 1 | 2 | 5 | 10 | 20 |
|---|---|---|---|---|---|
| R | 98,6% | 97,3% | 94,0% | 90,0% | 84,6% |

Trang của từng từ có thẻ **Memory** (`WordMemory`) vẽ đường này: phần đã qua dựng lại từ các lượt ôn còn giữ (và `ReviewArchive`), phần nét đứt là dự đoán nếu không ôn nữa. Nó chỉ đọc dữ liệu, không đổi lịch ôn.

### 4.3. Lần chấm đầu tiên (thẻ New)

```math
\begin{aligned}
S_0(G) &= \max\left(w_{G-1},\ 0.1\right) \\
D_0(G) &= \mathrm{clamp}\left(w_4 - e^{w_5 (G-1)} + 1,\ 1,\ 10\right)
\end{aligned}
```

| Bấm | S₀ (ngày) | D₀ |
|---|---|---|
| Again | 0,212 | 6,41 |
| Hard | 1,293 | 5,11 |
| Good | 2,307 | 2,12 |
| Easy | 8,296 | 1,00 (công thức ra −4,77, bị chặn về 1) |

### 4.4. Difficulty sau mỗi lần chấm

```math
\begin{aligned}
\Delta D &= -w_6 \, (G - 3) \\
D' &= D + \Delta D \cdot \frac{10 - D}{9} \\
D^{+} &= \mathrm{clamp}\left(w_7 \, D_0(\text{Easy}) + (1 - w_7) \, D',\ 1,\ 10\right)
\end{aligned}
```

$D^{+}$ là Difficulty mới sau lần chấm.

- Dòng đầu: Again/Hard làm D tăng, Easy làm D giảm, Good giữ nguyên.
- Dòng hai: D càng gần 10 thì càng khó tăng thêm.
- Dòng cuối kéo D rất nhẹ về mức của Easy ($w_7 = 0{,}001$), để D không bị kẹt mãi ở 10.

### 4.5. Stability sau mỗi lần chấm

Có ba trường hợp. Trường hợp nào được dùng phụ thuộc vào **t** và **G**:

**a) Ôn trong cùng ngày (t = 0)**, áp dụng cho mọi trạng thái:

```math
\begin{aligned}
\text{SInc} &= e^{w_{17} (G - 3 + w_{18})} \cdot S^{-w_{19}} \\
\text{SInc} &= \max(\text{SInc},\ 1) \quad (G \ge \text{Hard}) \\
S^{+} &= S \cdot \text{SInc}
\end{aligned}
```

$S^{+}$ là Stability mới sau lần chấm. Dòng giữa bảo đảm Hard/Good/Easy trong ngày không bao giờ làm giảm S.

**b) Nhớ được (Hard/Good/Easy) sau ít nhất 1 ngày:**

```math
S^{+} = S \left(1 + e^{w_8} \, (11 - D) \, S^{-w_9} \left(e^{w_{10} (1 - R)} - 1\right) \cdot k\right),
\qquad
k = \begin{cases}
w_{15} = 0{,}60 & \text{Hard} \\
1 & \text{Good} \\
w_{16} = 1{,}87 & \text{Easy}
\end{cases}
```

Theo công thức này, S tăng nhiều hơn khi:
- **D thấp** (từ dễ);
- **S hiện tại nhỏ** (lúc mới học, mỗi lần nhớ được tăng mạnh hơn);
- **R thấp**, tức đã để lâu gần quên mà vẫn nhớ ra. Đây là lý do ôn lại quá sớm gần như vô ích.

**c) Quên (Again) sau ít nhất 1 ngày:**

```math
\begin{aligned}
S_f &= w_{11} \, D^{-w_{12}} \left((S + 1)^{w_{13}} - 1\right) e^{w_{14} (1 - R)} \\
S^{+} &= \min\left(\max\left(\frac{S}{e^{w_{17} w_{18}}},\ 0.001\right),\ S_f\right)
\end{aligned}
```

Tất cả giá trị S đều bị chặn trong khoảng 0,001 – 36500.

### 4.6. Từ Stability ra khoảng hẹn (số ngày)

```math
\begin{aligned}
I &= \mathrm{round}\left(\frac{S}{\text{FACTOR}} \left(r^{1/\text{DECAY}} - 1\right)\right) \\
I &= \mathrm{clamp}\left(I,\ 1,\ I_{\max}\right)
\end{aligned}
```

$I$ là khoảng hẹn (ngày), $r$ là Desired retention, $I_{\max}$ là Maximum interval.

Với retention 90%, khoảng hẹn **bằng đúng S** (làm tròn). Retention khác thì nhân thêm một hệ số:

| Desired retention | 80% | 85% | **90%** | 95% | 97% | 99% |
|---|---|---|---|---|---|---|
| Khoảng hẹn so với mức 90% | ×3,32 | ×1,91 | **×1** | ×0,40 | ×0,22 | ×0,07 |

Ví dụ: thẻ có S = 30 ngày, ở 95% sẽ hẹn sau khoảng 12 ngày; ở 80% sẽ hẹn sau khoảng 100 ngày.

### 4.7. Thứ tự Hard ≤ Good < Easy

Khi thẻ Review được ôn, app tính khoảng hẹn cho cả ba nút rồi ép:

```math
\begin{aligned}
I_{\text{hard}} &= \min\left(I_{\text{hard}},\ I_{\text{good}}\right) \\
I_{\text{good}} &= \max\left(I_{\text{good}},\ I_{\text{hard}} + 1\right) \\
I_{\text{easy}} &= \max\left(I_{\text{easy}},\ I_{\text{good}} + 1\right)
\end{aligned}
```

Nhờ vậy, ba nút luôn cách nhau ít nhất 1 ngày (ví dụ `1d / 2d / 3d`), kể cả khi S còn nhỏ và cả ba cùng làm tròn về 1.

---

## 5. Fuzz: dàn thẻ ra các ngày khác nhau

Nếu không có fuzz, 20 từ học cùng một buổi sẽ luôn quay lại cùng một ngày. Fuzz cộng hoặc trừ ngẫu nhiên vài ngày, giống ts-fsrs:

```math
\begin{aligned}
\delta &= 1 + 0{,}15 \, \ell_{[2.5,\,7)} + 0{,}10 \, \ell_{[7,\,20)} + 0{,}05 \, \ell_{[20,\,\infty)} \\
\text{lo} &= \max\left(2,\ \mathrm{round}(I - \delta)\right), \qquad \text{hi} = \min\left(\mathrm{round}(I + \delta),\ I_{\max}\right) \\
\text{lo} &\ge t + 1 \quad (I > t) \\
I^{*} &= \mathrm{randint}\left(\text{lo},\ \text{hi}\right)
\end{aligned}
```

$I^{*}$ là khoảng hẹn thật: một số nguyên ngẫu nhiên từ lo tới hi. $\ell_{[a,\,b)}$ là phần của khoảng hẹn $I$ nằm trong khoảng $a$–$b$ ngày. Dòng thứ ba bảo đảm thẻ không bị hẹn sớm hơn lần trước.

- Khoảng hẹn **dưới 2,5 ngày không bị fuzz**: lệch ±1 ngày đã là ±50%, quá nhiều.
- Ví dụ: 3 ngày → 2–4; 7 ngày → 5–9; 30 ngày → 27–33; 100 ngày → 93–107.
- Số ngẫu nhiên được **gieo từ mã từ và thời điểm ôn trước**. Nhờ vậy, chữ nhỏ dưới nút luôn khớp với kết quả khi bấm. Web dùng bộ sinh ngẫu nhiên khác, nên cùng một thẻ có thể lệch 1–2 ngày giữa hai app.

---

## 6. Ngày học bắt đầu lúc 4 giờ sáng

Giống Anki, một **ngày học** chạy từ **4:00 sáng hôm nay đến 3:59 sáng hôm sau**, theo giờ của máy. Học lúc 2 giờ sáng vẫn tính là tối hôm trước. Streak, số phút học, widget và chip "N today" cũng theo mốc này.

- **Giờ đến hạn của thẻ Review** giữ **đúng giờ chấm**, giống web: chấm Good lúc 21:37, hẹn 3d → đến hạn 21:37 ba ngày sau. Thông báo nhắc làm tròn lên giờ chẵn (mục 9).
- **Số ngày đã trôi qua (t)** trong công thức là số ngày học, không phải số giờ chia 24. Thẻ hẹn 1d chấm lúc 21:00 mà ôn lúc 20:00 hôm sau (sớm 1 tiếng) vẫn được tính t = 1.

Các bước tính bằng phút (1m, 6m, 10m, 15m) cũng giữ đúng giờ.

Bản trước từng dồn giờ đến hạn về 4:00 sáng; lần mở app đầu tiên sau khi cập nhật, các thẻ đó được trả về giờ của lần chấm cuối.

**Web cũng vậy:** ts-fsrs vốn đếm ngày theo giờ UTC (ở Việt Nam, ngày mới bắt đầu lúc 7:00 sáng), nên web tự đếm lại theo mốc 4:00 (`createFsrs6Scheduler`).

---

## 7. Màn Review chọn thẻ nào

### Thẻ nào được coi là đến hạn (`Progress.isDue`)

- Thẻ có giờ đến hạn ≤ bây giờ.
- **Learn ahead:** thẻ Learning hoặc Relearning có hạn trong vòng *Learn ahead* phút tới (mặc định 20) cũng được tính là đến hạn. Vì vậy, thẻ vừa bấm Again hoặc Hard thường hiện lại gần như ngay. Web chỉ cho học trước khi không còn thẻ nào khác; iOS cố ý giữ cách hiện tại.
- Chỉ tính thẻ của khoá đang chọn (HSK 2.0 hoặc 3.0). Tiến độ hai khoá tách riêng.

### Thứ tự hiện thẻ

Giống web: **thẻ Review đến hạn trước** (quá hạn lâu nhất trước), **rồi tới thẻ đang học** (theo giờ đến hạn).

### Thẻ kế tiếp

Trên đầu màn Review có dòng "Next card in 12m, at 14:37": lúc thẻ tiếp theo vào hàng chờ (`Progress.nextArrival`), kể cả khi đang ôn. Thẻ đang học vào sớm hơn giờ đến hạn một khoảng learn-ahead.

### Trong một ngày

- **Thẻ Review chỉ ra một đợt mỗi ngày.** Đã chấm Hard/Good/Easy thì sớm nhất 4:00 sáng mai mới quay lại.
- Trong ngày vẫn có thêm: thẻ vừa bấm Again hoặc Hard (sau 10–15 phút), các bước 1m/10m của từ mới, và từ mới bạn vừa đánh dấu đã học.
- Muốn ôn thêm thẻ chưa đến hạn thì dùng **Custom study**: lật thẻ tuỳ thích, lịch ôn không thay đổi.

### Chip "N today"

Đếm số lượt ôn trong ngày học hiện tại (từ 4:00 sáng), chỉ tính khoá đang chọn. Thời gian học, mục tiêu mỗi ngày và chuỗi ngày học (streak) cũng theo mốc này.

### Số trên tab Review

Số đỏ trên tab Review là số thẻ đang đến hạn. Bộ đếm thời gian học của app (cứ 15 giây một lần khi app mở) kiểm tra lại con số này, nên thẻ đến hạn theo thời gian cũng làm số tăng.

---

## 8. Cài đặt (Settings › Spaced repetition)

| Cài đặt | Lựa chọn | Mặc định | Tác dụng |
|---|---|---|---|
| **Desired retention** | 80, 85, 90, 95, 99% | 90% | Mức nhớ mục tiêu khi thẻ quay lại. Cao hơn thì khoảng hẹn ngắn hơn và nhiều lượt ôn hơn (bảng ở mục 4.6). App chặn trong khoảng 70–99%. |
| **Maximum interval** | 1, 3, 5, 8, 10 năm | 10 năm | Khoảng hẹn dài nhất. App chặn trong khoảng 1–36500 ngày. |
| **Learn ahead** | Tắt, 10, 20, 30, 60 phút | 20 phút | Cho thẻ đang học hiện sớm (mục 7). |
| **New words a day** | 5, 10, 15, 20, 30 hoặc số bất kỳ | 20 | Số từ mới tối đa đưa vào ôn mỗi ngày. |
| **Optimize** | — | Bộ chuẩn | Tính trọng số riêng từ lịch sử ôn (mục 4.1). |
| **Restore Defaults** | — | — | Trả bốn cài đặt trên về mặc định, không đụng tới Optimize. |

- Thay đổi chỉ áp dụng **cho các lần chấm sau**. Thẻ đã có giờ hẹn giữ nguyên, giống web và Anki.
- Mặc định và khoảng giới hạn giống web. Các cài đặt này và bộ trọng số riêng được sync hai chiều; bên đổi sau cùng được giữ.

---

## 9. Thông báo nhắc ôn

Settings › **Review reminders** (mặc định bật). Đây là thông báo cục bộ trên máy, không cần server.

- **Mỗi lần thoát app**, app xoá lịch nhắc cũ và đặt tối đa **8** thông báo mới:
  - Giờ đến hạn của mỗi thẻ được **làm tròn lên giờ chẵn**: thẻ đến hạn 21:37 thì nhắc lúc 22:00. Không có giờ im lặng.
  - Nếu chọn **Remind at** một giờ cố định, mọi thẻ chờ tới giờ đó, nên mỗi ngày tối đa một thông báo.
  - Mỗi thông báo ghi tổng số thẻ đã đến hạn tính tới lúc đó, ví dụ "12 words are due", và đặt con số đó lên icon app.
- **Thẻ đã quá hạn khi bạn thoát app** được cộng vào số đếm, nhưng không tự tạo một thông báo riêng.
- **Mở app** thì số trên icon về 0.
- Nếu bạn tắt thông báo của Baobao trong Cài đặt iOS, Settings của app sẽ báo và có nút mở thẳng trang cài đặt đó.

---

## 10. Sync và backup với web

Sync (Settings › Sync) gửi thẻ, lượt ôn và cài đặt giữa các thiết bị dùng chung một Sync Key, có mã hóa đầu cuối. Thẻ ôn ở thiết bị nào thì giữ giờ hẹn của thiết bị đó.

Backup (Settings › Export / Restore) dùng định dạng của web (`learn-chinese`, version 5), nên tiến độ chuyển qua lại được giữa hai app.

**Lịch sử ôn:** app và web giữ chi tiết mọi lượt ôn trong 90 ngày. Các lượt cũ hơn của mỗi từ được gộp thành một dòng (`ReviewArchive`): số lượt, số lần Again, số lần quên và đúng trạng thái FSRS sau lượt cuối được gộp. Lịch được tính lại từ dòng đó nên ra cùng kết quả như còn đủ lịch sử; huy hiệu và Stats cộng thêm các con số này.

- Mỗi thẻ mang theo S, D, trạng thái, bước học, giờ đến hạn, lần ôn cuối và số lần quên. Các cài đặt ở mục 8 và bộ trọng số đang dùng cũng đi kèm.
- Các lượt đã gộp vẫn được giữ ở dạng gọn trên iPhone (`OldAnswers`: thời điểm và mức chấm, 5 byte mỗi lượt), để tính trọng số riêng (Optimize). Phần này không sync, nhưng có trong backup. Huấn luyện chỉ dùng được từ nào còn đủ lượt từ lần đầu (số lượt bằng `reps` của `ReviewArchive`).

---

## 11. Ví dụ thật

Các con số dưới đây là kết quả chạy thật (không fuzz, retention 90%); mỗi lần ôn đều đúng lúc thẻ đến hạn.

**Từ dễ, lần nào cũng Good:**

| Lần | Bấm | Sau khi chấm | Hẹn lại |
|---|---|---|---|
| 1 | Good | Learning, S 2,31, D 2,12 | 10 phút |
| 2 | Good | Review, S 2,31 | 2 ngày |
| 3 | Good | S 10,97 | 11 ngày |
| 4 | Good | S 46,3 | 46 ngày |
| 5 | Good | S 163 | ~5 tháng |
| 6 | Good | S 498 | ~16 tháng |

**Biết rồi, bấm Easy ngay lần đầu:** S 8,30, D 1,00 → 8 ngày; Good tiếp → S 38,9 → 39 ngày.

**Quên giữa chừng:** sau ba lần Good (S 10,97), bấm Again → S 1,54, D tăng từ 2,10 lên 7,39, học lại sau 10 phút. Từ đó các khoảng hẹn ngắn hơn hẳn, vì D cao làm S tăng chậm.

---

## 12. Kiểm tra

- **Tự kiểm tra lúc mở app (bản DEBUG)**: `FSRS.selfCheck()` gồm các bài sau.
  - Các bước 1m/6m/10m.
  - Easy bỏ qua bước học.
  - Hard < Good < Easy, cách nhau ít nhất 1 ngày.
  - Again làm S giảm.
  - Fuzz trong khoảng 27–33 ngày cho thẻ 30 ngày.
  - Mốc 4 giờ sáng theo giờ Việt Nam.
- **Đối chiếu với ts-fsrs**: 5 chuỗi chấm điểm khác nhau cho ra S và D **giống hệt** ts-fsrs 5.4.2 (khi tắt fuzz). Với một bộ trọng số riêng, 6.000 lượt ôn ngẫu nhiên cho kết quả lệch không quá 1 phần triệu (do ts-fsrs làm tròn 8 chữ số).
