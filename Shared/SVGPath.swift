import SwiftUI

/// Parses the small SVG path subset the art uses (absolute and relative M L H V Q C A-free Z),
/// for the Baobao drawing and hanzi-writer stroke outlines.
enum SVGPath {
    private final class Kept { let path: Path; init(_ path: Path) { self.path = path } }
    private static let kept = { let c = NSCache<NSString, Kept>(); c.countLimit = 400; return c }()

    /// `parse`, once: for art that is drawn again every frame.
    static func cached(_ d: String) -> Path {
        if let hit = kept.object(forKey: d as NSString) { return hit.path }
        let path = parse(d)
        kept.setObject(Kept(path), forKey: d as NSString)
        return path
    }

    static func parse(_ d: String) -> Path {
        var path = Path()
        var tokens: [String] = []
        var number = ""
        let flush = { if !number.isEmpty { tokens.append(number); number = "" } }
        for ch in d {
            if ch.isLetter && ch != "e" { flush(); tokens.append(String(ch)) }
            else if ch == " " || ch == "," { flush() }
            else if ch == "-" && !number.isEmpty && !number.hasSuffix("e") { flush(); number = "-" }
            else if ch == "." && number.contains(".") { flush(); number = "." }
            else { number.append(ch) }
        }
        flush()

        var i = 0, cmd = "M"
        var current = CGPoint.zero, start = CGPoint.zero
        func num() -> CGFloat { defer { i += 1 }; return CGFloat(Double(tokens[i]) ?? 0) }
        func point(_ relative: Bool) -> CGPoint { let x = num(), y = num(); return relative ? CGPoint(x: current.x + x, y: current.y + y) : CGPoint(x: x, y: y) }
        while i < tokens.count {
            if let c = tokens[i].first, c.isLetter { cmd = tokens[i]; i += 1 }
            let rel = cmd == cmd.lowercased()
            switch cmd.uppercased() {
            case "M": current = point(rel); start = current; path.move(to: current); cmd = rel ? "l" : "L"
            case "L": current = point(rel); path.addLine(to: current)
            case "H": let x = num(); current.x = rel ? current.x + x : x; path.addLine(to: current)
            case "V": let y = num(); current.y = rel ? current.y + y : y; path.addLine(to: current)
            case "Q": let c = point(rel), p = point(rel); path.addQuadCurve(to: p, control: c); current = p
            case "C": let c1 = point(rel), c2 = point(rel), p = point(rel); path.addCurve(to: p, control1: c1, control2: c2); current = p
            case "Z": path.closeSubpath(); current = start
            default: i += 1 // unsupported command: skip its number rather than loop forever
            }
            if i < tokens.count, cmd.uppercased() == "Z", !(tokens[i].first?.isLetter ?? false) { i += 1 }
        }
        return path
    }
}

/// A fixed SVG drawing scaled into whatever frame SwiftUI gives it.
struct SVGShape: Shape {
    let path: Path
    let box: CGFloat
    init(_ d: String, box: CGFloat) { path = SVGPath.parse(d); self.box = box }
    func path(in rect: CGRect) -> Path {
        let s = min(rect.width, rect.height) / box
        return path.applying(CGAffineTransform(scaleX: s, y: s).concatenating(CGAffineTransform(translationX: rect.midX - box * s / 2, y: rect.midY - box * s / 2)))
    }
}
