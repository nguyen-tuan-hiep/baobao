#if DEBUG
import SwiftUI

/// Draws the app icons and sheets of every pose and scene, for `scripts/icons.sh`. Debug builds only: `-icons YES -mascot huhu` has the
/// app write that mascot's to its Documents.
enum IconMaker {
    /// The two colours of the rays behind the mascot.
    private static func rays(_ e: SeasonEvent) -> (UInt32, UInt32) {
        switch e {
        case .none: (0x111111, 0x262626)
        case .spring: (0xf0799f, 0xf88fb1)
        case .summer: (0x1590d8, 0x31a6ea)
        case .autumn: (0x74371b, 0x894524)
        case .winter: (0x4d9ad6, 0x68aee3)
        case .lunarNewYear: (0x931616, 0xa92222)
        case .dragonBoat: (0x0d7468, 0x15897b)
        case .midAutumn: (0x1a2148, 0x252e60)
        case .halloween: (0x361d60, 0x472878)
        case .christmas: (0x145434, 0x1b6741)
        }
    }

    /// One icon, 1024 by 1024.
    private static func draw(_ ctx: GraphicsContext, _ mascot: Mascot, _ e: SeasonEvent) {
        let look = mascot.flat, bao = look != nil, (a, b) = rays(e)
        ctx.fill(Path(CGRect(x: 0, y: 0, width: 1024, height: 1024)), with: .color(Color(hex: a)))
        for i in stride(from: 0, to: 16, by: 2) {
            var p = Path(); p.move(to: CGPoint(x: 620, y: 640))
            for k in [i, i + 1] { let r = Double(k) * .pi / 8; p.addLine(to: CGPoint(x: 620 + cos(r) * 2000, y: 640 + sin(r) * 2000)) }
            ctx.fill(p, with: .color(Color(hex: b)))
        }
        func put(_ rows: [String], _ x: CGFloat, _ y: CGFloat, _ cell: CGFloat, turn: Double = 0, _ flat: @escaping Flat.Art) {
            var c = ctx; c.translateBy(x: x, y: y); c.rotate(by: .degrees(turn))
            Pixels.cells(c, rows[...], x: -CGFloat(rows[0].count) * cell / 2, y: -CGFloat(rows.count) * cell / 2, cell: cell, flat: flat)
        }
        func flower(_ g: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ hex: UInt32 = 0xffffff, _ heart: UInt32 = 0xffc83d) {
            if bao { return Flat.blossom(g, x, y, s * 1.75, hex, heart: heart) }
            for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] as [(CGFloat, CGFloat)] { Pixels.box(g, x + dx * s - s / 2, y + dy * s - s / 2, s + 0.5, s + 0.5, hex) }
            Pixels.box(g, x - s / 2, y - s / 2, s, s, heart)
        }
        // Round for the flat mascots, square for the pixel ones.
        func spot(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ hex: UInt32, _ opacity: Double = 1) {
            let r = CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)
            ctx.fill(bao ? Path(ellipseIn: r) : Path(r), with: .color(Color(hex: hex).opacity(opacity)))
        }
        let dots: [(CGFloat, CGFloat, CGFloat)] = [(96, 120, 34), (250, 300, 24), (90, 470, 26), (330, 90, 22), (640, 70, 26), (900, 130, 34), (960, 330, 22), (60, 760, 30), (800, 260, 18), (190, 640, 18)]
        switch e {
        case .spring: for (x, y, s) in dots { flower(ctx, x, y, s, 0xffd9e5) }
        case .summer:
            var s = ctx; s.translateBy(x: 170, y: 170)
            for i in 0..<10 { var r = s; r.rotate(by: .degrees(Double(i) * 36)); r.box(-13, -205, 26, 56, bao ? 13 : 0, 0xffc83d) }
            ctx.fill(Path(ellipseIn: CGRect(x: 50, y: 50, width: 240, height: 240)), with: .color(Color(hex: 0xffd95a)))
            put(Summer.cloud, 800, 130, 22, Flat.cloud)
        case .autumn: for (i, (x, y, s)) in dots.enumerated() { put(Autumn.leaf, x, y, s * 0.55, turn: Double(i * 67), Flat.maple(0xe8842c)) }
        case .winter, .christmas: for (x, y, s) in dots { spot(x, y, s, 0xffffff, 0.9) }
        case .lunarNewYear:
            for (x, y) in [(130, 0), (900, 0)] as [(CGFloat, CGFloat)] { Pixels.box(ctx, x - 5, y, 10, 90, 0xffc83d); put(MidAutumn.lantern, x, y + 170, 24, Flat.lantern) }
        case .dragonBoat: for (x, y, s) in dots { put(["..gg", ".ggg", "ggg.", "gg.."], x, y, s * 0.6, { c in var c = c; c.scaleBy(x: 0.42, y: 0.55); Flat.bamboo(c) }) }
        case .midAutumn:
            ctx.fill(Path(ellipseIn: CGRect(x: 120, y: 60, width: 860, height: 860)), with: .color(Color(hex: 0xffd97a)))
            for (x, y, r) in [(250, 420, 60), (840, 260, 44), (330, 230, 36)] as [(CGFloat, CGFloat, CGFloat)] { ctx.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: 0xf5c95c))) }
            for (x, y, s) in dots where x < 100 || x > 890 || y < 72 { spot(x, y, s * 0.66, 0xffe9a8) }
        case .halloween:
            ctx.fill(Path(ellipseIn: CGRect(x: 680, y: 50, width: 290, height: 290)), with: .color(Color(hex: 0xffe08a)))
            put(Halloween.bats[0], 170, 190, 26, turn: -12, Flat.bats[0]); put(Halloween.bats[1], bao ? 110 : 480, bao ? 430 : 90, bao ? 15 : 18, Flat.bats[1])
        default: break
        }

        // The classic's close-up: 12 degrees over, cut off at the right and the bottom. Further back with something on its head.
        var m = ctx
        // Fengfeng's tall crest needs the room every day.
        let classic = e == .none && mascot != .fengfeng
        if bao { m.translateBy(x: classic ? 683 : 610, y: classic ? 858 : 850) } else { m.translateBy(x: classic ? 610 : 590, y: classic ? 800 : 815) }
        m.rotate(by: .degrees(-12))
        let k: CGFloat = bao ? (classic ? 7.2 : 5.9) : classic ? 7.2 : 6.7
        m.scaleBy(x: k, y: k); m.translateBy(x: -100, y: bao ? -133.5 : -115)
        // No shadow at its feet; those with a body of their own are drawn without one.
        if look?.own == nil { m.clip(to: Path(CGRect(x: -100, y: -100, width: 400, height: bao ? 268 : 260))) }
        let cool = e == .summer, happy = [.spring, .lunarNewYear, .midAutumn, .christmas].contains(e)
        if let own = look?.own {
            // A hat presses its crest down.
            own.body(m, .init(top: [.winter, .lunarNewYear, .dragonBoat, .halloween, .christmas].contains(e) ? 0.1 : 1), .init(eyes: cool ? .cool(up: 0) : happy ? .happy : .wink, mouth: .open))
            for left in [true, false] { own.arm(m, .init(), own.hand(left, 0)) }
        } else if let look {
            MascotMark(mood: cool ? .cool : happy ? .happy : .idle, only: mascot).paint(m)
            if !cool && !happy {
                // A wink: the right eye is painted over.
                m.fill(Path(ellipseIn: CGRect(x: 107, y: 93.5, width: 30, height: 35)), with: .color(Color(hex: look.fur)))
                m.fill(Path(ellipseIn: CGRect(x: 125, y: 127, width: 22, height: 13)), with: .color(Color(hex: look.cheek)))
                m.stroke(SVGPath.parse("M116 121Q123 111 130 121"), with: .color(Color(hex: 0x3a2418)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            }
        } else {
            // Under a hat only the fox's side tails.
            let hat = [.winter, .lunarNewYear, .dragonBoat, .midAutumn, .halloween, .christmas].contains(e)
            if mascot == .jiujiu { for i in PixelMascot.tailOrder where !hat || abs(i - 4) > 1 { PixelMascot.tail(m, i) } }
            PixelMascot.draw(m, look: mascot, eyes: cool ? .cool : happy ? .happy : .wink, tails: false)
        }
        let up: CGFloat = bao ? 0 : 6
        switch e {
        case .spring: for (x, y, s) in [(62, 70, 8), (84, 60, 7), (138, 72, 8)] as [(CGFloat, CGFloat, CGFloat)] { flower(m, x, y + up, s, 0xff6f9c) }
        case .autumn: Pixels.cells(m, Autumn.leaf[...], x: bao ? 72 : 74, y: bao ? 2 : 20, cell: 8, flat: Flat.maple(0xf39234))
        case .winter where !bao: Pixels.cells(m, ChristmasScene.woolly[...], x: 35, y: 7, cell: 5)
        case .winter: Pixels.cells(m, ChristmasScene.woolly[..<5], x: 35, y: 10, cell: 5, flat: Flat.pompom); Pixels.cells(m, ChristmasScene.woolly[5...], x: 35, y: 35, cell: 5, flat: Flat.wool)
        case .lunarNewYear: Pixels.cells(m, LunarNewYear.lion[...], x: 35, y: 26, cell: 5, flat: Flat.lion)
        case .dragonBoat: Pixels.cells(m, DragonBoat.zongzi[...], x: 65, y: 9 + up, cell: 7, flat: Flat.zongzi)
        case .midAutumn where !bao:
            for x in [66, 116] as [CGFloat] { Pixels.box(m, x + 4, 8, 12, 6, 0xffffff); Pixels.box(m, x, 14, 20, 62, 0xffffff); Pixels.box(m, x + 6, 20, 8, 48, 0xffa9bb) }
        case .midAutumn:
            for x in [76, 126] as [CGFloat] { let e = m.about(x, 66, turn: x < 100 ? -8 : 10); e.oval(x, 30, 13, 36, 0xffffff); e.oval(x, 33, 6, 25, 0xffa9bb) }
        case .halloween: Pixels.cells(m, Halloween.hat[...], x: 35, y: bao ? 6 : 24, cell: 5, flat: Flat.witchHat())
        case .christmas: ChristmasScene.santaHat(m)
        default: break
        }
    }

    @MainActor static func run() {
        checkPixels()
        let folder = URL.documentsDirectory.appending(path: "icons"), mascot = Mascot.current
        try? FileManager.default.removeItem(at: folder)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        func save(_ view: some View, _ name: String, scale: CGFloat = 2) {
            let r = ImageRenderer(content: view)
            r.scale = scale; r.isOpaque = scale == 1
            try? r.uiImage?.pngData()?.write(to: folder.appending(path: name + ".png"))
        }
        for e in SeasonEvent.allCases { save(Canvas { ctx, _ in draw(ctx, mascot, e) }.frame(width: 1024, height: 1024), "\(mascot.rawValue)-\(e.rawValue)", scale: 1) }

        // To look over: every pose, the faces, and every scene, untouched and tapped.
        func sheet(_ views: [AnyView], across: Int, _ hex: UInt32, _ name: String) {
            save(VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(stride(from: 0, to: views.count, by: across)), id: \.self) { row in HStack(spacing: 4) { ForEach(row..<min(row + across, views.count), id: \.self) { views[$0] } } }
            }.padding(8).background(Color(hex: hex)), name)
        }
        for (look, hex, t) in [("light", UInt32(0xffffff), 0.05), ("dark", 0x131f24, 0.35)] {
            sheet(Pose.allCases.map { AnyView(PosedMascot(pose: $0, size: 100, t: t)) }
                  + [Mood.idle, .happy, .sad, .thinking, .starry, .cool].map { AnyView(MascotMark(mood: $0, pose: MascotPose(armL: 0.2, armR: $0 == .happy ? 1.9 : 0.2)).frame(width: 130, height: 100)) }, across: 7, hex, "poses-\(look)")
        }
        sheet(SeasonEvent.allCases.filter { $0 != .none }.flatMap { e in
            [Taps(), Taps(count: 1, recent: [(1.2, CGPoint(x: 250, y: 60))])].map { taps in
                AnyView(Canvas { ctx, _ in ctx.translateBy(x: 0, y: 50); e.draw(ctx, CGSize(width: 390, height: e.height), t: 1, taps: taps) }.frame(width: 390, height: e.height + 64))
            }
        }, across: 4, 0x131f24, "scenes")
        sheet((0..<12).map { i in AnyView(Canvas { ctx, _ in PullScene.draw(ctx, mascot, Double(i) / 12) }.frame(width: 300, height: 108)) }, across: 4, 0x131f24, "pull")
        try? Data().write(to: folder.appending(path: "done"))
    }

    /// A cell takes the colour most of it has, and keeps its place.
    private static func checkPixels() {
        let s = PixelArt.samples, c = CGContext(data: nil, width: s * 2, height: s, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        c.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)); c.fill(CGRect(x: 0, y: 0, width: s - 1, height: s))
        let small = PixelArt.pixelated(c.makeImage()!)!, bytes = small.dataProvider!.data! as Data
        precondition(small.width == 2 && small.height == 1 && Array(bytes.prefix(8)) == [255, 0, 0, 255, 0, 0, 0, 0], "pixelated")
        precondition(PixelArt.words.values.allSatisfy { rows in rows.allSatisfy { $0.count == rows[0].count } }, "words: rows of one length")
    }
}
#endif
