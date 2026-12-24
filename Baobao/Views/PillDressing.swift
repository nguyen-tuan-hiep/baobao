import SwiftUI

/// What an event puts on the main green button: snow and lights at Christmas, waves and a crab in summer… The button
/// stays green, and its middle stays clear for the words. It takes no taps.
struct PillDressing: View {
    @AppStorage(Settings.event) private var event = SeasonEvent.none
    @Environment(\.accessibilityReduceMotion) private var reduce
    /// How far the decorations reach past the button.
    private static let side: CGFloat = 8, top: CGFloat = 26, bottom: CGFloat = 12
    /// Two frames in turn, slowly, as old games did: alive, for next to no work.
    private static let beat = 0.6

    var body: some View {
        if event != .none {
            TimelineView(.animation(minimumInterval: Self.beat, paused: reduce)) { tl in
                Canvas { ctx, size in
                    ctx.translateBy(x: Self.side, y: Self.top)
                    let step = reduce ? 0 : Int(tl.date.timeIntervalSinceReferenceDate / Self.beat)
                    Self.draw(event, ctx, size.width - 2 * Self.side, size.height - Self.top - Self.bottom, step)
                }
            }
            .padding(.horizontal, -Self.side).padding(.top, -Self.top).padding(.bottom, -Self.bottom)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }

    /// The button's face is `w` by `h` from the origin.
    private static func draw(_ event: SeasonEvent, _ ctx: GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ step: Int) {
        let odd = step % 2
        switch event {
        case .none: break
        case .spring:
            // A branch in bloom along the top, and a butterfly.
            for i in 4..<Int(w * 0.55 / 2) { Pixels.box(ctx, CGFloat(i) * 2, i < 9 ? 6 - CGFloat(i - 4) : [0, 0, -2, -2][i / 5 % 4], 2.3, 3, 0x9a5a2a) }
            for (i, x) in stride(from: 2, to: w * 0.55, by: 13).enumerated() {
                art(ctx, i % 2 == 0 ? blossom : bud, x, i % 2 == 0 ? -6 : -8)
                if i % 2 == 1 { Pixels.box(ctx, x + 8, 2, 4, 2, 0x4f9a4a) }
            }
            art(ctx, blossom, w - 14, h - 11)
            art(ctx, odd == 0 ? ["yy.yy", "yykyy", ".yky.", "yy.yy"] : [".yky.", ".yky.", "..k..", ".yky."], w - 26, -15 + CGFloat(odd) * 2)
        case .summer:
            // The sun coming up behind it, the sea along the bottom, a crab walking on top.
            disc(ctx, w - 24, 0, 13, 0xffc83d)
            for i in 0...4 {
                let a = Double(i) * .pi / 4, r = 17 + Double((i + odd) % 2) * 3
                Pixels.box(ctx, w - 25 + cos(a) * r, -sin(a) * r - 3, 3, 3, 0xffc83d)
            }
            waves(ctx, w, h, step)
            art(ctx, crab, 12 + CGFloat(odd) * 4, -10)
        case .autumn:
            // Fallen leaves lying on it, a mushroom among them.
            cap(ctx, w, above: 2, drips: [1, 2, 0, 1, 3, 1, 0, 2, 1, 0, 0, 2, 3]) { [0xf08a24, 0xd8433a, 0xffc83d, 0xc9651a, 0xf08a24][($0 * 7 / 3 + $1 * 2) % 5] }
            art(ctx, [".rrrrr.", "rrwrrwr", "rrrrrrr", "..ccc..", "..ccc..", "..ccc.."], w - 32, -14)
            art(ctx, maple, 8, -14)
            art(ctx, maple.map { $0.replacingOccurrences(of: "o", with: "r") }, 1 + CGFloat(odd) * 2, h - 13)
            art(ctx, maple.map { $0.replacingOccurrences(of: "o", with: "y") }, w - 15, h - 11)
        case .winter:
            // Snow above, icicles below, a robin on it.
            snow(ctx, w)
            for i in 8..<max(8, Int(w / 2) - 8) {
                let long = [4, 2, 1, 0, 0, 2, 5, 3, 1, 0, 1, 3, 1][i % 13]
                if long > 0 { Pixels.box(ctx, CGFloat(i) * 2, h - 2, 2.3, CGFloat(long) * 2 + 2, i % 3 == 0 ? 0xeaf4fb : 0xa9d8f5) }
            }
            art(ctx, ["..rrr...", ".rrerr..", "orrrrr..", ".rwwrrr.", ".rwwrrrr", "..rrrr.r", "..o.o..."], w - 32, -18 + (step % 4 == 0 ? -2 : 0))
        case .lunarNewYear:
            // Edged in gold, a lantern at each end, and luck in the middle.
            ctx.stroke(Path(roundedRect: CGRect(x: 1.5, y: 1.5, width: w - 3, height: h - 3), cornerRadius: 14.5, style: .continuous), with: .color(Color(hex: 0xffc83d)), lineWidth: 2)
            for (x, swing) in [(CGFloat(2), odd), (w - 18, 1 - odd)] {
                art(ctx, Array(lantern.prefix(8)), x, 4)
                art(ctx, Array(lantern.suffix(3)), x + CGFloat(swing) * 2 - 1, 20)
            }
            var luck = ctx
            luck.translateBy(x: w / 2, y: -6)
            var tile = luck
            tile.rotate(by: .degrees(45))
            Pixels.box(tile, -8.5, -8.5, 17, 17, 0xffc83d)
            Pixels.box(tile, -7, -7, 14, 14, 0xd8433a)
            Pixels.han(luck, "福", x: 0, y: 0, size: 11, 0xffc83d)
        case .dragonBoat:
            // The river along the bottom, two zongzi hopping in turn, bamboo leaves.
            waves(ctx, w, h, step)
            art(ctx, zongzi, 10, -18 + CGFloat(odd) * -2)
            art(ctx, zongzi, 32, -18 + CGFloat(1 - odd) * -2)
            art(ctx, ["..........gg", ".......gggg.", "....gggGgg..", "..ggGGggg...", ".gGgggg.....", "GGgggggggg..", "..gggGGGgggg", "....gggggg.."], w - 27, -11)
        case .midAutumn:
            // The rabbit before the full moon, on clouds, with stars.
            disc(ctx, w - 26, 0, 17, 0xffd86b)
            Pixels.box(ctx, w - 40, -6, 4, 4, 0xf0a030); Pixels.box(ctx, w - 16, -10, 4, 2, 0xf0a030)
            art(ctx, [step % 4 == 0 ? ".ww....." : ".ww..ww.", ".wi..iw.", ".wi..iw.", ".wwwwww.", "wwwwwwww", "wewwwwew", "wwwiiwww"], w - 34, -14)
            for x in [-4, w - 20] { art(ctx, ["....www.....", ".wwwwwwww...", "wwwwwwwwwwww", ".ssssssssss."], x, h - 7) }
            for (i, p) in [CGPoint(x: 8, y: 8), CGPoint(x: 22, y: -8), CGPoint(x: 44, y: -13)].enumerated() {
                art(ctx, (i + step) % 2 == 0 ? [".y.", "yyy", ".y."] : ["...", ".y.", "..."], p.x, p.y)
            }
        case .halloween:
            // Slime running down it, a bat over it, a lit pumpkin at its corner.
            cap(ctx, w, above: 1, drips: [1, 2, 4, 5, 3, 1, 1, 2, 3, 2, 1, 1, 4, 3, 1]) { _, last in last == 0 ? 0x432a73 : 0x6a45a8 }
            art(ctx, odd == 0 ? ["p...p.p...p", "ppp.ppp.ppp", "ppppypypppp", ".ppppppppp.", "...p.p.p..."]
                              : ["....p.p....", "....ppp....", "..ppypypp..", ".ppppppppp.", "pp..ppp..pp"], 12, -20 + CGFloat(odd) * 2)
            let pumpkin = ["....gg....", ".oooOOooo.", "oooooooooo", "ooyyooyyoo", "oooooooooo", "oyoyyyyoyo", "ooyyyyyyoo", ".oooooooo."]
            art(ctx, odd == 0 ? pumpkin : pumpkin.map { $0.replacingOccurrences(of: "y", with: "Y") }, w - 16, h - 14)
        case .christmas:
            // Snow, a string of lights taking turns, and a Santa hat left on the corner.
            for i in 3..<max(3, Int(w / 2) - 3) { Pixels.box(ctx, CGFloat(i) * 2, h - 8 + [0, 1, 2, 2, 1, 0, 0][i % 7], 2.3, 1.5, 0x2f6b35) }
            for (i, x) in stride(from: CGFloat(11), to: w - 10, by: 14).enumerated() {
                Pixels.box(ctx, x, h - 6, 4, 6, ((i + step) % 2 == 0 ? [0xff5a4f, 0xffe066, 0x7cc4ff, 0xffffff] : [0xa82a24, 0xc98a10, 0x2f6fc0, 0x9ab0a0])[i % 4])
            }
            snow(ctx, w)
            art(ctx, ["....rrrr...", "..rrrrrrr..", ".rrrrrrrrr.", ".rrrrrrr.ss", "rrrrrrrr.ss", "sssssssss..", "sssssssss.."], 5, -16)
        }
    }

    private static func art(_ ctx: GraphicsContext, _ rows: [String], _ x: CGFloat, _ y: CGFloat) { Pixels.cells(ctx, rows[...], x: x, y: y, cell: 2) }

    private static func snow(_ ctx: GraphicsContext, _ w: CGFloat) {
        cap(ctx, w, above: 2, drips: [2, 3, 3, 2, 1, 1, 2, 4, 4, 3, 1, 1, 2]) { _, last in last == 0 ? 0xb7d0ee : 0xf4f9fd }
    }

    /// How far the round corner is from the straight edge at `x`.
    private static func corner(_ x: CGFloat, _ w: CGFloat) -> CGFloat {
        let e = 16 - min(16, x + 1, w - x - 1)
        return ((16 - (256 - e * e).squareRoot()) / 2).rounded() * 2
    }

    /// Lies along the top and runs down a little, following the corners. `color` gets the column, and the cells left below.
    private static func cap(_ ctx: GraphicsContext, _ w: CGFloat, above: Int, drips: [Int], color: (Int, Int) -> UInt32) {
        for i in 1..<max(1, Int(w / 2) - 1) {
            let x = CGFloat(i) * 2, top = corner(x, w) - CGFloat(above) * 2, n = above + drips[i % drips.count]
            for j in 0..<n { Pixels.box(ctx, x, top + CGFloat(j) * 2, 2.3, 2.3, color(i, n - 1 - j)) }
        }
    }

    private static func waves(_ ctx: GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ step: Int) {
        for i in 1..<max(1, Int(w / 2) - 1) {
            let x = CGFloat(i) * 2, foot = h - corner(x, w), top = min(foot - 2, h - CGFloat([3, 4, 5, 5, 4, 3, 2, 2][(i + step * 2) % 8]) * 2)
            Pixels.box(ctx, x, top, 2.3, foot - top, 0x2f8fe0)
            Pixels.box(ctx, x, top, 2.3, 2.3, 0xcdeafc)
        }
    }

    /// The part of a disc that shows above the button.
    private static func disc(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ hex: UInt32) {
        for j in stride(from: -(r / 2).rounded(.down), to: 0, by: 1) {
            let half = ((r * r - j * j * 4).squareRoot() / 2).rounded() * 2
            Pixels.box(ctx, x - half, y + j * 2, half * 2, 2.3, hex)
        }
    }

    private static let blossom = [".i.i.", "iiiii", ".iyi.", "iiiii", ".i.i."]
    private static let bud = [".i.", "iyi", ".i."]
    private static let crab = ["rr.......rr", "r..e...e..r", ".rrrrrrrrr.", "..rrrrrrr..", ".r.r...r.r."]
    private static let maple = ["...o...", "o.ooo.o", "ooooooo", ".ooooo.", "ooooooo", "..ooo..", "...O..."]
    private static let lantern = ["...YY...", "..yyyy..", ".rrrrrr.", "rroRRorr", "rroRRorr", "rroRRorr", ".rrrrrr.", "..yyyy..", "...yy...", "...yy...", "...y...."]
    private static let zongzi = ["....c....", "...ccc...", "..ccccc..", "..cecec..", ".gcccccg.", ".ggcccgg.", "rrrrrrrrr", "gggGgGggg", ".ggggggg."]
}
