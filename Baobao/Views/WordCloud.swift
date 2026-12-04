import SwiftUI

/// The learned-word count, over a word cloud of up to 200 learned words: the longer a word is remembered
/// (FSRS stability) the bigger it is, packed around the middle without overlapping.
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

    private static let limit = 200
    /// A soft ten-colour set, so no single word shouts.
    private static let colors: [UInt32] = [0xe15759, 0x76b7b2, 0xf28e2b, 0xedc948, 0xb07aa1, 0x59a14f, 0x9c755f, 0xff9da7, 0xbab0ac, 0x4e79a7]
    private var height: CGFloat { words.count <= 30 ? 220 : words.count <= 100 ? 320 : 480 }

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
        let (lo, hi): (CGFloat, CGFloat) = top.count <= 30 ? (22, 60) : top.count <= 100 ? (12, 36) : (9, 20)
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
        // Up to ~150 ms for 200 words, so it runs off the main thread.
        Task {
            let rects = await Task.detached { Self.pack(boxes, in: area) }.value
            placed = zip(items, rects).compactMap { item, r in
                r.map { Placed(id: item.id, text: item.text, size: item.size, color: item.color, center: CGPoint(x: $0.midX, y: $0.midY)) }
            }
            shown = false
            withAnimation { shown = true }
        }
    }

    /// Places each box, biggest first, at the first free spot along an elliptical spiral out from the middle.
    /// A box that finds no room is left out (nil).
    nonisolated static func pack(_ sizes: [CGSize], in area: CGSize) -> [CGRect?] {
        var taken: [CGRect] = []
        let bounds = CGRect(origin: .zero, size: area)
        let aspect = area.width / max(area.height, 1)
        // Past this radius the spiral is wholly outside the area.
        let reach = max(area.height, area.width / (aspect * 0.8))
        return sizes.map { s in
            var t = 0.0
            while 1.6 * t < reach {
                let r = 1.6 * t
                let c = CGPoint(x: area.width / 2 + r * cos(t) * aspect * 0.8, y: area.height / 2 + r * sin(t))
                let rect = CGRect(x: c.x - s.width / 2, y: c.y - s.height / 2, width: s.width, height: s.height)
                if bounds.contains(rect), !taken.contains(where: { $0.intersects(rect) }) {
                    taken.append(rect)
                    return rect
                }
                // Even ~3 pt steps along the spiral, so the outer turns don't skip gaps.
                t += min(0.15, 3 / max(r, 1))
            }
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
