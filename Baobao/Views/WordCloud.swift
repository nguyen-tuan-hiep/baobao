import SwiftUI

/// The learned-word count, over a word cloud of up to 320 learned words: the longer a word is remembered
/// (FSRS stability) the bigger it is, packed from the middle out to fill the whole box, corners too.
struct WordCloud: View {
    let count: Int
    /// Each word with its weight, here its FSRS stability in days (0 until reviewed).
    let words: [(word: Word, weight: Double)]
    @State private var width: CGFloat = 0
    @State private var placed: [Placed] = []
    @State private var shown = false

    struct Placed: Identifiable {
        let id: String
        let text: String
        let size: CGFloat
        let color: Color
        let center: CGPoint
    }

    private static let limit = 320
    /// A soft ten-colour set, so no single word shouts.
    private static let colors: [UInt32] = [0xe15759, 0x76b7b2, 0xf28e2b, 0xedc948, 0xb07aa1, 0x59a14f, 0x9c755f, 0xff9da7, 0xbab0ac, 0x4e79a7]
    /// Wider than tall: a tall cloud pushed the rest of the page far down.
    private var height: CGFloat { words.count <= 30 ? 160 : words.count <= 100 ? 200 : 240 }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Words learned").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
            Text("\(Text("\(count)").font(.display(40, .black)))\(Text(count == 1 ? " word" : " words").font(.display(20, .bold)))")
                .monospacedDigit().contentTransition(.numericText())
            Text("The bigger the word, the longer you'll remember it.")
                .font(.caption.weight(.semibold)).foregroundStyle(Ink.secondary)
            ZStack(alignment: .topLeading) {
                ForEach(Array(placed.enumerated()), id: \.element.id) { i, p in
                    Text(p.text)
                        .font(.han(p.size)).fontWeight(.semibold)
                        .foregroundStyle(p.color)
                        .fixedSize()
                        .position(p.center)
                        .opacity(shown ? 1 : 0)
                        .scaleEffect(shown ? 1 : 0.6)
                        .animation(.spring(duration: 0.5, bounce: 0.3).delay(Double(i) * 0.015), value: shown)
                }
            }
            .frame(maxWidth: .infinity, minHeight: height, maxHeight: height)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            .accessibilityHidden(true)
        }
        .padding(20)
        .glassCard(radius: 32)
        .onChange(of: width) { layout() }
        .onChange(of: words.count) { layout() }
    }

    private func layout() {
        guard width > 0 else { return }
        let top = words.sorted { $0.weight > $1.weight }.prefix(Self.limit)
        let maxW = top.map { log1p($0.weight) }.max() ?? 0
        let (lo, hi): (CGFloat, CGFloat) = top.count <= 30 ? (20, 48) : top.count <= 100 ? (12, 30) : (10, 24)
        let items = top.map { w -> (id: String, text: String, size: CGFloat, color: Color) in
            let hash = w.word.id.unicodeScalars.reduce(0) { $0 &+ Int($1.value) }
            // Before any review every weight is 0; a small per-word jitter still gives the cloud some rhythm.
            let jitter = Double(hash % 7) / 7 * 0.35
            let share = maxW > 0 ? log1p(w.weight) / maxW * 0.65 + jitter : jitter + 0.2
            return (w.word.id, w.word.hanzi, lo + (hi - lo) * CGFloat(min(share, 1)), Color(hex: Self.colors[hash % Self.colors.count]))
        }.sorted { $0.size > $1.size }
        // Hanzi are square, so a word is about its size wide per character.
        let boxes = items.map { CGSize(width: $0.size * CGFloat($0.text.count) * 1.02 + 4, height: $0.size * 1.15 + 2) }
        let area = CGSize(width: width, height: height)
        // Some tens of ms for 320 words, off the main thread all the same.
        Task {
            let rects = await Task.detached { Self.pack(boxes, in: area) }.value
            placed = zip(items, rects).compactMap { item, r in
                r.map { Placed(id: item.id, text: item.text, size: item.size, color: item.color, center: CGPoint(x: $0.midX, y: $0.midY)) }
            }
            shown = false
            withAnimation { shown = true }
        }
    }

    /// Places each box, biggest first, at the first free spot on rings of the area's own shape growing out from the middle,
    /// so the cloud fills the box to its corners (an elliptical spiral left them empty). A box that finds no room is left out.
    nonisolated static func pack(_ sizes: [CGSize], in area: CGSize) -> [CGRect?] {
        let bounds = CGRect(origin: .zero, size: area)
        let aspect = area.width / max(area.height, 1), mid = CGPoint(x: area.width / 2, y: area.height / 2)
        // Placed boxes by 24 pt cell, so a try only checks its neighbours.
        let cell: CGFloat = 24
        var grid: [Int: [CGRect]] = [:]
        func cells(_ r: CGRect) -> [Int] {
            let x0 = Int(r.minX / cell), x1 = Int(r.maxX / cell), y0 = Int(r.minY / cell), y1 = Int(r.maxY / cell)
            return (y0...y1).flatMap { y in (x0...x1).map { y * 1000 + $0 } }
        }
        func free(_ r: CGRect) -> Bool {
            bounds.contains(r) && !cells(r).contains { grid[$0]?.contains { $0.intersects(r) } ?? false }
        }
        // Boxes that found no room: one no smaller can't either, and trying every ring for it is the slow part.
        var misses: [CGSize] = []
        return sizes.map { s in
            if misses.contains(where: { s.width >= $0.width && s.height >= $0.height }) { return nil }
            // Rings 3 pt apart (in height); each a rectangle as wide as the area is, tried every ~4 pt along its edge,
            // starting a little further round each time so no side is favoured.
            var ring = 0
            while CGFloat(ring) * 3 <= area.height / 2 + s.height {
                let b = CGFloat(ring) * 3, a = b * aspect, length = 4 * (a + b)
                let steps = max(1, Int(length / 4)), offset = Double(ring) * 0.618
                for i in 0..<steps {
                    // Clockwise from the top-left corner: top, right, bottom, left.
                    let d = CGFloat((Double(i) / Double(steps) + offset).truncatingRemainder(dividingBy: 1)) * length
                    let c = d < 2 * a ? CGPoint(x: mid.x - a + d, y: mid.y - b)
                        : d < 2 * a + 2 * b ? CGPoint(x: mid.x + a, y: mid.y - b + (d - 2 * a))
                        : d < 4 * a + 2 * b ? CGPoint(x: mid.x + a - (d - 2 * a - 2 * b), y: mid.y + b)
                        : CGPoint(x: mid.x - a, y: mid.y + b - (d - 4 * a - 2 * b))
                    let rect = CGRect(x: c.x - s.width / 2, y: c.y - s.height / 2, width: s.width, height: s.height)
                    if free(rect) {
                        for k in cells(rect) { grid[k, default: []].append(rect) }
                        return rect
                    }
                }
                ring += 1
            }
            misses.append(s)
            return nil
        }
    }

    #if DEBUG
    /// Packed boxes stay inside the area and never overlap.
    nonisolated static func selfCheck() {
        let area = CGRect(x: 0, y: 0, width: 340, height: 220)
        let boxes = pack((0..<60).map { CGSize(width: 20 + CGFloat($0 % 5) * 15, height: 24) }, in: area.size).compactMap { $0 }
        assert(!boxes.isEmpty)
        for (i, a) in boxes.enumerated() {
            assert(area.contains(a))
            for b in boxes[(i + 1)...] { assert(!a.intersects(b)) }
        }
    }
    #endif
}
