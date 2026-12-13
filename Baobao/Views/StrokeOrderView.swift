import SwiftUI

/// Stroke outlines and centre lines for one character, from the hanzi-writer data set (Make Me a Hanzi, Arphic licence).
struct StrokeData: Decodable {
    let strokes: [String]
    let medians: [[[Double]]]
    let radStrokes: [Int]?
}

@MainActor enum StrokeStore {
    private static var cache: [String: StrokeData] = [:]

    /// Saved characters, so stroke order seen once also works offline later (the system may clear Caches when space is low).
    private static let folder = URL.cachesDirectory.appending(path: "strokes", directoryHint: .isDirectory)

    /// Fetched on first use and kept on disk afterwards, so the app stays small.
    static func load(_ char: String) async throws -> StrokeData {
        if let hit = cache[char] { return hit }
        let name = char.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? char
        let file = folder.appending(path: "\(name).json")
        if let data = try? Data(contentsOf: file), let saved = try? JSONDecoder().decode(StrokeData.self, from: data) {
            cache[char] = saved
            return saved
        }
        let url = URL(string: "https://cdn.jsdelivr.net/npm/hanzi-writer-data@2.0/\(name).json")!
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.fileDoesNotExist) }
        let decoded = try JSONDecoder().decode(StrokeData.self, from: data)
        cache[char] = decoded
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
        return decoded
    }
}

/// A path in hanzi-writer's 1024 box (y up, baseline at 900) scaled into the view.
private struct GlyphShape: Shape {
    let path: Path
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 1024
        let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 900)
        return path.applying(flip.concatenating(CGAffineTransform(scaleX: s, y: s)).concatenating(CGAffineTransform(translationX: rect.midX - 512 * s, y: rect.midY - 512 * s)))
    }
}

/// Draws a character stroke by stroke, as a brush would: each stroke fills along its centre line.
struct StrokeOrderView: View {
    let char: String
    /// Draw the radical's strokes in the accent colour.
    var highlightRadical = false
    @State private var data: StrokeData?
    @State private var outlines: [GlyphShape] = []
    @State private var medians: [GlyphShape] = []
    @State private var failed = false
    @State private var current = 0
    @State private var reveal: CGFloat = 0
    @State private var run = 0

    var body: some View {
        ZStack {
            grid
            if let data {
                GeometryReader { g in
                    // The brush is a little wider than the widest stroke (in the 1024 box), scaled to this view.
                    let brush = min(g.size.width, g.size.height) * 150 / 1024
                    ZStack {
                        ForEach(outlines.indices, id: \.self) { i in
                            outlines[i].fill(Ink.fill)
                            if i <= current {
                                outlines[i].fill(color(i, data))
                                    .mask { medians[i].trim(from: 0, to: i < current ? 1 : reveal).stroke(style: StrokeStyle(lineWidth: brush, lineCap: .round, lineJoin: .round)) }
                            }
                        }
                    }
                    // One flattened layer: a mask per stroke is an offscreen pass each, redone every frame the sheet moves.
                    .drawingGroup()
                }
            } else if failed {
                VStack(spacing: 6) {
                    Text(char).font(.system(size: 96, weight: .regular, design: .serif))
                    Text("Stroke order needs a connection the first time.").font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }.padding()
            } else {
                ProgressView()
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(.rect)
        .onTapGesture { run += 1 }
        .sensoryFeedback(.impact(weight: .light), trigger: run)
        .accessibilityElement()
        .accessibilityLabel("Stroke order of \(char)")
        .accessibilityHint("Double tap to replay")
        .accessibilityAddTraits(.isButton)
        .task(id: run) { await animate() }
    }

    private func color(_ i: Int, _ d: StrokeData) -> Color {
        highlightRadical && (d.radStrokes ?? []).contains(i) ? Palette.streak : Ink.label
    }

    /// The centre line, scaled with the outlines; the wide stroke above makes it a brush mask.
    private func median(_ points: [[Double]]) -> GlyphShape {
        var p = Path()
        for (k, pt) in points.enumerated() where pt.count == 2 {
            let q = CGPoint(x: pt[0], y: pt[1])
            k == 0 ? p.move(to: q) : p.addLine(to: q)
        }
        return GlyphShape(path: p)
    }

    /// The 米 practice grid behind the character.
    private var grid: some View {
        Canvas { ctx, size in
            var p = Path()
            p.move(to: CGPoint(x: size.width / 2, y: 0)); p.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            p.move(to: CGPoint(x: 0, y: size.height / 2)); p.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            p.move(to: .zero); p.addLine(to: CGPoint(x: size.width, y: size.height))
            p.move(to: CGPoint(x: size.width, y: 0)); p.addLine(to: CGPoint(x: 0, y: size.height))
            ctx.stroke(p, with: .color(.secondary.opacity(0.35)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
        }
    }

    private func animate() async {
        if data == nil {
            do {
                let d = try await StrokeStore.load(char)
                outlines = d.strokes.map { GlyphShape(path: SVGPath.parse($0)) }
                medians = d.medians.map(median)
                data = d
            } catch { failed = true; return }
        }
        guard let data else { return }
        for i in data.strokes.indices {
            current = i
            reveal = 0
            withAnimation(.easeInOut(duration: 0.45)) { reveal = 1 }
            try? await Task.sleep(for: .milliseconds(550))
            if Task.isCancelled { return }
        }
    }
}

/// The web StrokeSequence: one small numbered frame per stroke, strokes so far in ink, the new one in the accent, the rest faint.
struct StrokeSequence: View {
    let char: String
    /// Parsed once on load; parsing every SVG path on each redraw made the sheet stutter.
    @State private var shapes: [GlyphShape] = []
    @State private var failed = false
    private static let columns = [GridItem(.adaptive(minimum: 56, maximum: 64), spacing: 8)]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("\(Text("Stroke order").font(.headline))\(Text(shapes.isEmpty ? "" : " · \(shapes.count) stroke\(shapes.count == 1 ? "" : "s")").font(.subheadline).foregroundStyle(Ink.secondary))")
            if failed {
                Text("Stroke order needs a connection the first time.").font(.footnote).foregroundStyle(Ink.secondary)
            } else {
                // Two grids, not one with an if inside: a lazy grid keeps cells by id, so placeholders 0–5 would stay put.
                if !shapes.isEmpty {
                    LazyVGrid(columns: Self.columns, alignment: .leading, spacing: 8) {
                        ForEach(shapes.indices, id: \.self) { step in frame(shapes, step) }
                    }
                } else {
                    // Same size before the data arrives, so nothing below moves.
                    LazyVGrid(columns: Self.columns, alignment: .leading, spacing: 8) {
                        ForEach(0..<6, id: \.self) { _ in RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Ink.fill).aspectRatio(1, contentMode: .fit) }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: char) {
            shapes = []; failed = false
            do { shapes = try await StrokeStore.load(char).strokes.map { GlyphShape(path: SVGPath.parse($0)) } } catch { failed = true }
        }
    }

    private func frame(_ shapes: [GlyphShape], _ step: Int) -> some View {
        ZStack(alignment: .topLeading) {
            Canvas { ctx, size in
                var p = Path()
                p.move(to: CGPoint(x: size.width / 2, y: 0)); p.addLine(to: CGPoint(x: size.width / 2, y: size.height))
                p.move(to: CGPoint(x: 0, y: size.height / 2)); p.addLine(to: CGPoint(x: size.width, y: size.height / 2))
                ctx.stroke(p, with: .color(Ink.separator), style: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
            }
            ForEach(shapes.indices, id: \.self) { i in
                shapes[i].fill(i < step ? Ink.label : i == step ? Palette.streak : Ink.separator)
            }
            .padding(4)
            Text("\(step + 1)").font(.system(size: 10, weight: .semibold)).monospacedDigit().foregroundStyle(Ink.secondary).padding(.leading, 4).padding(.top, 2)
        }
        .aspectRatio(1, contentMode: .fit)
        // One bitmap per frame instead of a view per stroke: a long character is ~200 paths otherwise.
        .drawingGroup()
        .background(Ink.card, in: .rect(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Ink.separator, lineWidth: 1))
        .accessibilityLabel("Stroke \(step + 1)")
    }
}
