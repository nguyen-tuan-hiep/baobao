import SwiftUI

/// The learned-word count in the middle, with up to 100 learned words as coloured bubbles orbiting it.
/// They burst out of the centre when the card appears, then wander around it, each its own way.
struct WordCloud: View {
    let count: Int
    let words: [Word]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: [Word] = []
    /// Each bubble's own wander: two sine waves per axis with random speeds, sizes and phases, so no two move alike.
    @State private var wander: [[Double]] = []
    @State private var start = Date.now
    @State private var visible = true

    private static let limit = 100
    /// The empty middle the count sits in, as a fraction of the ring.
    private static let hole = 0.38
    private static let golden = Double.pi * (3 - 5.0.squareRoot())

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || !visible)) { timeline in
            let t = reduceMotion ? 10 : timeline.date.timeIntervalSince(start)
            Canvas { ctx, size in
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                let n = shown.count
                for i in 0..<n {
                    guard let bubble = ctx.resolveSymbol(id: i) else { continue }
                    // Sunflower spread over an elliptical ring, so bubbles sit evenly without overlapping much.
                    let f = (Double(i) + 0.5) / Double(max(n, 1))
                    let r = (Self.hole * Self.hole + f * (1 - Self.hole * Self.hole)).squareRoot()
                    let a = Double(i) * Self.golden + t * 0.09
                    let w = i < wander.count ? wander[i] : [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
                    let drift = CGSize(width: w[0] * sin(t * w[1] + w[2]) + w[0] * 0.5 * sin(t * w[3] * 1.9 + w[4]),
                                       height: w[5] * sin(t * w[6] + w[7]) + w[5] * 0.5 * sin(t * w[8] * 1.7 + w[9]))
                    let target = CGPoint(x: c.x + cos(a) * r * (size.width / 2 - 28) + drift.width,
                                         y: c.y + sin(a) * r * (size.height / 2 - 28) + drift.height)
                    // Out of the centre, one after another, overshooting a little.
                    let p = Self.backOut(min(max((t - 0.15 - Double(i) * 0.012) / 0.7, 0), 1))
                    var b = ctx
                    b.opacity = min(p * 2, 1)
                    b.translateBy(x: c.x + (target.x - c.x) * p, y: c.y + (target.y - c.y) * p)
                    b.scaleBy(x: max(p, 0.01), y: max(p, 0.01))
                    b.draw(bubble, at: .zero)
                }
            } symbols: {
                ForEach(Array(shown.enumerated()), id: \.element.id) { i, word in
                    Bubble(word: word).tag(i)
                }
            }
        }
        .background {
            // A soft pastel glow behind the number.
            RadialGradient(colors: [Palette.tone(2).opacity(0.16), Palette.tone(4).opacity(0.08), .clear], center: .center, startRadius: 10, endRadius: 150)
        }
        .overlay {
            VStack(spacing: 0) {
                Text("\(count)").font(.display(48, .black)).monospacedDigit().contentTransition(.numericText())
                Text(count == 1 ? "word learned" : "words learned").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
            }
            .accessibilityElement(children: .combine)
        }
        .frame(height: 480)
        .frame(maxWidth: .infinity)
        .glassCard(radius: 32)
        .clipShape(.rect(cornerRadius: 32, style: .continuous))
        .onScrollVisibilityChange { visible = $0 }
        .onAppear { pick() }
        .onChange(of: words.count) { if shown.count < Self.limit || words.count < shown.count { pick() } }
    }

    private func pick() {
        // Longer words would need bubbles too big for the ring.
        shown = Array(words.filter { $0.hanzi.count <= 3 }.shuffled().prefix(Self.limit))
        let r = { (a: Double, b: Double) in Double.random(in: a...b) }
        wander = shown.map { _ in [r(3, 7), r(0.8, 1.8), r(0, 6.3), r(0.8, 1.8), r(0, 6.3), r(3, 7), r(0.8, 1.8), r(0, 6.3), r(0.8, 1.8), r(0, 6.3)] }
        start = .now
    }

    private static func backOut(_ x: Double) -> Double {
        let s = 1.4
        let y = x - 1
        return 1 + (s + 1) * y * y * y + s * y * y
    }
}

/// One word in a flat bubble, each word its own colour from the app icons' bold set.
private struct Bubble: View {
    let word: Word
    private static let colors: [UInt32] = [0xff4b4b, 0xff7a59, 0xff9600, 0xffc800, 0x58cc02, 0x00b8a9, 0x1cb0f6, 0x5865f2, 0xa560e8, 0xff6fa8]

    var body: some View {
        let chars = word.hanzi.count
        let side: CGFloat = chars <= 1 ? 26 : chars == 2 ? 32 : 36
        // Stable per word, so a word keeps its colour between visits.
        let hex = Self.colors[word.id.unicodeScalars.reduce(0) { $0 &+ Int($1.value) } % Self.colors.count]
        Text(word.hanzi)
            .font(.han(chars <= 1 ? 13 : chars == 2 ? 11 : 9)).fontWeight(.bold)
            // White on the bold colours; yellow is too light for it, so it keeps dark ink.
            .foregroundStyle(hex == 0xffc800 ? Palette.ink : .white)
            .lineLimit(1).minimumScaleFactor(0.5)
            .padding(4)
            .frame(width: side, height: side)
            .background(Color(hex: hex), in: .circle)
    }
}
