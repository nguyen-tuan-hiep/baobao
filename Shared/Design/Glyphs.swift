import SwiftUI
import WidgetKit

/// The app's one-colour marks, in place of SF Symbols: chunky, round-ended, on a 48-point grid. They take the colour of the
/// text around them, for inside buttons and tiles, where a many-coloured `Icon` would clash.
struct Glyph: View {
    let name: String
    @ScaledMetric private var side: CGFloat
    init(_ name: String, size: CGFloat = 18) { self.name = name; _side = ScaledMetric(wrappedValue: size) }
    var body: some View {
        Self.image(name, size: side.rounded()).frame(width: side, height: side).accessibilityHidden(true)
    }

    /// As a bare picture, for menus, which take nothing else. Without a `color` it takes the text's.
    @MainActor static func image(_ name: String, size: CGFloat, color: UInt32? = nil) -> Image {
        Drawn.image("glyph-\(name)\(color ?? 0)", size: size, template: color == nil) { c, s in
            // Its own layer, so the cuts go through the mark and not through what is under it.
            c.drawLayer { l in
                l.scaleBy(x: s.width / 48, y: s.height / 48)
                for p in all[name] ?? [] { p.paint(l, color ?? 0) }
            }
        }
    }

    enum Part {
        case fill(String), line(String, CGFloat = 6), dot(CGFloat, CGFloat, CGFloat), box(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat), star
        /// Taken out of what is drawn so far.
        case cut(String), cutLine(String, CGFloat = 3), cutDot(CGFloat, CGFloat, CGFloat), cutBox(CGFloat, CGFloat, CGFloat, CGFloat, CGFloat)

        func paint(_ c: GraphicsContext, _ hex: UInt32) {
            var out = c; out.blendMode = .destinationOut
            switch self {
            // The thin line rounds the corners.
            case .fill(let d): c.shape(d, hex); c.line(d, hex, 2)
            case .line(let d, let w): c.line(d, hex, w)
            case .dot(let x, let y, let r): c.dot(x, y, r, hex)
            case .box(let x, let y, let w, let h, let r): c.box(x, y, w, h, r, hex)
            case .star: c.fill(Icon.starPath(24, 25, 21), with: .color(Color(hex: hex)))
            case .cut(let d): out.shape(d, 0)
            case .cutLine(let d, let w): out.line(d, 0, w)
            case .cutDot(let x, let y, let r): out.dot(x, y, r, 0)
            case .cutBox(let x, let y, let w, let h, let r): out.box(x, y, w, h, r, 0)
            }
        }
    }

    static let all: [String: [Part]] = controls.merging(collections) { a, _ in a }

    private static let controls: [String: [Part]] = [
        "arrow": [.line("M9 24H38M25 11L38 24L25 37", 8)],
        "chevron": [.line("M18 10L32 24L18 38", 8)],
        "chevronDown": [.line("M10 17L24 31L38 17", 8)],
        "tick": [.line("M8 25L19 36L40 13", 9)],
        "cross": [.line("M11 11L37 37M37 11L11 37", 9)],
        "plus": [.line("M24 8V40M8 24H40", 9)],
        "minus": [.line("M8 24H40", 9)],
        "clear": [.dot(24, 24, 21), .cutLine("M17 17L31 31M31 17L17 31", 5.5)],
        "play": [.fill("M12 11Q12 4 18 7L40 20Q44 24 40 28L18 41Q12 44 12 37Z")],
        "eye": [.fill("M3 24Q24 2 45 24Q24 46 3 24Z"), .cutDot(24, 24, 10), .dot(24, 24, 5.5)],
        // The lessons' winding path: right along one row, round, and back along the next, with stops on it.
        "path": [.line("M10 11H34Q41 11 41 18Q41 25 34 25H14Q7 25 7 32Q7 39 14 39H38", 4.5), .dot(10, 11, 6), .dot(26, 25, 6), .dot(38, 39, 6)],
        "steps": [.fill("M4 42V32Q4 30 6 30H16V20Q16 18 18 18H28V8Q28 6 30 6H42Q44 6 44 8V40Q44 42 42 42Z")],
        "shuffle": [.line("M5 14H11Q17 14 22 24Q27 34 33 34H37M5 34H11Q15 34 18 30M26 18Q29 14 33 14H37", 5.5), .fill("M35 6L46 14L35 22Z"), .fill("M35 26L46 34L35 42Z")],
        "undo": [.line("M14 16H28Q41 16 41 28Q41 40 28 40H17", 7.5), .fill("M18 4V28L3 16Z")],
        "stack": [.box(6, 19, 36, 25, 7), .line("M12 12.5H36", 5), .line("M17 5H31", 4.5)],
        "keyboard": keys(8),
        "slash": [.dot(24, 24, 20), .cutDot(24, 24, 15), .line("M12 36L36 12", 5)],
        "sparkle": [.fill("M24 3Q27 21 45 24Q27 27 24 45Q21 27 3 24Q21 21 24 3Z")],
        "trash": [.line("M18 8H30", 5), .box(5, 10, 38, 7, 3.5), .fill("M10 20H38L36 41Q36 44 32 44H16Q12 44 12 41Z"), .cutLine("M19 26V37M29 26V37", 3.5)],
        "wen": [.line("M8 15H40M24 6V14M14 16Q20 34 39 41M34 16Q28 34 9 41", 5.5)],
        "lines": [.line("M9 12H39M9 24H39M9 36H27", 6.5)],
        // A lesson's word filter: a card to learn has the dashed circle of the word cards, a learned one their tick.
        "allWords": [.fill("M7.1 14.9L19.9 12.2Q26.4 10.8 27.7 17.2L31.3 34.1Q32.7 40.5 26.2 41.8L13.4 44.6Q7.0 45.9 5.6 39.5L2.1 22.7Q0.7 16.2 7.1 14.9Z"), .cut("M27.8 9.6L42.2 12.6Q50.2 14.4 48.5 22.4L44.6 40.8Q42.9 48.8 34.9 47.1L20.4 44.1Q12.4 42.4 14.1 34.3L18.0 15.9Q19.8 7.9 27.8 9.6Z"), .fill("M28.1 12.2L40.9 14.9Q47.3 16.2 45.9 22.7L42.4 39.5Q41.0 45.9 34.6 44.6L21.8 41.8Q15.3 40.5 16.7 34.1L20.3 17.2Q21.6 10.8 28.1 12.2Z"), .cutLine("M23.5 24L28 29.5L36.5 21.5", 4)],
        "toLearn": [.box(7, 3, 34, 42, 8), .cutLine("M21.8 14.8Q24.0 14.2 26.2 14.8M29.5 16.4Q31.2 17.7 32.2 19.7M33.0 23.3Q33.0 25.6 32.0 27.5M29.7 30.4Q28.0 31.9 25.8 32.3M22.2 32.3Q20.0 31.9 18.3 30.4M16.0 27.5Q15.0 25.6 15.0 23.3M15.8 19.7Q16.8 17.7 18.5 16.4", 3)],
        "learned": [.box(7, 3, 34, 42, 8), .cutLine("M15.5 24.5L21.5 30.5L32.5 18", 5)],
    ]

    private static func keys(_ y: CGFloat) -> [Part] {
        [.box(3, y, 42, 31, 7)] + [12, 20, 28, 36].flatMap { x in [.cutDot(x, y + 9, 2.2), .cutDot(x, y + 16, 2.2)] } + [.cutLine("M16 \(y + 23)H32", 4)]
    }

    /// The marks a collection can take, under the names they are stored and synced by (see WordList.icons).
    private static let collections: [String: [Part]] = [
        "folder": [.fill("M4 14Q4 9 9 9H17Q20 9 22 12L23 14H39Q44 14 44 19V35Q44 40 39 40H9Q4 40 4 35Z"), .cutLine("M4 21H44")],
        "star": [.star],
        "heart": [.fill("M24 42Q4 29 4 17Q4 7 14 7Q21 7 24 13Q27 7 34 7Q44 7 44 17Q44 29 24 42Z")],
        "bookmark": [.fill("M10 9Q10 4 15 4H33Q38 4 38 9V43L24 34L10 43Z")],
        "flag": [.line("M10 6V43", 5.5), .fill("M13 7Q21 3 28 7Q35 11 43 7V27Q35 31 28 27Q21 23 13 27Z")],
        "bolt": [.fill("M28 4L9 27H21L18 44L39 19H26Z")],
        "flame": [.fill("M24 44C14.5 44 7.5 38.6 7.5 30C7.5 25 9.6 22.6 10.4 18.6C13 19.6 14.4 21.6 16.4 20.6C20 18.6 18.6 10.6 23.4 5C26 9.4 30.4 12.6 32 17.6C32.7 19.8 34.6 18.4 35.4 15C38.4 18.6 40.5 24 40.5 30C40.5 38.6 33.5 44 24 44Z"), .cut("M24 41C18.8 41 15.4 38.3 15.4 34.2C15.4 30 20.5 29 23 24C25.2 28.2 32.5 29.5 32.5 34.2C32.5 38.3 29.2 41 24 41Z")],
        "sparkles": [.fill("M19 11Q21 25 35 28Q21 31 19 45Q17 31 3 28Q17 25 19 11Z"), .fill("M37 3Q38 10 45 11.5Q38 13 37 20Q36 13 29 11.5Q36 10 37 3Z")],
        "lightbulb": [.fill("M24 4Q39 4 39 18Q39 25 33 29L32 33H16L15 29Q9 25 9 18Q9 4 24 4Z"), .box(16, 36, 16, 4, 2), .box(19, 42, 10, 4, 2), .cutLine("M18 18L24 23L30 18M24 23V31")],
        "brain.head.profile": [.dot(15, 17, 9), .dot(25, 12, 9), .dot(35, 18, 9), .dot(12, 28, 9), .dot(24, 25, 11), .dot(36, 29, 8.5), .dot(21, 35, 8), .cutLine("M24 10V36M14 18Q20 18 19 25M35 18Q29 19 30 25M13 30Q17 28 19 32")],
        "book": [.fill("M4 11Q14 7 22.5 12V41Q14 36 4 39Z"), .fill("M44 11Q34 7 25.5 12V41Q34 36 44 39Z")],
        "books.vertical": [.box(4, 7, 11, 36, 3), .box(17, 7, 11, 36, 3), .fill("M31 12L39 10L46 39L38 41Z"), .cutLine("M4 15H28M4 35H28")],
        "character.book.closed": [.fill("M9 10Q9 4 15 4H39V44H14Q9 44 9 39Z"), .cutLine("M13 38.5H40"), .cutLine("M16 14H34M25 9V13M19 15Q22 27 33 31M31 15Q28 27 17 31")],
        "graduationcap": [.fill("M24 8L46 19L24 30L2 19Z"), .fill("M12 29L24 35L36 29V36Q32 41 24 41Q16 41 12 36Z"), .line("M43 21V34", 4)],
        "pencil": [.fill("M33 5Q36 2 39 5L43 9Q46 12 43 15L17 41L5 43L7 31Z"), .cutLine("M28 10L38 20")],
        "text.bubble": [.fill("M10 6H38Q45 6 45 13V29Q45 36 38 36H24L13 44V36H10Q3 36 3 29V13Q3 6 10 6Z"), .cutLine("M13 16H35M13 25H27", 4)],
        "person": [.dot(24, 13, 10), .fill("M6 43Q6 27 24 27Q42 27 42 43Z")],
        "person.2": [.dot(17, 15, 8.5), .fill("M3 42Q3 28 17 28Q31 28 31 42Z"), .dot(35, 17, 6.5), .fill("M36 42Q36 33 31 28Q45 26 45 42Z")],
        "face.smiling": [.dot(24, 24, 21), .cutDot(17, 19, 3), .cutDot(31, 19, 3), .cutLine("M14 28Q24 39 34 28", 4)],
        "hand.thumbsup": [.box(4, 21, 9, 23, 3), .fill("M17 22L23 6Q29 4 29 11V18H39Q44 18 43 23L40 38Q39 43 34 43H21Q17 43 17 38Z")],
        "house": [.fill("M24 5L44 23Q45 26 42 26H40V39Q40 43 36 43H12Q8 43 8 39V26H6Q3 26 4 23Z"), .cut("M19 44V33Q19 28 24 28Q29 28 29 33V44Z")],
        "building.2": [.box(4, 5, 23, 39, 4), .box(30, 18, 15, 26, 4), .cutBox(9, 11, 5, 5, 1), .cutBox(17, 11, 5, 5, 1), .cutBox(9, 20, 5, 5, 1), .cutBox(17, 20, 5, 5, 1), .cutBox(9, 29, 5, 5, 1), .cutBox(17, 29, 5, 5, 1), .cutBox(35, 24, 5, 5, 1), .cutBox(35, 33, 5, 5, 1)],
        "briefcase": [.box(3, 14, 42, 29, 6), .line("M16 14V10Q16 6 20 6H28Q32 6 32 10V14", 4.5), .cutLine("M3 28H20M28 28H45"), .cutBox(21, 25, 6, 7, 2)],
        "clock": [.dot(24, 24, 21), .cutLine("M24 11V24L32 30", 4.5)],
        "calendar": [.box(5, 8, 38, 36, 7), .line("M15 5V12M33 5V12", 5), .cutLine("M5 19H43"), .cutDot(15, 27, 2.6), .cutDot(24, 27, 2.6), .cutDot(33, 27, 2.6), .cutDot(15, 36, 2.6), .cutDot(24, 36, 2.6)],
        "phone": [.fill("M12 5Q16 3 18 8L20 14Q21 17 18 19L16 21Q20 29 27 32L29 30Q31 27 34 28L40 30Q45 32 43 36L41 40Q39 44 33 43Q8 38 5 15Q4 9 8 7Z")],
        "envelope": [.box(3, 8, 42, 32, 7), .cutLine("M6 14L24 28L42 14", 4)],
        "map": [.fill("M4 12L16 6L32 12L44 6V36L32 42L16 36L4 42Z"), .cutLine("M16 7V35M32 13V41")],
        "globe.asia.australia": [.dot(24, 24, 21), .cutLine("M3 24H45M24 3Q10 24 24 45M24 3Q38 24 24 45")],
        "airplane": [.fill("M24 3Q28 3 28 9V18L44 30V34L28 29V38L33 42V45L24 43L15 45V42L20 38V29L4 34V30L20 18V9Q20 3 24 3Z")],
        "car": [.fill("M10 13Q12 8 16 8H32Q36 8 38 13L41 20Q45 22 45 27V36H3V27Q3 22 7 20Z"), .box(6, 33, 9, 11, 3), .box(33, 33, 9, 11, 3), .cut("M12 19L15 13H33L36 19Z"), .cutDot(11, 28, 3), .cutDot(37, 28, 3)],
        "tram": [.line("M17 4.5H31M24 5V10", 4), .box(9, 9, 30, 29, 8), .line("M16 37L11 44M32 37L37 44", 4.5), .cutBox(14, 15, 20, 10, 2.5), .cutDot(17, 31, 2.6), .cutDot(31, 31, 2.6)],
        "bicycle": [.dot(11, 32, 10), .cutDot(11, 32, 6), .dot(37, 32, 10), .cutDot(37, 32, 6), .line("M11 32L18 18H32L37 32M18 18L24 32H11M24 32L32 18L30 11H35M14 13H21", 4)],
        "figure.run": [.dot(31, 8, 5.5), .line("M12 20L21 14L28 18L23 28L32 34L30 44M22 29L17 37H7M29 19L33 25L41 23", 5.5)],
        "dumbbell": [.line("M14 24H34", 6), .box(8, 10, 9, 28, 3.5), .box(31, 10, 9, 28, 3.5), .box(1, 16, 6, 16, 2.5), .box(41, 16, 6, 16, 2.5)],
        "sportscourt": [.box(3, 8, 42, 32, 6), .cutLine("M24 8V40M3 17H11V31H3M45 17H37V31H45M24 18Q30 18 30 24Q30 30 24 30Q18 30 18 24Q18 18 24 18")],
        "fork.knife": [.line("M9 5V15Q9 21 15 21Q21 21 21 15V5M15 5V43", 4.5), .fill("M31 27V5Q41 8 41 27H37V42Q37 44 34 44Q31 44 31 42Z")],
        "cup.and.saucer": [.fill("M7 10H36V24Q36 34 26 34H17Q7 34 7 24Z"), .line("M36 14H38Q44 14 44 20Q44 26 35 26", 4), .line("M7 41.5H37", 5)],
        "birthday.cake": [.line("M14 24V15M24 24V15M34 24V15", 5), .dot(14, 8, 3), .dot(24, 8, 3), .dot(34, 8, 3), .box(5, 22, 38, 22, 6), .cutLine("M5 31Q11 37 17 31Q24 37 31 31Q37 37 43 31")],
        "carrot": [.fill("M31 15Q38 22 30 28L9 43Q4 45 5 40L19 19Q25 9 31 15Z"), .line("M34 14L43 7M33 12L33 4M36 16L45 17", 4.5), .cutLine("M14 27L20 33M22 17L28 23")],
        "fish": [.fill("M3 24Q14 9 28 13Q34 15 38 21L45 14V34L38 27Q34 33 28 35Q14 39 3 24Z"), .cutDot(14, 21, 3)],
        "leaf": [.fill("M9 37Q2 12 42 6Q46 44 14 40Z"), .line("M5 45L13 37", 4.5), .cutLine("M13 37L31 18")],
        "tree": [.dot(24, 14, 11), .dot(14, 24, 10), .dot(34, 24, 10), .box(20, 28, 8, 17, 3)],
        "mountain.2": [.fill("M3 40L18 12Q20 9 22 12L37 40Z"), .fill("M31 23L33 19Q35 16 37 19L46 40H41Z"), .cutLine("M12 24L17 28L20 24L24 28L28 24")],
        "sun.max": [.dot(24, 24, 11), .line("M24 4V5M24 43V44M4 24H5M43 24H44M10 10L11 11M37 37L38 38M38 10L37 11M11 37L10 38", 6)],
        "moon": [.fill("M29 5Q14 4 8 18Q3 34 17 42Q32 47 42 33Q24 35 21 21Q20 11 29 5Z")],
        "cloud.sun": [.dot(32, 16, 8.5), .line("M32 2V3M45 16H46M42 6L41 7M22 6L23 7", 4), .cutLine("M14 42Q4 42 4 33Q4 25 12 25Q14 17 23 17Q32 17 34 25Q42 26 42 33Q42 42 33 42Z", 7), .cut("M14 42Q4 42 4 33Q4 25 12 25Q14 17 23 17Q32 17 34 25Q42 26 42 33Q42 42 33 42Z"), .fill("M14 42Q4 42 4 33Q4 25 12 25Q14 17 23 17Q32 17 34 25Q42 26 42 33Q42 42 33 42Z")],
        "snowflake": [.line("M24 4V44M7 14L41 34M41 14L7 34M18 6L24 12L30 6M18 42L24 36L30 42M5 22L13 18L12 9M43 26L35 30L36 39M43 22L35 18L36 9M5 26L13 30L12 39", 4)],
        "drop": [.fill("M24 4Q40 21 40 30Q40 44 24 44Q8 44 8 30Q8 21 24 4Z"), .cutLine("M15 31Q16 37 22 38", 3.5)],
        "pawprint": [.fill("M24 24Q33 24 36 34Q38 42 30 42Q27 40 24 40Q21 40 18 42Q10 42 12 34Q15 24 24 24Z"), .dot(8, 22, 5), .dot(17, 11, 5.5), .dot(31, 11, 5.5), .dot(40, 22, 5)],
        "cart": [.line("M3 7H9L15 33H38", 5), .fill("M12 13H44L40 27H15Z"), .dot(18, 41, 4), .dot(35, 41, 4)],
        "bag": [.fill("M8 15H40L43 40Q43 44 39 44H9Q5 44 5 40Z"), .line("M16 16Q16 5 24 5Q32 5 32 16", 4.5), .cutDot(16, 21, 2.5), .cutDot(32, 21, 2.5)],
        "gift": [.box(4, 13, 40, 11, 3), .fill("M8 27H40V40Q40 44 36 44H12Q8 44 8 40Z"), .line("M24 13Q14 13 14 8Q14 3 19 5Q23 7 24 13Q25 7 29 5Q34 3 34 8Q34 13 24 13", 4), .cutLine("M24 15V45", 4)],
        "creditcard": [.box(3, 8, 42, 32, 7), .cutLine("M3 19H45", 5.5), .cutLine("M11 31H20", 4)],
        "dollarsign.circle": [.dot(24, 24, 21), .cutLine("M31 17Q29 14 24 14Q17 14 17 19Q17 23 24 24Q31 25 31 30Q31 35 24 35Q18 35 16 31M24 9V39", 4)],
        "tshirt": [.fill("M16 6Q24 14 32 6L45 14L40 25L35 22V42H13V22L8 25L3 14Z")],
        "stethoscope": [.line("M8 6V17Q8 27 17 27Q26 27 26 17V6M17 27V33Q17 43 27 43Q38 43 38 32V28", 5), .dot(38, 21, 7.5), .cutDot(38, 21, 3)],
        "pills": [.line("M15 33L33 15", 19), .cutLine("M17 17L31 31", 3.5)],
        "music.note": [.line("M18 36V11L39 6V31", 5.5), .line("M18 14L39 9", 7), .dot(13, 37, 7), .dot(34, 32, 7)],
        "headphones": [.line("M8 30V24Q8 7 24 7Q40 7 40 24V30", 5.5), .box(4, 25, 11, 19, 4.5), .box(33, 25, 11, 19, 4.5)],
        "film": [.box(3, 8, 42, 32, 6), .cutBox(8, 13, 4.5, 5, 1), .cutBox(8, 21.5, 4.5, 5, 1), .cutBox(8, 30, 4.5, 5, 1), .cutBox(35.5, 13, 4.5, 5, 1), .cutBox(35.5, 21.5, 4.5, 5, 1), .cutBox(35.5, 30, 4.5, 5, 1), .cutLine("M17 24H31")],
        "tv": [.box(3, 7, 42, 29, 7), .line("M16 42H32", 5), .cutBox(9, 13, 30, 17, 3)],
        "camera": [.fill("M8 13H14L17 8H31L34 13H40Q45 13 45 18V36Q45 41 40 41H8Q3 41 3 36V18Q3 13 8 13Z"), .cutDot(24, 26, 9.5), .dot(24, 26, 5.5)],
        "paintpalette": [.fill("M24 5Q44 6 44 23Q44 32 36 31Q29 30 30 36Q31 43 24 43Q4 42 4 24Q4 6 24 5Z"), .cutDot(14, 17, 3.2), .cutDot(25, 13, 3.2), .cutDot(35, 19, 3.2), .cutDot(12, 28, 3.2)],
        "gamecontroller": [.fill("M14 11H34Q41 11 43 23L45 34Q46 41 40 40Q37 39 33 32H15Q11 39 8 40Q2 41 3 34L5 23Q7 11 14 11Z"), .cutLine("M16 16V26M11 21H21", 3.6), .cutDot(30, 24, 2.6), .cutDot(36, 18, 2.6)],
        "puzzlepiece": [.fill("M5 14H16Q13 4 22 4Q31 4 28 14H38V24Q45 21 45 30Q45 39 38 36V44H5V35Q14 37 14 29.500Q14 22 5 24Z")],
    ]
}

extension Label where Title == Text, Icon == Glyph {
    init(_ title: String, glyph: String, size: CGFloat = 18) { self.init { Text(title) } icon: { Glyph(glyph, size: size) } }
}
extension Label where Title == Text, Icon == Image {
    /// For menus, which show only bare pictures.
    @MainActor init(_ title: String, menuGlyph: String, color: UInt32? = nil) { self.init { Text(title) } icon: { Glyph.image(menuGlyph, size: 20, color: color) } }
}
