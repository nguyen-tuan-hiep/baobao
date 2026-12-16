import SwiftUI

/// A badge, as on Duolingo: a plate in the kind's own shape, Baobao leaning out of it with that kind's thing in hand,
/// and the number in fat letters along the bottom. Each step up gives Baobao something new to wear, ending in a crown
/// and a gold rim. A level's plate holds its landmark instead. A grey shape of itself until earned.
struct Medal: View {
    let badge: Achievement
    let earned: Bool
    var size: CGFloat = 96
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Drawn.image("medal-\(badge.id)-\(earned ? "won" : scheme == .dark ? "night" : "day")", size: size) { c, s in
            var c = c
            c.scaleBy(x: s.width / 100, y: s.height / 100)
            if !earned {
                // Brightness alone, squeezed into a few greys near the page's own.
                let (low, span): (Float, Float) = scheme == .dark ? (0.1, 0.46) : (0.48, 0.5)
                var grey = ColorMatrix()
                (grey.r1, grey.r2, grey.r3, grey.r5) = (0.3 * span, 0.59 * span, 0.11 * span, low)
                (grey.g1, grey.g2, grey.g3, grey.g5) = (grey.r1, grey.r2, grey.r3, low)
                (grey.b1, grey.b2, grey.b3, grey.b5) = (grey.r1, grey.r2, grey.r3, low)
                c.addFilter(.colorMatrix(grey))
            }
            c.drawLayer(content: draw)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    private func draw(_ c: inout GraphicsContext) {
        let tier = Achievements.of(badge.kind).firstIndex { $0.id == badge.id } ?? 0
        let top = earned && badge.book == nil && tier == 5
        let hex = badge.kind.hex, rim = top ? 0xffc800 : hex
        let plate = Self.plate(badge.kind), inner = plate.applying(Self.about(50, 52, 0.85))

        c.fill(plate.applying(.init(translationX: 0, y: 4)), with: .color(Palette.edge(rim)))
        c.fill(plate, with: .color(Color(hex: rim)))
        var well = c
        well.clip(to: inner)
        if let book = badge.book {
            well.fill(inner, with: .color(Color(hex: book.scene.sky)))
            well.translateBy(x: 10, y: 6); well.scaleBy(x: 0.8, y: 0.8)
            book.scene.draw(well)
        } else {
            well.fill(inner, with: .color(Color(hex: hex))); well.fill(inner, with: .color(.white.opacity(0.62)))
            well.line("M14 74L70 4", 0xffffff, 12); well.line("M36 84L96 10", 0xffffff, 5)
            baobao(c, tier: tier)
        }
        number(c, rim: rim)
    }

    /// Baobao and what it carries, in a 200-point box laid over the plate.
    private func baobao(_ c: GraphicsContext, tier: Int) {
        var b = c
        b.translateBy(x: 7, y: 1); b.scaleBy(x: 0.43, y: 0.43)
        let held = badge.kind != .streak
        BaobaoMark(mood: [.idle, .happy, .happy, .starry, .cool, .starry][tier], pose: BaobaoPose(armL: held ? 0 : 1.9, armR: 1.9)).paint(b)
        switch tier {
        case 1: // a headband, knotted at the side
            b.line("M42 98Q100 74 158 98", 0xffffff, 15); b.line("M42 98Q100 74 158 98", 0xff4b4b, 9)
            b.line("M40 98L22 88M40 99L24 108", 0xff4b4b, 9)
        case 2: // a bamboo hat
            b.shape("M100 12Q106 12 112 18L172 68Q178 76 168 79Q100 94 32 79Q22 76 28 68L88 18Q94 12 100 12Z", 0xe6a800)
            b.shape("M100 12Q106 12 112 18L170 66Q174 72 166 73Q100 86 34 73Q26 72 30 66L88 18Q94 12 100 12Z", 0xffd900)
            b.line("M100 22V78M88 30L62 76M112 30L138 76", 0xf0b800, 4)
        case 3: // a graduation cap
            var cap = b
            cap.translateBy(x: 48, y: -4); cap.scaleBy(x: 2.2, y: 2.2)
            Icon.lessons.draw(cap)
        case 5: // a crown
            b.shape("M56 78L48 24L78 46L100 12L122 46L152 24L144 78Q100 92 56 78Z", 0xe6a800)
            b.shape("M57 70L48 24L78 46L100 12L122 46L152 24L143 70Q100 84 57 70Z", 0xffd900)
            b.dot(48, 22, 7, 0xff4b4b); b.dot(100, 11, 8, 0xff4b4b); b.dot(152, 22, 7, 0xff4b4b); b.dot(100, 60, 8, 0x1cb0f6)
        default: break
        }
        if held {
            var prop = c
            prop.translateBy(x: 82, y: 43); prop.rotate(by: .degrees(12)); prop.scaleBy(x: 0.74, y: 0.74); prop.translateBy(x: -24, y: -24)
            badge.kind.icon.draw(prop)
        }
    }

    /// White figures with a fat rim, so they read over anything.
    private func number(_ c: GraphicsContext, rim: UInt32) {
        // Whole thousands as "7k"; 1500 in full, as the rim leaves a hole over the point of "1.5k" that read as a colon.
        let label = badge.book.map { $0.name.replacingOccurrences(of: "HSK ", with: "") }
            ?? (badge.goal >= 1000 && badge.goal % 1000 == 0 ? "\(badge.goal / 1000)k" : "\(badge.goal)")
        func text(_ color: Color) -> GraphicsContext.ResolvedText {
            c.resolve(Text(label).font(.custom("Nunito", fixedSize: 28).weight(.black)).foregroundStyle(color))
        }
        let edge = text(Palette.edge(rim)), border = text(Color(hex: rim)), face = text(.white)
        for (ink, drop) in [(edge, 4.0), (border, 0)] {
            for i in 0..<24 {
                let a = Double(i) * .pi / 12
                c.draw(ink, at: CGPoint(x: 50 + 4.6 * cos(a), y: 81 + drop + 4.6 * sin(a)))
            }
        }
        c.draw(face, at: CGPoint(x: 50, y: 81))
    }

    private static func about(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) -> CGAffineTransform {
        .init(translationX: x, y: y).scaledBy(x: k, y: k).translatedBy(x: -x, y: -y)
    }

    private static func plate(_ kind: Achievement.Kind) -> Path {
        func rounded(_ d: String) -> Path {
            let p = SVGPath.parse(d)
            return p.union(p.strokedPath(StrokeStyle(lineWidth: 14, lineJoin: .round)))
        }
        switch kind {
        case .streak: return rounded("M52 8C54 24 84 34 84 58C84 78 70 86 50 86C30 86 16 78 16 58C16 46 22 38 30 31C31 38 34 41 38 43C38 28 43 16 52 8Z")
        case .words: return rounded("M50 14Q66 22 83 21V52Q83 74 50 87Q17 74 17 52V21Q34 22 50 14Z")
        case .levels: return rounded("M50 11L85 31V69L50 89L15 69V31Z")
        case .known:
            return [(28, 40, 19), (50, 29, 21), (73, 41, 18), (25, 62, 18), (76, 63, 18), (50, 66, 24), (50, 48, 24)].reduce(Path()) { p, o in
                p.union(Path(ellipseIn: CGRect(x: o.0 - o.2, y: o.1 - o.2, width: 2 * o.2, height: 2 * o.2)))
            }
        case .reviews: return rounded("M50 12L88 50L50 88L12 50Z")
        case .time: return Path(ellipseIn: CGRect(x: 9, y: 10, width: 82, height: 82))
        }
    }
}
