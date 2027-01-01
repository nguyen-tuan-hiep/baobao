import SwiftUI

/// Stroke outlines and centre lines for one character, from the hanzi-writer data set (Make Me a Hanzi, Arphic licence).
private struct StrokeFile: Decodable {
    let strokes: [String]
    let medians: [[[Double]]]
    let radStrokes: [Int]?
}

/// A character's strokes, ready to draw.
struct StrokeData: Sendable {
    let outlines: [GlyphShape]
    /// The centre lines, scaled with the outlines; a wide stroke along one makes it a brush mask.
    let medians: [GlyphShape]
    let radical: Set<Int>

    fileprivate init(_ json: Data) throws {
        let file = try JSONDecoder().decode(StrokeFile.self, from: json)
        outlines = file.strokes.map { GlyphShape(path: SVGPath.parse($0)) }
        medians = file.medians.map { points in
            GlyphShape(path: Path { $0.addLines(points.filter { $0.count == 2 }.map { CGPoint(x: $0[0], y: $0[1]) }) })
        }
        radical = Set(file.radStrokes ?? [])
    }
}

@MainActor enum StrokeStore {
    /// Kept as the loading itself, so the big character and its stroke sequence, which ask at once, share one.
    private static var loads: [String: Task<StrokeData, Error>] = [:]

    /// Saved characters, so stroke order seen once also works offline later (the system may clear Caches when space is low).
    private nonisolated static let folder = URL.cachesDirectory.appending(path: "strokes", directoryHint: .isDirectory)

    static var size: Int { folder.contentSize }
    static func clear() throws {
        if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
        loads = [:]
    }

    /// Fetched on first use and kept on disk afterwards, so the app stays small.
    static func load(_ char: String) async throws -> StrokeData {
        let load = loads[char] ?? Task.detached(priority: .userInitiated) { try await read(char) }
        loads[char] = load
        // A failed one is let go, to be tried again.
        do { return try await load.value } catch { loads[char] = nil; throw error }
    }

    /// Off the main thread: reading and parsing while the sheet slides up dropped frames.
    private nonisolated static func read(_ char: String) async throws -> StrokeData {
        let name = char.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? char
        let file = folder.appending(path: "\(name).json")
        if let data = try? Data(contentsOf: file), let saved = try? StrokeData(data) { return saved }
        let url = URL(string: "https://cdn.jsdelivr.net/npm/hanzi-writer-data@2.0/\(name).json")!
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.fileDoesNotExist) }
        let decoded = try StrokeData(data)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? data.write(to: file, options: .atomic)
        return decoded
    }
}

/// A path in hanzi-writer's 1024 box (y up, baseline at 900) scaled into the view.
struct GlyphShape: Shape {
    let path: Path
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / 1024
        let flip = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: 0, ty: 900)
        return path.applying(flip.concatenating(CGAffineTransform(scaleX: s, y: s)).concatenating(CGAffineTransform(translationX: rect.midX - 512 * s, y: rect.midY - 512 * s)))
    }
}

/// Several strokes as one shape.
private struct Strokes: Shape {
    let shapes: ArraySlice<GlyphShape>
    func path(in rect: CGRect) -> Path { Path { p in for s in shapes { p.addPath(s.path(in: rect)) } } }
}

/// The lines of a practice square: a cross, and the diagonals of the 米 grid.
private struct GuideLines: Shape {
    var diagonals = false
    func path(in r: CGRect) -> Path {
        Path { p in
            p.addLines([CGPoint(x: r.midX, y: r.minY), CGPoint(x: r.midX, y: r.maxY)])
            p.addLines([CGPoint(x: r.minX, y: r.midY), CGPoint(x: r.maxX, y: r.midY)])
            guard diagonals else { return }
            p.addLines([CGPoint(x: r.minX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY)])
            p.addLines([CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.minX, y: r.maxY)])
        }
    }
}

/// Draws a character stroke by stroke, as a brush would: each stroke fills along its centre line.
struct StrokeOrderView: View {
    let char: String
    /// Draw the radical's strokes in the accent colour.
    var highlightRadical = false
    @State private var data: StrokeData?
    @State private var failed = false
    @State private var current = 0
    @State private var reveal: CGFloat = 0
    @State private var run = 0
    /// The run drawn to its end: the view coming back on screen starts the task again, but not the strokes.
    @State private var drawn = -1

    var body: some View {
        ZStack {
            grid
            if let data {
                GeometryReader { g in
                    // The brush is a little wider than the widest stroke (in the 1024 box), scaled to this view.
                    let brush = min(g.size.width, g.size.height) * 150 / 1024
                    ZStack {
                        ForEach(data.outlines.indices, id: \.self) { i in
                            data.outlines[i].fill(Ink.fill)
                            if i <= current {
                                data.outlines[i].fill(color(i, data))
                                    .mask { data.medians[i].trim(from: 0, to: i < current ? 1 : reveal).stroke(style: StrokeStyle(lineWidth: brush, lineCap: .round, lineJoin: .round)) }
                            }
                        }
                    }
                    // One flattened layer: a mask per stroke is an offscreen pass each, redone every frame the sheet moves.
                    .drawingGroup()
                }
            } else if failed {
                VStack(spacing: 6) {
                    Text(char).font(.system(size: 96, weight: .regular, design: .serif))
                    Text("Stroke order needs a connection the first time.").font(.ui(.caption, .semibold)).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }.padding()
            } else {
                Loading()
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
        highlightRadical && d.radical.contains(i) ? Palette.streak : Ink.label
    }

    /// The 米 practice grid behind the character.
    private var grid: some View {
        GuideLines(diagonals: true).stroke(Color.secondary.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
    }

    private func animate() async {
        if drawn == run { return }
        if data == nil {
            do { data = try await StrokeStore.load(char) } catch { failed = true; return }
        }
        guard let data else { return }
        for i in data.outlines.indices {
            current = i
            reveal = 0
            withAnimation(.easeInOut(duration: 0.45)) { reveal = 1 }
            try? await Task.sleep(for: .milliseconds(550))
            if Task.isCancelled { return }
        }
        drawn = run
    }
}

/// The web StrokeSequence: one small numbered frame per stroke, strokes so far in ink, the new one in the accent, the rest faint.
struct StrokeSequence: View {
    let char: String
    /// When given, an eye in the heading hides the frames (while writing the character from memory).
    var hidden: Binding<Bool>? = nil
    @State private var shapes: [GlyphShape] = []
    @State private var failed = false
    /// Six to a row on an iPhone, about the web's size.
    private static let columns = [GridItem(.adaptive(minimum: 48, maximum: 56), spacing: 8)]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 6) {
                IconView(icon: .brush, size: 24)
                Text("\(Text("Stroke order").font(.ui(.headline, .heavy)))\(Text(shapes.isEmpty ? "" : " · \(counted(shapes.count, "stroke"))").font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary))")
                Spacer(minLength: 0)
                if let hidden {
                    Button { withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { hidden.wrappedValue.toggle() } } label: {
                        IconView(icon: hidden.wrappedValue ? .eyeOff : .eye, size: 26).frame(minWidth: 44, minHeight: 32).contentShape(.rect)
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel(hidden.wrappedValue ? "Show stroke order" : "Hide stroke order")
                    // No taller than the heading, so switching Watch and Write doesn't move the frames below.
                    .padding(.vertical, -4)
                }
            }
            let folded = hidden?.wrappedValue == true
            Group {
                if failed {
                    Text("Stroke order needs a connection the first time.").font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
                } else {
                    // Two grids, not one with an if inside: a lazy grid keeps cells by id, so placeholders 0–5 would stay put.
                    if !shapes.isEmpty {
                        LazyVGrid(columns: Self.columns, alignment: .leading, spacing: 8) {
                            ForEach(shapes.indices, id: \.self) { step in frame(shapes, step) }
                        }
                    } else {
                        // Same size before the data arrives, so nothing below moves.
                        LazyVGrid(columns: Self.columns, alignment: .leading, spacing: 8) {
                            ForEach(0..<6, id: \.self) { _ in RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Ink.fill).aspectRatio(1, contentMode: .fit).padding(.bottom, GlassCard.depth) }
                        }
                    }
                }
            }
            // Folded away rather than removed: a lazy grid taken out of a scroll view with a transition was left on screen.
            .frame(maxHeight: folded ? 0 : nil, alignment: .top)
            .clipped()
            .opacity(folded ? 0 : 1)
            .allowsHitTesting(!folded)
            .accessibilityHidden(folded)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .task(id: char) {
            shapes = []; failed = false
            do { shapes = try await StrokeStore.load(char).outlines } catch { failed = true }
        }
    }

    private func frame(_ shapes: [GlyphShape], _ step: Int) -> some View {
        ZStack(alignment: .topLeading) {
            GuideLines().stroke(Ink.separator, style: StrokeStyle(lineWidth: 0.5, dash: [2, 2]))
            // Three shapes, whatever the stroke count: to come, so far, and the new one. A shape per stroke needed
            // .drawingGroup, and a GPU layer for each frame held the sheet up as it opened.
            Group {
                Strokes(shapes: shapes[(step + 1)...]).fill(Ink.separator)
                Strokes(shapes: shapes[..<step]).fill(Ink.label)
                shapes[step].fill(Palette.streak)
            }
            .padding(4)
            Text("\(step + 1)").font(.system(size: 10, weight: .semibold)).monospacedDigit().foregroundStyle(Ink.secondary).padding(.leading, 7).padding(.top, 4)
        }
        .aspectRatio(1, contentMode: .fit)
        .glassCard(radius: 12)
        .accessibilityLabel("Stroke \(step + 1)")
    }
}
