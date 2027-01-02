import SwiftUI
import WidgetKit

/// Shorthand for flat drawings: each call paints one solid shape.
extension GraphicsContext {
    func shape(_ d: String, _ hex: UInt32) { fill(SVGPath.cached(d), with: .color(.scene(hex))) }
    func line(_ d: String, _ hex: UInt32, _ width: CGFloat) {
        stroke(SVGPath.cached(d), with: .color(.scene(hex)), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
    func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ hex: UInt32) { oval(x, y, r, r, hex) }
    func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat, _ hex: UInt32) {
        fill(Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2)), with: .color(.scene(hex)))
    }
    func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ hex: UInt32) {
        fill(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .continuous), with: .color(.scene(hex)))
    }
    /// A copy turned and scaled about a point.
    func about(_ x: CGFloat, _ y: CGFloat, turn degrees: Double = 0, sx: CGFloat = 1, sy: CGFloat = 1) -> GraphicsContext {
        var c = self
        c.translateBy(x: x, y: y); c.rotate(by: .degrees(degrees)); c.scaleBy(x: sx, y: sy); c.translateBy(x: -x, y: -y)
        return c
    }
    /// Draws `art`, made for the left of the 200-point box, and again mirrored on the right.
    func both(_ art: (GraphicsContext) -> Void) {
        art(self)
        art(about(100, 0, sx: -1))
    }
    /// A shape in its shade, then lit from the upper left, with `marks` on it cut off at its edge.
    func shaded(_ d: String, _ lit: Color, _ shade: Color, marks: (GraphicsContext) -> Void) {
        let path = SVGPath.cached(d)
        var c = self
        c.clip(to: path)
        c.fill(path, with: .color(shade))
        var l = c
        l.translateBy(x: -8, y: -5)
        l.fill(path, with: .color(lit))
        marks(c)
    }
    /// Where to draw a limb: `along` it from its start, x being the way it goes, and about the `hand` at its end.
    func limb(from a: CGPoint, to b: CGPoint) -> (along: GraphicsContext, hand: GraphicsContext, long: CGFloat) {
        var along = self
        along.translateBy(x: a.x, y: a.y); along.rotate(by: .radians(atan2(b.y - a.y, b.x - a.x)))
        let long = hypot(b.x - a.x, b.y - a.y)
        var hand = along
        hand.translateBy(x: long, y: 0)
        return (along, hand, long)
    }
}

/// The app's icons: chunky, flat and many-coloured, drawn on a 48-point grid. Most stand on a darker lower edge, like the cards.
enum Icon: String, CaseIterable {
    case home, cards, lessons, speaker, radicals
    case menu, back, close, check, save, study, search, bookmark, chart, gear
    case flame, flameOff, book, clock, words, star
    case target, bell, brain, calendar, forward, speed, note, theme, appIcon, cloud, sync, upload, download, reset, trash, key, qr, copy, plus
    case ear, mouth, warning
    case printer, eye, eyeOff, sliders
    case practice, trophy
    case copyGlyph, trace
    case ai, aiErase, strokeErase, aiGlyph, translate, translateOff, brush, me
    case mascot, event, sound, backup
    case noteKey, noteQuiz, noteAlert, noteTip, noteBrain, noteLantern, noteMask, noteSparkle, noteRight, noteWrong
    case explore, overview, areas, filter, placeHistory, placeNature, placeCity, placeFood, placeCulture, placeAnimal
    case photo, camera, freeze, torch, torchOff, page, original

    /// Paints the icon; `t` (0 to 1) is where it is in its loop, for those that move.
    func draw(_ c: GraphicsContext, t: Double = 0) {
        let w = sin(2 * .pi * t)
        switch self {
        case .home:
            // A solid gable under the roof, so the house has no hole in it.
            c.box(31, 8, 6, 12, 2, 0x1261a8)
            c.shape("M10 24L24 13L38 24V41Q38 44 35 44H13Q10 44 10 41Z", 0xa9dcf7)
            c.shape("M10 24L24 13L38 24V38Q38 41 35 41H13Q10 41 10 38Z", 0xeaf8ff)
            c.dot(24, 21, 2.8, 0xffc800)
            c.shape("M19 41V33Q19 28 24 28Q29 28 29 33V41Z", 0x1261a8); c.dot(26.5, 35.5, 1.2, 0xffd900)
            c.line("M6 25L24 10L42 25", 0x1899d6, 7); c.line("M6 23L24 8L42 23", 0x1cb0f6, 7)
        case .cards:
            let b = c.about(24, 40, turn: 10 + 3 * w)
            b.box(15, 5, 24, 34, 6, 0xd33131); b.box(15, 5, 24, 31, 6, 0xffb4b4)
            let f = c.about(24, 42, turn: -8 - 2 * w)
            f.box(9, 10, 25, 34, 6, 0xd33131); f.box(9, 10, 25, 31, 6, 0xff5c5c)
            f.line("M15 20H28M21.5 17V20M17 20Q18 29 28 32M26 20Q25 29 15 32", 0xffffff, 3)
        case .lessons:
            c.shape("M12 22V35Q12 41 24 41Q36 41 36 35V22Z", 0x58a700)
            c.shape("M12 22V32Q12 38 24 38Q36 38 36 32V22Z", 0x58cc02)
            c.shape("M24 10L46 21L24 33L2 21Z", 0x58a700); c.shape("M24 7L46 18L24 29L2 18Z", 0x89e219)
            let s = c.about(41, 20, turn: 10 * w)
            s.line("M41 20V33", 0xffb81f, 3); s.oval(41, 36, 3.5, 4.5, 0xffc800)
            c.oval(24, 17.5, 4, 2, 0x58cc02)
        case .speaker, .sound:
            // Green in Settings, where the purple AI sparkle is the row below.
            let (edge, face, cone): (UInt32, UInt32, UInt32) = self == .sound ? (0x58a700, 0x58cc02, 0xa5ed6e) : (0xa568cc, 0xce82ff, 0xe5b8ff)
            c.shape("M4 19Q4 16 7 16H14L26 7V41L14 34H7Q4 34 4 31Z", edge)
            c.shape("M4 19Q4 16 7 16H14L26 7V37L14 30H7Q4 30 4 27Z", face)
            c.shape("M14 16L26 7V37L14 30Z", cone)
            // Waves at full strength when still (the dock's image), so they read yellow and orange, not brown.
            var a = c; a.opacity = 0.85 + 0.15 * w; a.line("M32 17Q37 23 32 30", 0xffc800, 4.5)
            var b = c; b.opacity = 0.85 + 0.15 * sin(2 * .pi * (t - 0.22)); b.line("M38 11Q48 23 38 36", 0xff9600, 4.5)
        case .radicals:
            // Three blocks, three colours: green, blue and orange, as parts that build a character.
            c.box(5, 5, 16, 39, 5, 0x58a700); c.box(5, 5, 16, 36, 5, 0x58cc02)
            let r = c.about(34, 14, turn: 6 * w)
            r.box(25, 5, 18, 18, 5, 0x1899d6); r.box(25, 5, 18, 15, 5, 0x1cb0f6)
            c.box(25, 26, 18, 18, 5, 0xe07b00); c.box(25, 26, 18, 15, 5, 0xff9600)
            c.line("M10 14H16M13 14V32", 0xffffff, 3); c.line("M30 12.5H38M30 33.5H38", 0xffffff, 3)
        case .menu:
            c.box(5, 8, 38, 10, 5, 0x1899d6); c.box(5, 8, 38, 7.5, 3.75, 0x1cb0f6)
            c.box(5, 20, 26, 10, 5, 0xe07b00); c.box(5, 20, 26, 7.5, 3.75, 0xff9600)
            c.box(5, 32, 38, 10, 5, 0x1899d6); c.box(5, 32, 38, 7.5, 3.75, 0x1cb0f6)
        case .back:
            c.line("M40 26H12M23 13.5L10 26L23 38.5", 0x1899d6, 9.5); c.line("M40 23H12M23 10.5L10 23L23 35.5", 0x1cb0f6, 9.5)
        case .close:
            c.line("M12 14L36 38M36 14L12 38", 0xea2b2b, 10); c.line("M12 11L36 35M36 11L12 35", 0xff4b4b, 10)
        case .check:
            c.line("M9 27L19 37L39 14", 0x58a700, 10); c.line("M9 24L19 34L39 11", 0x58cc02, 10)
        case .save:
            // The saved bookmark still grey, asking to be added.
            c.shape("M10 9Q10 4 15 4H33Q38 4 38 9V44L24 34L10 44Z", 0x8e9ba5); c.shape("M10 9Q10 4 15 4H33Q38 4 38 9V40L24 30L10 40Z", 0xb4c0c9)
            c.line("M24 11V25M17 18H31", 0xffffff, 5)
        case .study:
            // A hand of cards to play through.
            let b = c.about(24, 42, turn: 13)
            b.box(13, 4, 25, 35, 6, 0x1899d6); b.box(13, 4, 25, 32, 6, 0x84d8ff)
            let f = c.about(24, 42, turn: -7)
            f.box(8, 8, 27, 36, 6, 0x1899d6); f.box(8, 8, 27, 33, 6, 0x1cb0f6)
            f.shape("M16 18Q16 14.5 19 16.2L29 22.3Q31.5 24 29 25.7L19 31.8Q16 33.500 16 30Z", 0xffffff)
        case .explore:
            // A folded map with a pin standing on it.
            c.shape("M4 16L17 11V40L4 45Z", 0x3f8f0a); c.shape("M17 11L31 16V45L17 40Z", 0x1899d6); c.shape("M31 16L44 11V40L31 45Z", 0x3f8f0a)
            c.shape("M4 13L17 8V37L4 42Z", 0x89e219); c.shape("M17 8L31 13V42L17 37Z", 0x84d8ff); c.shape("M31 13L44 8V37L31 42Z", 0x58cc02)
            c.line("M9 32Q14 25 21 30Q26 34 29 31", 0xffffff, 2.6)
            let p = c.about(32, 32, turn: 5 * w)
            p.shape("M32 34Q21 22 21 14.500Q21 4 32 4Q43 4 43 14.500Q43 22 32 34Z", 0xd33131)
            p.shape("M32 31Q21 20 21 13Q21 3 32 3Q43 3 43 13Q43 20 32 31Z", 0xff4b4b); p.dot(32, 13.5, 4.5, 0xffffff)
        case .overview:
            // Four corners drawing back to the whole land.
            for (d, y) in [(0x1899d6, 2.5), (0x1cb0f6, 0)] as [(UInt32, CGFloat)] {
                var f = c; f.translateBy(x: 0, y: y)
                f.line("M6 15V6H15M33 6H42V15M42 31V40H33M15 40H6V31", d, 5.5)
            }
            c.shape("M13 21Q15 15 21 17Q25 12 31 15Q37 17 35 24Q36 31 29 32Q25 37 20 33Q12 32 13 21Z", 0x58a700)
            c.shape("M13 19.500Q15 13.5 21 15.500Q25 10.5 31 13.500Q37 15.5 35 22.500Q36 29 29 30Q25 35 20 31Q12 30 13 19.500Z", 0x89e219)
        case .areas:
            // A land in its areas.
            var e = c; e.translateBy(x: 0, y: 2.5); e.shape("M5 20Q7 10 16 12Q23 4 32 9Q43 11 41 22Q44 34 33 38Q25 45 17 39Q4 37 5 20Z", 0x3f8f0a); c.shape("M5 20Q7 10 16 12Q23 4 32 9Q43 11 41 22Q44 34 33 38Q25 45 17 39Q4 37 5 20Z", 0x89e219)
            c.shape("M24 8Q28 7 32 9Q43 11 41 22Q42 25 41.5 27L25 23Q20 17 24 8Z", 0xffc800); c.shape("M25 23L41.5 27Q41 35 33 38Q25 45 17 39Q17 29 25 23Z", 0x58cc02); c.line("M24 8Q20 17 25 23L41.5 27M25 23Q17 29 17 39", 0xffffff, 2.8)
        case .filter:
            // A funnel.
            var e = c; e.translateBy(x: 0, y: 2.5); e.shape("M8 4H40Q45 4 43 8.5L30 24V36Q30 38 28 39L21 42.5Q18 43.5 18 40.5V24L5 8.5Q3 4 8 4Z", 0xe09b00); c.shape("M8 4H40Q45 4 43 8.5L30 24V36Q30 38 28 39L21 42.5Q18 43.5 18 40.5V24L5 8.5Q3 4 8 4Z", 0xffc800)
            c.shape("M8 4H40Q45 4 43 8.5L40.5 11.500H7.500L5 8.5Q3 4 8 4Z", 0xffe373)
        case .placeHistory:
            // A palace gate.
            c.box(4, 38, 40, 6, 2.5, 0x9aa8b2); c.box(4, 37, 40, 4.5, 2.2, 0xd5dee4)
            c.box(10, 22, 28, 16, 1.5, 0xd33131); c.box(10, 22, 28, 13.5, 1.5, 0xff4b4b)
            c.shape("M19.5 38V32Q19.5 27.5 24 27.500Q28.5 27.5 28.5 32V38Z", 0x8c1d1d)
            c.shape("M14 9H34Q36 17 45 20.500Q44 25 38 25H10Q4 25 3 20.500Q12 17 14 9Z", 0xe09b00); c.shape("M14 7H34Q36 15 45 18.500Q44 22.5 38 22.500H10Q4 22.5 3 18.500Q12 15 14 7Z", 0xffc800)
            c.line("M14 7H34", 0xe09b00, 4)
        case .placeNature:
            c.dot(36, 13, 7, 0xe09b00); c.dot(36, 12, 7, 0xffc800)
            c.shape("M3 42L18 14Q21 9.5 24 14L32 27L35 23Q37 20.5 39 23L46 42Q46 44 43 44H6Q3 44 3 42Z", 0x3f8f0a)
            c.shape("M3 39L18 11Q21 6.5 24 11L32 24L35 20Q37 17.5 39 20L46 39Q46 41 43 41H6Q3 41 3 39Z", 0x58cc02)
            c.shape("M18 11Q21 6.5 24 11L28.5 18.500L24.5 17.500L21 21L17 17.500L13.5 19.500Z", 0xffffff)
        case .placeCity:
            c.box(5, 20, 15, 24, 3, 0x1899d6); c.box(5, 20, 15, 21, 3, 0x1cb0f6)
            c.box(30, 25, 13, 19, 3, 0xe07b00); c.box(30, 25, 13, 16, 3, 0xff9600)
            c.line("M25 4V12", 0x7c89e8, 3); c.box(17, 10, 16, 34, 3.5, 0x5562e0); c.box(17, 10, 16, 31, 3.5, 0x7b88ff)
            c.line("M22 17V19M28 17V19M22 24V26M28 24V26M22 31V33M28 31V33", 0xffffff, 3)
            c.line("M11 27V29M11 34V35M37 32V34", 0xffffff, 3)
        case .placeFood:
            c.line("M30 20L40 4M35 21L45 7", 0xb45309, 3.5)
            c.shape("M4 22H44Q43 37 32 40V43Q32 44 30 44H18Q16 44 16 43V40Q5 37 4 22Z", 0xd33131); c.shape("M4 22H44Q43 34.5 32 37.500V40Q32 41 30 41H18Q16 41 16 40V37.500Q5 34.5 4 22Z", 0xff4b4b)
            c.line("M9 21Q13 15 17 20Q21 14 25 20Q29 15 33 20", 0xffc800, 4.5); c.line("M5 23H43", 0xffffff, 3.5)
        case .placeCulture:
            // A vase.
            c.shape("M17 6H31V14Q41 19 40 29Q39 38 32 44H16Q9 38 8 29Q7 19 17 14Z", 0xc3d3dd); c.shape("M17 6H31V14Q41 19 40 28Q39 36 32 41.500H16Q9 36 8 28Q7 19 17 14Z", 0xf4f9fd)
            c.box(14.5, 3.5, 19, 6, 3, 0x1899d6); c.line("M10 21.500Q24 26 38 21.500M12 35.500Q24 39 36 35.5", 0x1cb0f6, 3)
            c.dot(24, 30, 3.6, 0x1899d6); c.dot(16.5, 29, 1.9, 0x1cb0f6); c.dot(31.5, 29, 1.9, 0x1cb0f6)
        case .placeAnimal:
            for (hex, y) in [(0xe07b00, 2.5), (0xff9600, 0)] as [(UInt32, CGFloat)] {
                c.oval(8.5, 21 + y, 5, 6.2, hex); c.oval(18, 11 + y, 5.2, 6.8, hex); c.oval(30, 11 + y, 5.2, 6.8, hex); c.oval(39.5, 21 + y, 5, 6.2, hex)
                var f = c; f.translateBy(x: 0, y: y)
                f.shape("M24 21Q31 21 35 30Q39 39 32 41Q28 42 24 39.500Q20 42 16 41Q9 39 13 30Q17 21 24 21Z", hex)
            }
        case .search:
            // A charcoal rim, not blue: Home is the blue one.
            c.line("M31 31L41 41", 0xb45309, 8); c.line("M31 30L41 40", 0xff9600, 7)
            c.dot(20, 20, 16, 0x2b3237); c.dot(20, 19, 15, 0x4b5359); c.dot(20, 19, 10, 0xd9f2ff)
            c.line("M14 18Q15 14 19 13", 0xffffff, 3)
        case .bookmark:
            // Orange, not red: on a word's page it sits across from the red close button.
            c.shape("M10 9Q10 4 15 4H33Q38 4 38 9V44L24 34L10 44Z", 0xe07b00)
            c.shape("M10 9Q10 4 15 4H33Q38 4 38 9V40L24 30L10 40Z", 0xff9600)
            c.fill(Icon.softStar(24, 17.5, 7.5), with: .color(Color(hex: 0xffd900)))
        case .chart:
            for (i, (x, h, hi, lo)) in ([(6, 16, 0xa9b4ff, 0x7c89e8), (19, 25, 0x7b88ff, 0x5562e0), (32, 34, 0x5262f0, 0x3442c4)] as [(CGFloat, CGFloat, UInt32, UInt32)]).enumerated() {
                let k = h + 3 * sin(2 * .pi * (t - Double(i) * 0.2))
                c.box(x, 43 - k, 10, k, 3.5, lo); c.box(x, 43 - k, 10, k - 3, 3.5, hi)
            }
        case .gear:
            let g = c.about(24, 24, turn: 45 * t)
            for i in 0..<8 { g.about(24, 24, turn: Double(i) * 45).box(20, 3, 8, 12, 3, 0x7d8c96) }
            c.dot(24, 25, 15, 0x7d8c96); c.dot(24, 24, 15, 0xa9b6be); c.dot(24, 24.8, 9, 0x1899d6); c.dot(24, 24, 9, 0x1cb0f6); c.dot(24, 24, 4.5, 0xffffff)
        case .flame: Flame.paint(c, t, Flame.lit)
        case .flameOff: Flame.paint(c, nil, [0x8b99a3, 0xaebbc4, 0xc6d0d6, 0xe4ebef])
        case .book:
            c.shape("M4 11Q14 8 24 13Q34 8 44 11V41Q34 38 24 43Q14 38 4 41Z", 0x58a700)
            c.shape("M4 9Q14 6 24 11Q34 6 44 9V38Q34 35 24 40Q14 35 4 38Z", 0x58cc02)
            c.shape("M8 12Q16 10 22.5 14V35Q16 31 8 33Z", 0xffffff); c.shape("M40 12Q32 10 25.5 14V35Q32 31 40 33Z", 0xe9f7e2)
            c.line("M12 18Q16 17 19 19M12 24Q16 23 19 25M36 18Q32 17 29 19M36 24Q32 23 29 25", 0xa5ed6e, 2.5)
        case .clock:
            c.dot(24, 26, 19, 0x1899d6); c.dot(24, 23.5, 19, 0x1cb0f6); c.dot(24, 23.5, 13.5, 0xffffff)
            c.about(24, 23.5, turn: 360 * t).line("M24 23.5V14.5", 0x37464f, 3.5)
            c.line("M24 23.5L29 26", 0xff4b4b, 3.5); c.dot(24, 23.5, 2.4, 0x37464f)
        case .words:
            c.box(8, 4, 33, 41, 6, 0x1899d6); c.box(8, 4, 33, 37, 6, 0x1cb0f6); c.box(12, 34, 29, 5, 2, 0xffffff)
            c.box(15, 10, 19, 16, 4, 0xd9f2ff)
            c.line("M20 22L24.5 13.5L29 22M21.8 19H27.2", 0x1899d6, 2.6)
        case .star:
            let s = c.about(24, 24, sx: 1 + 0.06 * w, sy: 1 + 0.06 * w)
            s.fill(Icon.starPath(24, 27, 21), with: .color(Color(hex: 0xe6a800))); s.fill(Icon.starPath(24, 24, 21), with: .color(Color(hex: 0xffc800)))
        case .target:
            c.dot(23, 26, 19, 0xea2b2b); c.dot(23, 24, 19, 0xff4b4b); c.dot(23, 24, 13, 0xffffff); c.dot(23, 24, 7, 0xff4b4b)
            c.line("M23 24L37 10", 0x8a4b2a, 3.5); c.shape("M35 12L36 5L42 1L43 6L47 8L42 13Z", 0xffc800)
        case .bell:
            let b = c.about(24, 6, turn: 10 * w)
            b.dot(24, 39, 5, 0xe07b00); b.dot(24, 7, 3.5, 0xe6a800)
            b.shape("M24 7Q36 7 36 21Q36 30 41 35Q41 38 38 38H10Q7 38 7 35Q12 30 12 21Q12 7 24 7Z", 0xe6a800)
            b.shape("M24 7Q36 7 36 20Q36 28 41 32Q41 35 38 35H10Q7 35 7 32Q12 28 12 20Q12 7 24 7Z", 0xffc800)
            b.line("M18 14Q16 17 16 22", 0xffe89a, 3)
        case .brain:
            c.oval(24, 27, 20, 17, 0xe0589f)
            for (x, y, r) in [(14, 18, 9), (25, 13, 9), (35, 19, 9), (12, 28, 9), (24, 25, 11), (36, 29, 8), (22, 34, 8)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0xff9ecb) }
            c.line("M24 8V38M14 17Q20 18 18 24M12 30Q17 28 20 32M34 17Q29 19 31 24M36 31Q31 29 29 33", 0xe0589f, 2.6)
        case .calendar:
            c.box(6, 8, 36, 36, 7, 0xb9c6cf); c.box(6, 8, 36, 33, 7, 0xffffff)
            c.shape("M6 18V14Q6 8 12 8H36Q42 8 42 14V18Z", 0xff4b4b)
            c.line("M15 5V11M33 5V11", 0x9c332c, 4)
            for (i, hex) in ([0xffc800, 0x58cc02, 0x1cb0f6, 0xce82ff, 0xff86d0, 0xd5dee4] as [UInt32]).enumerated() { c.box(11 + CGFloat(i % 3) * 9.5, 22 + CGFloat(i / 3) * 8.5, 7, 6, 2, hex) }
        case .forward:
            c.shape("M5 13Q5 8 9.5 11L23 21V13Q23 8 27.5 11L43 22.5Q46 25.5 43 28.5L27.5 40Q23 43 23 38V30L9.5 40Q5 43 5 38Z", 0x58a700)
            c.shape("M5 10Q5 5 9.5 8L23 18V10Q23 5 27.5 8L43 19.5Q46 22.5 43 25.5L27.5 37Q23 40 23 35V27L9.5 37Q5 40 5 35Z", 0x89e219)
        case .speed:
            c.dot(24, 26, 19, 0x7d8c96); c.dot(24, 24, 19, 0xa9b6be); c.dot(24, 24, 14, 0xffffff)
            c.line("M13.5 28Q12 17 20 13.5", 0x58cc02, 3.5); c.line("M28 13.5Q36 17 34.5 28", 0xff4b4b, 3.5)
            c.line("M24 26L31 18", 0x37464f, 4); c.dot(24, 26, 3.5, 0x37464f)
        case .note:
            c.line("M18 37V12L38 8V33", 0x1899d6, 5); c.line("M18 34V11L38 7V30", 0x1cb0f6, 5); c.line("M18 14L38 10", 0x1cb0f6, 7)
            c.oval(13, 37, 7, 5.5, 0x1899d6); c.oval(13, 35.5, 7, 5.5, 0x1cb0f6); c.oval(33, 33, 7, 5.5, 0x1899d6); c.oval(33, 31.5, 7, 5.5, 0x1cb0f6)
        case .theme:
            c.dot(24, 26, 19, 0x2258a5); c.dot(24, 24, 19, 0xffc800)
            c.shape("M24 5Q43 5 43 24Q43 43 24 43Z", 0x2b70c9)
            c.dot(32, 17, 2.2, 0xffffff); c.dot(36, 27, 1.6, 0xffffff); c.dot(30, 32, 2, 0xffffff)
        case .mascot:
            // Baobao with a paw up, whoever is picked: the page's own face for "mascot".
            c.line("M39 25L43 15", 0xe0964a, 7.5); c.line("M39 23.5L43 13.5", 0xffe3bd, 6.5)
            c.shape("M4 36Q4 13 24 13Q44 13 44 36Q44 44 24 44Q4 44 4 36Z", 0xe0964a)
            c.shape("M4 33.5Q4 12 24 12Q44 12 44 33.5Q44 41 24 41Q4 41 4 33.500Z", 0xfff2de)
            c.shape("M24 5Q29 5 29 10Q36 10 35 16Q31 20 28 16.500Q24 22 20 16.500Q17 20 13 16Q12 10 19 10Q19 5 24 5Z", 0xff9600)
            c.dot(24, 9, 3.5, 0xe07b00)
            c.oval(16.5, 27.5, 2.7, 3.6, 0x3a2418); c.oval(31.5, 27.5, 2.7, 3.6, 0x3a2418); c.dot(17.4, 26.2, 1, 0xffffff); c.dot(32.4, 26.2, 1, 0xffffff)
            c.oval(11, 33, 3.4, 2.2, 0xff9e9e); c.oval(37, 33, 3.4, 2.2, 0xff9e9e)
            c.shape("M19.500 31H28.500Q28 37 24 37Q20 37 19.500 31Z", 0xd33131)
        case .event:
            // A party popper going off.
            c.shape("M15 17L31 33L8.500 43.500Q3 45.500 5 40Z", 0xc2307f)
            c.shape("M15 15L31 31L8.500 41.500Q3 43.500 5 38Z", 0xff5fa8)
            c.shape("M12 21.500L25.500 34L19.500 36.800L9 27.500Z", 0xffd900); c.shape("M6.800 33L13.500 39.200L8.500 41.500Q3 43.500 5 38Z", 0xffd900)
            c.about(23, 23, turn: 45).oval(23, 23, 11.5, 4.5, 0x8a1f5a)
            c.line("M24 20Q22 13 27 10Q31 7 28 3", 0x1cb0f6, 4); c.line("M29 24Q36 27 38 22Q40 17 45 20", 0x58cc02, 4)
            c.line("M27 20L35 12", 0xff9600, 4)
            c.fill(Icon.softStar(40, 8, 4.5), with: .color(Color(hex: 0xffc800)))
            c.dot(16, 7, 2.8, 0xff4b4b); c.dot(41, 32, 2.8, 0xce82ff); c.dot(34, 37, 2.2, 0x1cb0f6)
        case .appIcon:
            // Four apps on a Home Screen, one of them this one.
            for (x, y, hi, lo) in [(4, 3, 0x1cb0f6, 0x1899d6), (26, 3, 0xff4b4b, 0xd33131), (4, 25, 0x58cc02, 0x58a700), (26, 25, 0xffc800, 0xe6a800)] as [(CGFloat, CGFloat, UInt32, UInt32)] {
                c.box(x, y, 18, 20, 6, lo); c.box(x, y, 18, 17.5, 6, hi)
            }
            c.line("M10 14.500L13 8L16 14.500", 0xffffff, 2.8); c.dot(35, 11.700, 4.2, 0xffffff); c.line("M9.500 34L12 36.500L16.500 31", 0xffffff, 3)
            c.shape("M28.500 38.500Q28.500 29 35 29Q41.500 29 41.500 38.500Q41.500 40.500 35 40.500Q28.500 40.500 28.500 38.500Z", 0xfff2de)
            c.dot(32.6, 35.5, 1.4, 0x3a2418); c.dot(37.4, 35.5, 1.4, 0x3a2418); c.dot(35, 29.3, 1.8, 0xe07b00)
        case .backup:
            // An archive box, orange next to the blue cloud.
            c.box(6, 14, 36, 31, 5, 0xc26200); c.box(6, 14, 36, 28, 5, 0xff9600)
            c.box(3, 6, 42, 13, 5, 0xe07b00); c.box(3, 5, 42, 11, 5, 0xffb84d)
            c.line("M24 22V33M18.500 28.500L24 34L29.500 28.500", 0xffffff, 4.5)
        case .cloud:
            c.shape("M13 41Q3 41 3 31Q3 23 11 22Q13 10 25 10Q36 10 38 21Q46 22 46 31Q46 41 36 41Z", 0x1482c0)
            c.shape("M13 38Q3 38 3 28Q3 20 11 19Q13 7 25 7Q36 7 38 18Q46 19 46 28Q46 38 36 38Z", 0x38bdff)
            c.line("M16 18Q18 13 24 13", 0xffffff, 3)
        case .sync:
            // Two arrows chasing round one circle, blue over the top and green under, each on a darker edge.
            for (from, to, face, edge) in [(200.0, 330.0, 0x1cb0f6, 0x1899d6), (20.0, 150.0, 0x58cc02, 0x58a700)] as [(Double, Double, UInt32, UInt32)] {
                for (dy, hex) in [(2.5, edge), (0, face)] as [(CGFloat, UInt32)] {
                    let o = CGPoint(x: 24, y: 23 + dy), r: CGFloat = 15
                    var arc = Path()
                    arc.addArc(center: o, radius: r, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false)
                    c.stroke(arc, with: .color(Color(hex: hex)), style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    // The head at the arc's end, pointing on round the circle.
                    let a = to * .pi / 180, p = CGPoint(x: o.x + r * cos(a), y: o.y + r * sin(a))
                    let t = CGPoint(x: -sin(a), y: cos(a)), n = CGPoint(x: cos(a), y: sin(a))
                    var head = Path()
                    head.move(to: CGPoint(x: p.x + 8 * t.x, y: p.y + 8 * t.y))
                    head.addLine(to: CGPoint(x: p.x + 8 * n.x - 2 * t.x, y: p.y + 8 * n.y - 2 * t.y))
                    head.addLine(to: CGPoint(x: p.x - 8 * n.x - 2 * t.x, y: p.y - 8 * n.y - 2 * t.y))
                    head.closeSubpath()
                    c.fill(head, with: .color(Color(hex: hex)))
                    c.stroke(head, with: .color(Color(hex: hex)), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                }
            }
        case .upload, .download:
            c.line("M8 30V40H40V30", 0x7d8c96, 6)
            let a = self == .upload ? c : c.about(24, 18, sy: -1)
            a.line("M24 32V14", 0x58cc02, 7); a.shape("M11 18Q9 16 11 14L22 3Q24 1 26 3L37 14Q39 16 37 18Q36 19 34 19H14Q12 19 11 18Z", 0x58cc02)
        case .reset:
            c.line("M13 14Q20 6 30 10Q41 15 39 27Q36 39 24 39Q14 39 10 30", 0xff9600, 6); c.shape("M5 6L7 21L21 17Z", 0xff9600)
        case .trash:
            c.shape("M9 15H39L36 41Q36 44 32 44H16Q12 44 12 41Z", 0xea2b2b); c.shape("M9 15H39L36.500 38Q36 41 32 41H16Q12 41 11.500 38Z", 0xff4b4b)
            c.line("M19 22V34M29 22V34", 0xffd0cd, 3.5); c.line("M18 9Q18 5 22 5H26Q30 5 30 9", 0xea2b2b, 4); c.box(5, 9, 38, 8, 4, 0xff7b74)
        case .key:
            c.line("M24 24L40 40M34 34L39 29", 0xe6a800, 6); c.line("M24 23L40 38.500M34 32.500L39 27.500", 0xffc800, 5.5)
            c.dot(16, 17, 12, 0xe6a800); c.dot(16, 15.5, 12, 0xffc800); c.dot(14.5, 14, 4.5, 0xffffff)
        case .qr:
            for (x, y, hex) in [(5, 5, 0x1cb0f6), (26, 5, 0x58cc02), (5, 26, 0xff86d0)] as [(CGFloat, CGFloat, UInt32)] { c.box(x, y, 17, 17, 5, hex); c.box(x + 5, y + 5, 7, 7, 2, 0xffffff) }
            c.box(27, 27, 7, 7, 2, 0xce82ff); c.box(37, 27, 6, 7, 2, 0xffc800); c.box(27, 37, 7, 6, 2, 0xffc800); c.box(37, 37, 6, 6, 2, 0xce82ff)
        case .trace:
            // A faint character in a dashed square, with a pencil going over it: write over the shown character.
            c.stroke(Path(roundedRect: CGRect(x: 4, y: 4, width: 32, height: 32), cornerRadius: 6), with: .color(Color(hex: 0x5fb8f5)), style: StrokeStyle(lineWidth: 2.5, dash: [4, 3]))
            c.line("M10 20H30M20 10V31", 0xa9dcf7, 4.5)
            c.line("M43 43L28 28", 0xe6a800, 9); c.line("M42.5 41.5L27.5 26.5", 0xffc800, 7); c.line("M44 44L41 41", 0xff86d0, 9)
            c.shape("M24 31.5L31.5 24L19 19Z", 0xffe2b8); c.dot(19.8, 19.8, 1.8, 0x4b4b4b)
        case .copyGlyph:
            // The copy sheets in white, for a coloured key (CopyButton).
            var back = c; back.opacity = 0.6; back.box(16, 5, 26, 31, 6, 0xffffff)
            c.box(6, 13, 26, 31, 6, 0xffffff); c.line("M12 22H26M12 29H22", Palette.grape, 3.5)
        case .copy:
            c.box(16, 5, 26, 31, 6, 0x1899d6); c.box(6, 13, 26, 31, 6, 0x1899d6); c.box(6, 13, 26, 28, 6, 0x84d8ff); c.line("M12 22H26M12 29H22", 0xffffff, 3.5)
        case .plus:
            c.dot(24, 26, 19, 0x58a700); c.dot(24, 23.5, 19, 0x58cc02); c.line("M24 14.500V32.500M15 23.500H33", 0xffffff, 6)
        case .ear:
            c.shape("M12 22Q10 5 25 5Q40 5 39 20Q38 28 31 32Q29 43 20 43Q13 43 13 36Z", 0xdc8a5a)
            c.shape("M12 20Q10 4 25 4Q40 4 39 18Q38 26 31 30Q29 41 20 41Q13 41 13 34Z", 0xffc9a3)
            c.line("M18 19Q18 10 25 10Q33 10 32 18Q31 22 26 24Q27 29 22 31", 0xdc8a5a, 3.5)
        case .mouth:
            c.shape("M3 23Q12 9 19 13Q24 16 29 13Q36 9 45 23Q36 42 24 42Q12 42 3 23Z", 0xea2b2b)
            c.shape("M3 21Q12 7 19 11Q24 14 29 11Q36 7 45 21Q36 39 24 39Q12 39 3 21Z", 0xff4b4b)
            c.shape("M10 21Q24 17 38 21Q33 31 24 31Q15 31 10 21Z", 0x7a1c18); c.shape("M12 20.800Q24 17 36 20.800Q34 24 24 24Q14 24 12 20.800Z", 0xffffff)
        case .printer:
            c.box(12, 4, 24, 16, 3, 0xb9c6cf); c.box(12, 4, 24, 14, 3, 0xffffff)
            c.box(4, 15, 40, 22, 6, 0x7d8c96); c.box(4, 15, 40, 19, 6, 0xa9b6be); c.dot(37, 21, 2.2, 0x58cc02)
            c.box(11, 27, 26, 18, 3, 0xb9c6cf); c.box(11, 27, 26, 16, 3, 0xffffff); c.line("M16 33H32M16 38H27", 0x84d8ff, 2.6)
        // Live Translate's own, one set: sky blue, with yellow for what shines.
        case .photo:
            // A picture of hills under the sun.
            c.box(3, 9, 42, 35, 8, 0x1899d6); c.box(3, 6, 42, 35, 8, 0x1cb0f6); c.box(7.5, 10.5, 33, 26, 4.5, 0xffffff)
            c.dot(16, 18.5, 4, 0xffc800)
            c.shape("M7.500 33L16 25Q18 23 20 25L24 29L30 21Q32 19 34 21L40.500 28V32Q40.500 36.500 36 36.500H12Q7.500 36.500 7.500 33Z", 0x84d8ff)
        case .camera:
            c.shape("M17 9H31L34 14H40Q46 14 46 20V38Q46 44 40 44H8Q2 44 2 38V20Q2 14 8 14H14Z", 0x1899d6); c.shape("M17 6H31L34 11H40Q46 11 46 17V35Q46 41 40 41H8Q2 41 2 35V17Q2 11 8 11H14Z", 0x1cb0f6)
            c.dot(24, 26, 11, 0xffffff); c.dot(24, 26, 7.5, 0x84d8ff); c.dot(24, 26, 4, 0x1899d6); c.dot(39, 18, 2.4, 0xffc800)
        case .page:
            c.box(7, 5, 34, 41, 7, 0x1899d6); c.box(7, 2, 34, 41, 7, 0x1cb0f6)
            c.line("M15 13H33M15 22.500H33", 0xffffff, 4.5); c.line("M15 32H25", 0xffc800, 4.5)
        case .freeze:
            for x in [9, 27] as [CGFloat] { c.box(x, 8, 12, 36, 5, 0x1899d6); c.box(x, 5, 12, 36, 5, 0x1cb0f6) }
        case .torch, .torchOff:
            // A flashlight standing up, lit or not.
            let on = self == .torch
            if on { c.line("M24 2V6M11 4L13.500 8M37 4L34.500 8", 0xffc800, 4) }
            c.shape("M17 24H31V42Q31 46 27 46H21Q17 46 17 42Z", 0x1899d6); c.shape("M17 24H31V39Q31 43 27 43H21Q17 43 17 39Z", 0x1cb0f6)
            c.shape("M10 12H38V16Q38 21 31 26H17Q10 21 10 16Z", 0x1899d6); c.box(10, 11, 28, 7, 3, on ? 0xffc800 : 0x84d8ff); c.box(21.5, 30, 5, 8, 2.5, 0xffffff)
        case .eye, .eyeOff, .original:
            let blue = self == .original
            c.shape("M2 26Q12 10 24 10Q36 10 46 26Q36 42 24 42Q12 42 2 26Z", blue ? 0x1899d6 : 0x7d8c96); c.shape("M2 24Q12 8 24 8Q36 8 46 24Q36 40 24 40Q12 40 2 24Z", blue ? 0x1cb0f6 : 0xa9b6be)
            c.shape("M8 24Q15 13 24 13Q33 13 40 24Q33 35 24 35Q15 35 8 24Z", 0xffffff); c.dot(24, 24, 8.5, 0x1cb0f6); c.dot(24, 24, 4.5, 0x3a2418); c.dot(27, 21, 2.2, 0xffffff)
            if self == .eyeOff { c.line("M8 42L40 6", 0xffffff, 10); c.line("M8 42L40 6", 0xff4b4b, 5.5) }
        case .sliders:
            for (y, x) in [(11, 32), (24, 16), (37, 29)] as [(CGFloat, CGFloat)] {
                c.line("M7 \(y)H41", 0xc2ccd3, 5); c.dot(x, y + 1.5, 6.5, 0x1899d6); c.dot(x, y, 6.5, 0x1cb0f6)
            }
        case .practice:
            c.shape("M14 13H34Q42 13 44 25L46 36Q47 44 40 43Q36 42 32 35H16Q12 42 8 43Q1 44 2 36L4 25Q6 13 14 13Z", 0xea2b2b)
            c.shape("M14 10H34Q42 10 44 22L46 33Q47 41 40 40Q36 39 32 32H16Q12 39 8 40Q1 41 2 33L4 22Q6 10 14 10Z", 0xff4b4b)
            c.line("M16 16V26M11 21H21", 0xffffff, 4.5); c.dot(30, 24, 3.5, 0xffc800); c.dot(36, 18, 3.5, 0x1cb0f6)
        case .trophy:
            c.line("M12 11H5Q5 23 14 24M36 11H43Q43 23 34 24", 0xe6a800, 4.5)
            c.box(13, 38, 22, 8, 3, 0x8a4b2a); c.box(20, 28, 8, 12, 2, 0xe6a800)
            c.shape("M11 8Q11 5 14 5H34Q37 5 37 8V19Q37 33 24 33Q11 33 11 19Z", 0xe6a800)
            c.shape("M11 6Q11 3 14 3H34Q37 3 37 6V17Q37 30 24 30Q11 30 11 17Z", 0xffc800)
            c.fill(Icon.softStar(24, 15.5, 6.3), with: .color(Color(hex: 0xffffff)))
        case .ai:
            // A big lilac sparkle that twinkles, with a small yellow one and a pink dot: made by AI.
            let s = c.about(20, 27, sx: 1 + 0.05 * w, sy: 1 + 0.05 * w)
            s.fill(Icon.sparkle(20, 29, 17), with: .color(Color(hex: 0xa568cc))); s.fill(Icon.sparkle(20, 27, 17), with: .color(Color(hex: 0xce82ff)))
            s.fill(Icon.sparkle(17, 23, 5), with: .color(Color(hex: 0xf0d4ff)))
            c.about(37, 11, sx: 1 - 0.12 * w, sy: 1 - 0.12 * w).fill(Icon.sparkle(37, 11, 9), with: .color(Color(hex: 0xffc800)))
            c.dot(39, 36, 3.5, 0xff86d0)
        case .aiErase:
            c.fill(Icon.sparkle(18, 20, 17), with: .color(Color(hex: 0xa568cc))); c.fill(Icon.sparkle(18, 18, 17), with: .color(Color(hex: 0xce82ff)))
            c.fill(Icon.sparkle(15, 14, 5), with: .color(Color(hex: 0xf0d4ff)))
            Self.eraser(c, w); c.dot(7, 40, 2.6, 0xce82ff); c.dot(15, 44, 2, 0xf0d4ff)
        case .strokeErase:
            // A character in the brush icon's orange, its last stroke half wiped away.
            c.line("M5 14.5H32M18.5 5.5Q18.5 21 5 30M19.5 16Q23 24 31 28", 0xe07b00, 5.5); c.line("M5 13H32M18.5 4Q18.5 19.5 5 28.5M19.5 14.5Q23 22.5 31 26.5", 0xff9600, 5.5)
            Self.eraser(c, w); c.dot(7, 40, 2.6, 0xff9600); c.dot(15, 44, 2, 0xffc88a)
        case .aiGlyph:
            // The sparkles in white, for a coloured key (AIButton) or the green pill.
            c.fill(Icon.sparkle(20, 27, 17), with: .color(.white))
            var small = c; small.opacity = 0.8; small.fill(Icon.sparkle(37, 11, 9), with: .color(.white)); small.dot(39, 36, 3.5, 0xffffff)
        case .me:
            // The learner across from Baobao in a chat: a round-faced kid in a blue top, drawn like the other icons,
            // each part on a darker edge with a light highlight.
            c.shape("M5 48Q5 33 24 33Q43 33 43 48Z", 0x1899d6); c.shape("M5 46Q5 31 24 31Q43 31 43 46Z", 0x1cb0f6)
            c.shape("M18 31.5L24 38.5L30 31.5Z", 0xffffff)
            c.dot(11, 20, 3.2, 0xf3b98a); c.dot(37, 20, 3.2, 0xf3b98a)
            c.dot(24, 20.5, 13, 0xf3b98a); c.dot(24, 19, 13, 0xffd9b3)
            c.shape("M10.5 19Q9.5 5.5 24 5.5Q38.5 5.5 37.5 19Q35.5 12 28.5 11.5Q25 15.5 17 15Q13 15 10.5 19Z", 0x26323a)
            c.shape("M10.5 17Q9.5 4 24 4Q38.5 4 37.5 17Q35.5 10.5 28.5 10Q25 14 17 13.5Q13 13.5 10.5 17Z", 0x37464f)
            c.line("M16.5 8.5Q19.5 6.8 23.5 6.8", 0x5b6b75, 2.4)
            c.dot(19, 21, 2.2, 0x37464f); c.dot(29, 21, 2.2, 0x37464f)
            c.dot(19.7, 20.2, 0.75, 0xffffff); c.dot(29.7, 20.2, 0.75, 0xffffff)
            c.oval(15, 25.5, 2.8, 1.7, 0xffa8a8); c.oval(33, 25.5, 2.8, 1.7, 0xffa8a8)
            c.line("M21.5 26Q24 28.6 26.5 26", 0x37464f, 1.8)
        case .translate, .translateOff:
            // 文 on a blue card, A on a green one: Chinese into your language.
            c.box(3, 5, 28, 29, 7, 0x1899d6); c.box(3, 5, 28, 27, 7, 0x1cb0f6)
            c.line("M10 13H24M17 9.5V13M11.5 13Q13 23 24 26M22.5 13Q21 23 10 26", 0xffffff, 3)
            c.box(21, 19, 24, 26, 7, 0x58a700); c.box(21, 19, 24, 24, 7, 0x58cc02)
            c.line("M27.5 37.5L33 24.5L38.5 37.5M29.5 33H36.5", 0xffffff, 3.2)
            if self == .translateOff { c.line("M8 42L40 6", 0xffffff, 10); c.line("M8 42L40 6", 0xff4b4b, 5.5) }
        case .brush:
            // A writing brush whose tip has just laid an orange stroke, as the stroke-order tiles show the next one.
            c.line("M10 42H40", 0xff9600, 4.5)
            c.line("M42 6L25 24", 0x8a4b2a, 7); c.line("M41.5 4.5L24.5 22.5", 0xdc8a5a, 6)
            c.line("M26.5 21.5L22.5 25.5", 0xffc800, 8)
            c.shape("M19 24Q25 28 24 31Q20 38 8 40Q12 31 19 24Z", 0x4b4b4b); c.shape("M19 24Q23 26.5 22.5 29Q18 35 8 40Q13 31 19 24Z", 0x777777)
        case .warning:
            c.shape("M20 8Q24 2 28 8L45 37Q48 44 41 44H7Q0 44 3 37Z", 0xe6a800); c.shape("M20 6Q24 0 28 6L45 34Q48 41 41 41H7Q0 41 3 34Z", 0xffc800)
            c.line("M24 15V26", 0x7a4a00, 5.5); c.dot(24, 34, 3.2, 0x7a4a00)
        // The marks on the cards of the AI's answers, each in its card's colour.
        case .noteKey:
            c.line("M24 24L40 40M34 34L39 29", 0x58a700, 6); c.line("M24 23L40 38.5M34 32.5L39 27.5", 0x58cc02, 5.5)
            c.dot(16, 17.5, 12.5, 0x58a700); c.dot(16, 15.5, 12.5, 0x58cc02); c.dot(14.5, 14, 4.8, 0xffffff)
            c.line("M8 20Q10 24 14 24.5", 0xa5ed6e, 2.6)
        case .noteQuiz:
            c.shape("M11 8H37Q45 8 45 16V31Q45 39 37 39H26L15 47V39H11Q3 39 3 31V16Q3 8 11 8Z", 0x1899d6)
            c.shape("M11 4H37Q45 4 45 12V28Q45 36 37 36H26L15 44V36H11Q3 36 3 28V12Q3 4 11 4Z", 0x1cb0f6)
            c.line("M18.5 14Q19 9.5 24 9.5Q29.5 9.5 29.5 14.5Q29.5 17.5 26.5 19Q24 20.5 24 23", 0xffffff, 4.6); c.dot(24, 30, 2.8, 0xffffff)
        case .noteAlert:
            c.shape("M20 8Q24 2 28 8L45 37Q48 44 41 44H7Q0 44 3 37Z", 0xd33131); c.shape("M20 6Q24 0 28 6L45 34Q48 41 41 41H7Q0 41 3 34Z", 0xff4b4b)
            c.line("M24 15V26", 0xffffff, 5.5); c.dot(24, 34, 3.2, 0xffffff)
        case .noteTip:
            c.box(16, 34, 16, 12, 4, 0x7d8c96); c.box(16, 32, 16, 11, 4, 0xa9b6be); c.line("M17 38H31", 0x7d8c96, 2.4)
            c.shape("M24 4Q40 4 40 20Q40 27 33 32V37H15V32Q8 27 8 20Q8 4 24 4Z", 0xe07b00)
            c.shape("M24 2Q40 2 40 18Q40 25 33 30V34H15V30Q8 25 8 18Q8 2 24 2Z", 0xff9600)
            c.line("M19 22L24 26L29 22M24 26V33", 0xffe89a, 3); c.line("M14 17Q14.5 9.5 22 8", 0xffd08a, 3.4)
        case .noteBrain:
            c.oval(24, 27, 20, 17, 0xe07b00)
            for (x, y, r) in [(14, 18, 9), (25, 13, 9), (35, 19, 9), (12, 28, 9), (24, 25, 11), (36, 29, 8), (22, 34, 8)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0xffb84d) }
            c.line("M24 8V38M14 17Q20 18 18 24M12 30Q17 28 20 32M34 17Q29 19 31 24M36 31Q31 29 29 33", 0xe07b00, 2.6)
        case .noteLantern:
            c.line("M24 2V8", 0xe6a800, 3); c.line("M24 38V46M19.5 39V43M28.5 39V43", 0xffc800, 2.8)
            c.shape("M15 10H33Q46 13 46 24Q46 35 33 38H15Q2 35 2 24Q2 13 15 10Z", 0x1899d6)
            c.shape("M15 9H33Q46 12 46 22Q46 32 33 35H15Q2 32 2 22Q2 12 15 9Z", 0x1cb0f6)
            c.line("M17 11Q8 22 17 33M31 11Q40 22 31 33M24 11V33", 0x84d8ff, 2.8)
            c.box(14, 6, 20, 6, 2.5, 0xffc800); c.box(14, 32, 20, 6, 2.5, 0xffc800)
        case .noteMask:
            c.shape("M5 9Q24 15 43 9V24Q43 40 24 46Q5 40 5 24Z", 0x1899d6); c.shape("M5 6Q24 12 43 6V21Q43 37 24 43Q5 37 5 21Z", 0x1cb0f6)
            c.line("M12 20Q16 15.5 20 20M28 20Q32 15.5 36 20", 0xffffff, 3.4); c.shape("M13 26Q24 30 35 26Q33 37 24 37Q15 37 13 26Z", 0xffffff)
            c.dot(10.5, 26, 2.4, 0x84d8ff); c.dot(37.5, 26, 2.4, 0x84d8ff)
        case .noteSparkle:
            c.fill(Icon.sparkle(21, 28, 19), with: .color(Color(hex: 0x1899d6))); c.fill(Icon.sparkle(21, 26, 19), with: .color(Color(hex: 0x1cb0f6)))
            c.fill(Icon.sparkle(18, 22, 6), with: .color(Color(hex: 0xb9e8ff))); c.fill(Icon.sparkle(39, 10, 8), with: .color(Color(hex: 0x84d8ff)))
        case .noteRight:
            c.dot(24, 26, 19, 0x58a700); c.dot(24, 23.5, 19, 0x58cc02); c.line("M15.5 24.5L21.5 30.5L33 17.5", 0xffffff, 6)
        case .noteWrong:
            c.dot(24, 26, 19, 0xd33131); c.dot(24, 23.5, 19, 0xff4b4b); c.line("M17 16.5L31 30.5M31 16.5L17 30.5", 0xffffff, 6)
        }
    }

    /// A four-point sparkle with curved sides, `r` from its middle to a tip.
    /// A tilted eraser at the bottom right, its pink tip on what it wipes away, rubbing a little.
    private static func eraser(_ c: GraphicsContext, _ w: Double) {
        var e = c.about(32, 31, turn: -45)
        e.translateBy(x: 0, y: 1.5 * w)
        e.box(17, 25, 30, 16, 5, 0x1899d6); e.box(17, 23, 30, 15, 5, 0x1cb0f6)
        e.shape("M28 25V41H22Q17 41 17 36V30Z", 0xd45fa8); e.shape("M28 23V38H22Q17 38 17 33V28Q17 23 22 23Z", 0xff86d0)
        e.line("M33 27.5H42", 0x84d8ff, 3)
    }
    static func sparkle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        var p = Path(), k = r * 0.16
        p.move(to: CGPoint(x: x, y: y - r))
        p.addQuadCurve(to: CGPoint(x: x + r, y: y), control: CGPoint(x: x + k, y: y - k))
        p.addQuadCurve(to: CGPoint(x: x, y: y + r), control: CGPoint(x: x + k, y: y + k))
        p.addQuadCurve(to: CGPoint(x: x - r, y: y), control: CGPoint(x: x - k, y: y + k))
        p.addQuadCurve(to: CGPoint(x: x, y: y - r), control: CGPoint(x: x - k, y: y - k))
        return p
    }

    /// A plump five-point star.
    /// A five-pointed star with gently rounded tips: slimmer than `starPath`, for the bookmark and the trophy.
    static func softStar(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        var p = Path()
        for i in 0..<10 {
            let a = Double(i) * .pi / 5 - .pi / 2, k = i.isMultiple(of: 2) ? r : r * 0.5
            let q = CGPoint(x: x + k * cos(a), y: y + k * sin(a))
            i == 0 ? p.move(to: q) : p.addLine(to: q)
        }
        p.closeSubpath()
        return p.union(p.strokedPath(StrokeStyle(lineWidth: r * 0.36, lineJoin: .round)))
    }

    static func starPath(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        var p = Path()
        for i in 0..<10 {
            let a = Double(i) * .pi / 5 - .pi / 2, k = i.isMultiple(of: 2) ? r * 0.86 : r * 0.5
            let q = CGPoint(x: x + k * cos(a), y: y + k * sin(a))
            i == 0 ? p.move(to: q) : p.addLine(to: q)
        }
        p.closeSubpath()
        return p.union(p.strokedPath(StrokeStyle(lineWidth: r * 0.26, lineJoin: .round)))
    }
}

/// Small drawings kept as pictures. A Canvas is a GPU layer of its own, set up each time it comes on screen: a page
/// with a dozen of them dropped frames as it opened.
@MainActor enum Drawn {
    private static var kept: [String: UIImage] = [:]
    static func image(_ key: String, size: CGFloat, template: Bool = false, draw: @escaping (GraphicsContext, CGSize) -> Void) -> Image {
        let id = "\(key) \(size)"
        let picture = kept[id] ?? {
            let r = ImageRenderer(content: Canvas { c, s in draw(c, s) }.frame(width: size, height: size))
            r.scale = 3
            let i = (r.uiImage ?? UIImage()).withRenderingMode(template ? .alwaysTemplate : .alwaysOriginal)
            kept[id] = i
            return i
        }()
        return Image(uiImage: picture).renderingMode(template ? .template : .original)
    }
}

/// An icon standing still. `Moving` plays those that move.
struct IconView: View {
    let icon: Icon
    var size: CGFloat = 28
    var body: some View {
        Drawn.image(icon.rawValue, size: size) { c, s in var c = c; c.scaleBy(x: s.width / 48, y: s.height / 48); icon.draw(c) }
            // On a tinted Home Screen a widget's picture turns into one flat blob; desaturated, it keeps its parts.
            .widgetAccentedRenderingMode(.desaturated)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
