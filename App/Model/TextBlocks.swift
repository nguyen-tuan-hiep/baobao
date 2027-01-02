import CoreGraphics
import Foundation

// What Live Translate reads in a picture: lines put together into sentences, and followed from one camera frame to the next.
// Places are in the picture's own pixels, from its top left corner.

/// A rectangle turned about its centre; `angle` is the way its text runs, in radians, clockwise.
struct TextBox: Equatable {
    var center: CGPoint
    var size: CGSize
    var angle: Double

    /// The upright rectangle around it.
    var bounds: CGRect {
        let c = abs(cos(angle)), s = abs(sin(angle))
        let w = size.width * c + size.height * s, h = size.width * s + size.height * c
        return CGRect(x: center.x - w / 2, y: center.y - h / 2, width: w, height: h)
    }

    /// The same place in the picture before it was turned `turn` degrees clockwise (0, 90, 180 or 270); `size` is that picture's.
    func turnedBack(_ turn: Int, in size: CGSize) -> TextBox {
        let p = center
        let back = switch turn {
        case 90: CGPoint(x: p.y, y: size.height - p.x)
        case 180: CGPoint(x: size.width - p.x, y: size.height - p.y)
        case 270: CGPoint(x: size.width - p.y, y: p.x)
        default: p
        }
        return TextBox(center: back, size: self.size, angle: remainder(angle - Double(turn) * .pi / 180, 2 * .pi))
    }
}

/// Where the camera has gone: what was at p in one frame is at p * scale + (x, y) in another.
struct Motion: Equatable {
    var scale: CGFloat = 1
    var x: CGFloat = 0, y: CGFloat = 0

    func place(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * scale + x, y: p.y * scale + y) }
    func shifted(_ dx: CGFloat, _ dy: CGFloat) -> Motion { Motion(scale: scale, x: x + dx, y: y + dy) }
    func zoomed(_ by: CGFloat, about c: CGPoint) -> Motion { Motion(scale: scale * by, x: c.x + (x - c.x) * by, y: c.y + (y - c.y) * by) }
    /// From the frame that `old` leads to, to the one this leads to.
    func since(_ old: Motion) -> Motion {
        let s = scale / old.scale
        return Motion(scale: s, x: x - old.x * s, y: y - old.y * s)
    }
}

/// A line as it was recognized.
struct TextLine {
    let text: String
    let box: TextBox
    let confidence: Float
}

/// A sentence, a paragraph or a sign: what is translated as one, and covered with its translation.
struct TextBlock: Identifiable, Equatable {
    var id = 0
    var text: String
    var box: TextBox
    /// How tall one line of it is.
    var lineHeight: CGFloat
    /// Written in columns, top to bottom; `box` stands upright all the same.
    var vertical = false
    var confidence: Float
    /// The colour the text is printed on, red, green and blue from 0 to 1.
    var paper = SIMD3<Float>(repeating: 1)
    var translation: String?
    /// The text `translation` is of: a better reading of the text needs a new one, and the old shows until it comes.
    var translated: String?

    /// The same block in another frame.
    func moved(_ m: Motion) -> TextBlock {
        var b = self
        b.box.center = m.place(box.center)
        b.box.size = CGSize(width: box.size.width * m.scale, height: box.size.height * m.scale)
        b.lineHeight *= m.scale
        return b
    }

    static func hasHan(_ s: String) -> Bool { s.unicodeScalars.contains { $0.properties.isIdeographic } }

    // MARK: Lines into blocks

    /// Puts the lines of a paragraph together, so a sentence is translated whole, and leaves apart what only happens to be
    /// near, such as the dishes of a menu. Only blocks with Chinese in them come back, in reading order.
    static func group(_ read: [TextLine]) -> [TextBlock] {
        let lines = rows(read)
        var next: [Int: Int] = [:], led = Set<Int>()
        for a in lines.indices {
            let below = lines.indices.filter { $0 != a && !led.contains($0) }
                .compactMap { b in gap(lines[a], lines[b]).map { (b, $0) } }.min { $0.1 < $1.1 }
            if let b = below?.0 { next[a] = b; led.insert(b) }
        }
        let blocks = lines.indices.filter { !led.contains($0) }.map { first in
            var chain = [lines[first]], i = first
            while let n = next[i], chain.count < lines.count { chain.append(lines[n]); i = n }
            return block(chain)
        }
        return blocks.filter { hasHan($0.text) }.sorted {
            // Side by side, left first; else the higher one.
            abs($0.box.bounds.midY - $1.box.bounds.midY) < min($0.lineHeight, $1.lineHeight) / 2
                ? $0.box.bounds.minX < $1.box.bounds.minX : $0.box.bounds.minY < $1.box.bounds.minY
        }
    }

    /// Puts a line back together that was read in two, as happens at a quotation mark; a dish and its price stand farther apart.
    private static func rows(_ read: [TextLine]) -> [TextLine] {
        var lines = read, i = 0
        while i < lines.count {
            let a = lines[i], p = along(a.box, a.box.angle)
            let after = lines.indices.first { j in
                let b = lines[j], q = along(b.box, a.box.angle), h = min(p.height, q.height)
                return j != i && max(p.height, q.height) < h * 1.4 && abs(remainder(a.box.angle - b.box.angle, 2 * .pi)) < 0.15
                    && abs(p.midY - q.midY) < h * 0.5 && q.minX - p.maxX > -h && q.minX - p.maxX < h * 0.8 && q.midX > p.maxX
            }
            guard let j = after else { i += 1; continue }
            let b = lines[j], all = p.union(along(b.box, a.box.angle)), c = cos(a.box.angle), s = sin(a.box.angle)
            lines[i] = TextLine(text: joined(a.text, b.text), box: TextBox(center: CGPoint(x: all.midX * c - all.midY * s, y: all.midX * s + all.midY * c), size: all.size, angle: a.box.angle),
                                confidence: min(a.confidence, b.confidence))
            lines.remove(at: j)
            // Maybe there is a third part; and it may have moved up by one.
            if j < i { i -= 1 }
        }
        return lines
    }

    /// Chinese runs on without a space; English words need one.
    private static func joined(_ a: String, _ b: String) -> String {
        let latin = { (c: Character?) in c?.isASCII == true && c?.isWhitespace == false }
        return a + (latin(a.last) && latin(b.first) ? " " : "") + b
    }

    /// Runs down the page: a column, whose next one is to its left. In its own direction it is a line like any other.
    private static func isColumn(_ box: TextBox) -> Bool { abs(remainder(box.angle - .pi / 2, 2 * .pi)) < 0.5 }

    /// `box` as seen along the direction `angle`.
    private static func along(_ box: TextBox, _ angle: Double) -> CGRect {
        let c = cos(angle), s = sin(angle), p = box.center
        return CGRect(x: p.x * c + p.y * s - box.size.width / 2, y: p.y * c - p.x * s - box.size.height / 2, width: box.size.width, height: box.size.height)
    }

    /// The space between two lines if the text runs on from the first into the second, else nil.
    private static func gap(_ a: TextLine, _ b: TextLine) -> CGFloat? {
        let h = min(a.box.size.height, b.box.size.height)
        guard max(a.box.size.height, b.box.size.height) < h * 1.4, abs(remainder(a.box.angle - b.box.angle, 2 * .pi)) < 0.15,
              // Text breaks off at the edge of the page, not after a few characters or at the end of a sentence.
              a.text.count >= (isColumn(a.box) ? 4 : 8), hasHan(a.text) == hasHan(b.text),
              let last = a.text.last(where: { !"”」』）\"' ".contains($0) }), !"。！？.!?…：:；;".contains(last) else { return nil }
        let p = along(a.box, a.box.angle), q = along(b.box, a.box.angle), gap = q.minY - p.maxY
        guard gap > -h / 2, gap < h * 0.9,
              // The first line may be set in by two characters; one set in after it starts another paragraph.
              q.minX > p.minX - h * 3.2, q.minX < p.minX + h * 0.8, q.maxX < p.maxX + h * 2 else { return nil }
        return gap
    }

    private static func block(_ lines: [TextLine]) -> TextBlock {
        // A page lies curved: no one line has the tilt of them all.
        let first = lines[0].box.angle
        let angle = first + lines.map { remainder($0.box.angle - first, 2 * .pi) }.reduce(0, +) / Double(lines.count)
        let all = lines.map { along($0.box, angle) }.reduce(CGRect.null) { $0.union($1) }
        let c = cos(angle), s = sin(angle)
        var box = TextBox(center: CGPoint(x: all.midX * c - all.midY * s, y: all.midX * s + all.midY * c), size: all.size, angle: angle)
        let column = isColumn(box)
        if column { box = TextBox(center: box.center, size: CGSize(width: box.size.height, height: box.size.width), angle: angle - .pi / 2) }
        let text = lines.dropFirst().reduce(lines[0].text) { joined($0, $1.text) }
        return TextBlock(text: text, box: box, lineHeight: lines.map(\.box.size.height).reduce(0, +) / CGFloat(lines.count),
                         vertical: column, confidence: lines.map(\.confidence).min() ?? 0)
    }
}

/// The blocks in front of the camera, each the same one from one reading to the next, so that its translation stays with it.
struct TextTracker {
    private(set) var blocks: [TextBlock] = []
    private var last = 0

    /// Takes over a new reading. A text read almost as before stays as it was: another character here or there isn't worth
    /// translating anew, and the page would never come to rest.
    mutating func update(_ found: [TextBlock]) {
        var pairs: [(old: Int, new: Int, alike: Double, score: Double)] = []
        for (i, old) in blocks.enumerated() {
            for (j, new) in found.enumerated() {
                let alike = Self.likeness(old.text, new.text), over = Self.overlap(old.box.bounds, new.box.bounds)
                if alike >= 0.85 || alike >= 0.6 && over > 0.1 {
                    // The same text twice, as in a list: the nearer one.
                    let far = hypot(old.box.center.x - new.box.center.x, old.box.center.y - new.box.center.y) / max(1, old.lineHeight)
                    pairs.append((i, j, alike, alike + over - far / 100))
                }
            }
        }
        var olds = Set<Int>(), news = found
        for p in pairs.sorted(by: { $0.score > $1.score }) where !olds.contains(p.old) && news[p.new].id == 0 {
            olds.insert(p.old)
            let old = blocks[p.old]
            (news[p.new].id, news[p.new].translation, news[p.new].translated) = (old.id, old.translation, old.translated)
            if p.alike >= 0.85 { news[p.new].text = old.text }
        }
        for j in news.indices where news[j].id == 0 { last += 1; news[j].id = last }
        blocks = news
    }

    /// Whether a reading of the same view says nothing new: nearly the same text, or less of it than is known.
    func knows(_ found: [TextBlock]) -> Bool {
        let old = blocks.map(\.text).joined(), new = found.map(\.text).joined()
        return Double(new.count) < Double(old.count) * 0.9 || Self.likeness(old, new) >= 0.9
    }

    /// Gives each block its translation, by text; one without any is not asked for again.
    mutating func translate(_ done: [String: String], asked: [String]) {
        for i in blocks.indices where asked.contains(blocks[i].text) {
            blocks[i].translation = done[blocks[i].text]
            blocks[i].translated = blocks[i].text
        }
    }

    /// Places the blocks in another frame.
    mutating func move(_ m: Motion) { blocks = blocks.map { $0.moved(m) } }

    /// Another language: every block is to be translated again.
    mutating func forgetTranslations() {
        for i in blocks.indices { blocks[i].translation = nil; blocks[i].translated = nil }
    }

    /// The share of characters two texts have in common, 0 to 1.
    static func likeness(_ a: String, _ b: String) -> Double {
        if a == b { return 1 }
        let total = a.count + b.count
        // So unequal in length that they can't be alike enough to matter.
        guard total > 0, Double(min(a.count, b.count)) * 2 / Double(total) >= 0.6 else { return 0 }
        var left: [Character: Int] = [:], same = 0
        for c in a { left[c, default: 0] += 1 }
        for c in b where left[c, default: 0] > 0 { left[c]! -= 1; same += 1 }
        return Double(2 * same) / Double(total)
    }

    /// Intersection over union.
    static func overlap(_ a: CGRect, _ b: CGRect) -> Double {
        let both = a.intersection(b)
        guard !both.isNull else { return 0 }
        let area = both.width * both.height
        return area / (a.width * a.height + b.width * b.height - area)
    }
}

/// How a picture lies in a view: as large as fits, or as small as fills it, centred.
struct PictureFit: Equatable {
    let scale: CGFloat
    let origin: CGPoint
    init(_ picture: CGSize, in view: CGSize, fills: Bool) {
        let w = view.width / max(1, picture.width), h = view.height / max(1, picture.height)
        scale = fills ? max(w, h) : min(w, h)
        origin = CGPoint(x: (view.width - picture.width * scale) / 2, y: (view.height - picture.height * scale) / 2)
    }
    func place(_ p: CGPoint) -> CGPoint { CGPoint(x: origin.x + p.x * scale, y: origin.y + p.y * scale) }
}

#if DEBUG
extension TextBlock {
    static func selfCheck() {
        func line(_ s: String, _ x: CGFloat, _ y: CGFloat, _ h: CGFloat = 60) -> TextLine {
            let w = CGFloat(s.count) * h * 0.8
            return TextLine(text: s, box: TextBox(center: CGPoint(x: x + w / 2, y: y + h / 2), size: CGSize(width: w, height: h), angle: 0), confidence: 1)
        }
        let page = [line("第三课图书馆", 90, 100), line("我明天想去图书馆学习。因为下", 186, 300), line("个星期有考试，所以我要认真复习", 90, 372),
                    line("生词和语法。你想跟我一起去吗？", 90, 444), line("小明说：“好啊，我们早上九点在", 186, 588), line("学校门口见面吧！”", 90, 660)]
        let read = group(page)
        assert(read.map(\.text) == ["第三课图书馆", "我明天想去图书馆学习。因为下个星期有考试，所以我要认真复习生词和语法。你想跟我一起去吗？", "小明说：“好啊，我们早上九点在学校门口见面吧！”"], "Text blocks: \(read.map(\.text))")
        assert(abs(read[1].box.bounds.minY - 300) < 1 && abs(read[1].box.bounds.maxY - 504) < 1 && read[1].lineHeight == 60, "Text block box")
        let menu = [line("宫保鸡丁", 110, 200), line("38元", 820, 200), line("麻婆豆腐", 110, 290), line("22元", 820, 290), line("Please ask the staff", 110, 400), line("欢迎使用 Apple Pay 付款", 110, 465)]
        assert(group(menu).map(\.text) == ["宫保鸡丁", "38元", "麻婆豆腐", "22元", "欢迎使用 Apple Pay 付款"], "Menu kept apart: \(group(menu).map(\.text))")
        let parted = [line("进一步拓展实践空间。", 90, 100), line("“以学习者为中心”的理念", 600, 104), line("强调新教程", 90, 172)]
        assert(group(parted).map(\.text) == ["进一步拓展实践空间。“以学习者为中心”的理念强调新教程"], "A line in two parts: \(group(parted).map(\.text))")
        // The same page turned on its side reads the same, and comes back to where it was.
        let size = CGSize(width: 1080, height: 1440)
        for turn in [90, 180, 270] {
            let turned = page.map { l -> TextLine in
                let p = l.box.center
                let q = turn == 90 ? CGPoint(x: size.height - p.y, y: p.x) : turn == 180 ? CGPoint(x: size.width - p.x, y: size.height - p.y) : CGPoint(x: p.y, y: size.width - p.x)
                return TextLine(text: l.text, box: TextBox(center: q, size: l.box.size, angle: Double(turn) * .pi / 180), confidence: 1)
            }
            for (a, b) in zip(turned, page) {
                let back = a.box.turnedBack(turn, in: size)
                assert(hypot(back.center.x - b.box.center.x, back.center.y - b.box.center.y) < 0.01 && abs(back.angle) < 0.01, "Turned back \(turn)")
            }
            assert(Set(group(turned).map(\.text)) == Set(read.map(\.text)), "Turned page \(turn): \(group(turned).map(\.text))")
        }
        // Columns run right to left, and their box stands upright.
        let poem = ["床前明月光", "疑是地上霜"].enumerated().map { i, s in
            TextLine(text: s, box: TextBox(center: CGPoint(x: 800 - CGFloat(i) * 110, y: 500), size: CGSize(width: 500, height: 90), angle: .pi / 2), confidence: 1)
        }
        let columns = group(poem)
        assert(columns.count == 1 && columns[0].text == "床前明月光疑是地上霜" && columns[0].vertical && abs(columns[0].box.angle) < 0.01 && abs(columns[0].box.size.height - 500) < 1, "Columns: \(columns)")

        var t = TextTracker()
        func seen(_ s: String, _ x: CGFloat, _ y: CGFloat) -> TextBlock { block([line(s, x, y)]) }
        t.update([seen("麻婆豆腐", 100, 100), seen("20元", 600, 100), seen("20元", 600, 300)])
        let ids = t.blocks.map(\.id)
        t.translate(["麻婆豆腐": "Đậu phụ Mapo"], asked: ["麻婆豆腐"])
        t.update([seen("20元", 640, 340), seen("20元", 640, 140), seen("麻婆豆腐", 140, 140)])
        assert(t.blocks.map(\.id) == ids.reversed() && t.blocks[2].translation == "Đậu phụ Mapo", "Followed: \(t.blocks)")
        // Nearly the same: the text and its translation stay. Quite another one in its place: shown until the new one is translated.
        let long = "我明天想去图书馆学习因为下个星期有考试"
        t.update([seen(long, 0, 0)]); t.translate([long: "x"], asked: [long])
        assert(t.knows([seen(long.replacingOccurrences(of: "因", with: "困"), 0, 0)]) && t.knows([]) && !t.knows([seen("前方施工请绕行前方施工请绕行前方施工请绕行", 0, 0)]), "Knows")
        t.update([seen(long.replacingOccurrences(of: "因", with: "困"), 0, 0)])
        assert(t.blocks[0].text == long && t.blocks[0].translated == long, "Almost as before")
        t.update([seen("我明天想去图书馆学习因为我没有时间了", 0, 0)])
        assert(t.blocks[0].translation == "x" && t.blocks[0].translated != t.blocks[0].text, "Read anew: \(t.blocks)")
        t.update([seen("前方施工请绕行", 140, 140)])
        assert(t.blocks.map(\.text) == ["前方施工请绕行"] && t.blocks[0].translation == nil, "Something else in view")

        // Shifted, zoomed about the middle and shifted again: from the second frame to the last, and all the way.
        let a = Motion().shifted(10, -20), z = a.zoomed(2, about: CGPoint(x: 100, y: 100)).shifted(5, 0)
        assert(z.place(.zero) == CGPoint(x: -75, y: -140) && z.since(a).place(a.place(.zero)) == z.place(.zero) && z.since(z) == Motion(), "Motion: \(z)")

        let fill = PictureFit(CGSize(width: 1080, height: 1920), in: CGSize(width: 400, height: 800), fills: true)
        assert(fill.place(CGPoint(x: 540, y: 960)) == CGPoint(x: 200, y: 400) && fill.place(.zero).x < 0 && abs(fill.place(.zero).y) < 0.01, "Aspect fill")
        let fit = PictureFit(CGSize(width: 2000, height: 1000), in: CGSize(width: 400, height: 800), fills: false)
        assert(abs(fit.place(.zero).y - 300) < 0.01 && fit.place(.zero).x == 0, "Aspect fit")
    }
}
#endif
