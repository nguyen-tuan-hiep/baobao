import SwiftUI
import CoreImage
import CoreText

// MARK: - Surfaces

/// .glass-card: the paper every list and panel sits on.
struct GlassCard: ViewModifier {
    var radius: CGFloat = 28
    func body(content: Content) -> some View {
        content.background {
            RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Ink.card)
                .overlay { RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Ink.cardEdge, lineWidth: 1) }
                .shadow(color: Ink.cardShadow, radius: 2, y: 1)
        }
    }
}

/// .glow-tiles: the tint washed into the card, a pastel sun rising from one corner under a grid of small glass squares.
struct GlowArt: View {
    let tint: UInt32
    /// Sun centre and radii as fractions of the tile (CSS: 85% 150% at 96% 125%).
    var center = CGPoint(x: 0.96, y: 1.25)
    var radii = CGSize(width: 0.85, height: 1.5)
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Canvas { ctx, size in
            let dark = scheme == .dark
            let t = UIColor(hex: tint)
            let base = (dark ? UIColor(hex: 0x1c1c1e) : .white).mixed(with: t, dark ? 0.14 : 0.22)
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(uiColor: base)))
            let core = Color(uiColor: t.mixed(with: .white, 0.45)), deep = Color(uiColor: t.shifted(saturation: 1.45, brightness: 0.92))
            let cx = center.x * size.width, cy = center.y * size.height, rx = radii.width * size.width, ry = radii.height * size.height
            var sun = ctx
            sun.translateBy(x: cx, y: cy); sun.scaleBy(x: rx, y: ry)
            sun.fill(Path(ellipseIn: CGRect(x: -1, y: -1, width: 2, height: 2)), with: .radialGradient(
                Gradient(stops: [.init(color: core, location: 0), .init(color: Color(uiColor: t), location: 0.3),
                                 .init(color: deep, location: 0.5), .init(color: deep.opacity(0), location: 0.76)]),
                center: .zero, startRadius: 0, endRadius: 1))
            // The glass grid, anchored to the bottom-right corner and fading out with the sun.
            let cell: CGFloat = 22
            var y = size.height - cell
            while y > -cell {
                var x = size.width - cell
                while x > -cell {
                    let dx = (x + cell / 2 - cx) / rx, dy = (y + cell / 2 - cy) / ry
                    let m = max(0, min(1, (0.7 - (dx * dx + dy * dy).squareRoot()) / 0.4))
                    if m > 0.02 {
                        let r = Path(roundedRect: CGRect(x: x + 1.5, y: y + 1.5, width: 19, height: 19), cornerRadius: 6)
                        ctx.fill(r, with: .color(.white.opacity(0.22 * m)))
                        ctx.stroke(r, with: .color(.white.opacity(0.45 * m)), lineWidth: 0.6)
                    }
                    x -= cell
                }
                y -= cell
            }
        }
        .drawingGroup()
    }
}

struct GlowTile: ViewModifier {
    let tint: UInt32
    var radius: CGFloat = 28
    var center = CGPoint(x: 0.96, y: 1.25)
    var radii = CGSize(width: 0.85, height: 1.5)
    func body(content: Content) -> some View {
        content.background {
            GlowArt(tint: tint, center: center, radii: radii)
                .clipShape(.rect(cornerRadius: radius, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Ink.cardEdge, lineWidth: 1) }
                .shadow(color: Ink.cardShadow, radius: 2, y: 1)
        }
    }
}

/// A painted card: the illustration fills it, its scene on the right and calm sky on the left for the text.
/// The text keeps its day ink on the bright art in both modes; at night the art dims a little instead.
struct ArtTile: ViewModifier {
    let art: String
    var radius: CGFloat = 28

    /// The painting blurred once, small, and kept: a live 24pt blur of the full image redrew on every scrolled frame.
    @MainActor private static var blurCache: [String: UIImage] = [:]
    @MainActor static func blurred(_ art: String) -> UIImage {
        if let hit = blurCache[art] { return hit }
        guard let source = UIImage(named: art) else { return UIImage() }
        // 96px wide with a 6px blur matches a 24pt blur on a ~380pt-wide card.
        let w: CGFloat = 96, size = CGSize(width: w, height: (w * source.size.height / source.size.width).rounded())
        let small = UIGraphicsImageRenderer(size: size, format: { let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { _ in
            source.draw(in: CGRect(origin: .zero, size: size))
        }
        var out = small
        if let ci = CIImage(image: small) {
            let blur = ci.clampedToExtent().applyingGaussianBlur(sigma: 6).cropped(to: ci.extent)
            if let cg = CIContext().createCGImage(blur, from: ci.extent) { out = UIImage(cgImage: cg) }
        }
        blurCache[art] = out
        return out
    }
    func body(content: Content) -> some View {
        content
            .environment(\.colorScheme, .light)
            .background {
                // The whole painting, pinned bottom right so its scene stays put however tall the card grows;
                // a blurred copy fills any sky left over.
                Color.clear
                    .overlay { Image(uiImage: Self.blurred(art)).resizable().scaledToFill() }
                    .overlay(alignment: .bottomTrailing) {
                        Image(art).resizable().scaledToFit()
                    }
                    .overlay(Ink.artDim)
                    .clipShape(.rect(cornerRadius: radius, style: .continuous))
                    .overlay { RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Ink.cardEdge, lineWidth: 1) }
                    .shadow(color: Ink.cardShadow, radius: 2, y: 1)
            }
    }
}

enum Glow {
    /// The tint's deep shade (--deep): progress fills and dots on a glow tile.
    static func deep(_ tint: UInt32) -> Color { Color(uiColor: UIColor(hex: tint).shifted(saturation: 1.6, brightness: 0.8)) }
    /// A bar's track on a glow tile (--tile-track).
    static func track(_ tint: UInt32) -> Color {
        let t = UIColor(hex: tint)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? t.withAlphaComponent(0.22) : t.mixed(with: .white, 0.45) })
    }
}

extension View {
    func glassCard(radius: CGFloat = 28) -> some View { modifier(GlassCard(radius: radius)) }
    func artTile(_ art: String, radius: CGFloat = 28) -> some View { modifier(ArtTile(art: art, radius: radius)) }
    func glowTile(_ tint: UInt32, radius: CGFloat = 28, center: CGPoint = CGPoint(x: 0.96, y: 1.25), radii: CGSize = CGSize(width: 0.85, height: 1.5)) -> some View {
        modifier(GlowTile(tint: tint, radius: radius, center: center, radii: radii))
    }
}

// MARK: - Controls

/// .ink-pill: the one strong action on a screen ("Continue →").
struct InkPillStyle: ButtonStyle {
    var full = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.bold))
            .padding(.horizontal, 22)
            .frame(maxWidth: full ? .infinity : nil, minHeight: 50)
            .foregroundStyle(Ink.pillFG)
            // The shadow under the capsule only: on the whole label it was one more offscreen pass a frame.
            .background { Capsule().fill(Ink.pillBG).shadow(color: .black.opacity(0.22), radius: 10, y: 6) }
            // A trackpad or mouse pointer (iPad) lifts the pill; touch never shows it.
            .hoverEffect(.lift)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// A quiet button on paper: card fill, label ink.
struct SoftStyle: ButtonStyle {
    var radius: CGFloat = 22
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .glassCard(radius: radius)
            .contentShape(.hoverEffect, .rect(cornerRadius: radius, style: .continuous))
            .hoverEffect(.highlight)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// Press feedback for tiles that are links.
struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .hoverEffect(.lift)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == InkPillStyle {
    static var inkPill: InkPillStyle { InkPillStyle() }
    static var inkPillFull: InkPillStyle { InkPillStyle(full: true) }
}
extension ButtonStyle where Self == PressStyle { static var press: PressStyle { PressStyle() } }

/// A raised, chunky button: a face sitting on a darker edge, which it presses down into.
struct Chunky<S: Shape>: ButtonStyle {
    var face: Color
    var edge: Color
    var shape: S
    var depth: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        let down = configuration.isPressed ? depth - 1 : 0
        configuration.label
            .background(shape.fill(face))
            .offset(y: down)
            .background(shape.fill(edge).offset(y: depth))
            .padding(.bottom, depth)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// The web Segmented control: a fill track with an ink pill that slides to the choice.
/// The system segmented control.
struct Segmented<T: Hashable>: View {
    let options: [(T, String)]
    @Binding var selection: T

    var body: some View {
        Picker("", selection: $selection.animation(.snappy)) {
            ForEach(options, id: \.0) { value, label in Text(label).tag(value) }
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// The eyebrow and large title every tab opens with.
struct PageHeader: View {
    let eyebrow: String
    let title: String
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(eyebrow).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
            Text(title).font(.display(34, .black, relativeTo: .largeTitle)).foregroundStyle(Ink.label).accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Asks before a destructive action with iOS's bottom action sheet (title, red action, separate Cancel).
/// SwiftUI's confirmationDialog shows as a popover beside its button on iOS 26.
@MainActor func confirmDestructive(_ title: String, message: String, action: String, perform: @escaping () -> Void) {
    let sheet = UIAlertController(title: title, message: message, preferredStyle: .actionSheet)
    sheet.addAction(UIAlertAction(title: action, style: .destructive) { _ in perform() })
    sheet.addAction(UIAlertAction(title: "Cancel", style: .cancel))
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first { $0.activationState == .foregroundActive }
    guard var top = scene?.keyWindow?.rootViewController else { return }
    while let p = top.presentedViewController, !p.isBeingDismissed { top = p }
    // Right after a file picker closes it is still animating out: present once it has gone.
    if let leaving = top.presentedViewController, let c = leaving.transitionCoordinator {
        c.animate(alongsideTransition: nil) { [top] _ in top.present(sheet, animated: true) }
    } else {
        top.present(sheet, animated: true)
    }
}
