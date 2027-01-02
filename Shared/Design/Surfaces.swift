import SwiftUI

// The raised cards and chunky buttons, shared by the app and its widgets.

/// The raised card every list and panel sits on: a white face, a thick grey outline and a lower edge it stands on.
/// `tint` is for a state worth marking (a learned word), never for decoration. Pressed, the card sinks onto its edge.
struct GlassCard: ViewModifier {
    var radius: CGFloat = 28
    var tint: UInt32? = nil
    var pressed = false
    static let depth: CGFloat = 4

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let face = tint.map { Self.pastel($0, 0.16, 0.2) } ?? Ink.card
        let edge = tint.map { Self.pastel($0, 0.5, 0.5) } ?? Ink.cardEdge
        content
            .background { shape.fill(face).overlay { shape.strokeBorder(edge, lineWidth: 2) } }
            // Only the press springs: a tile's new colour shows at once.
            .animation(.spring(response: 0.2, dampingFraction: 0.7)) { $0.offset(y: pressed ? Self.depth - 1 : 0) }
            .background { shape.fill(edge).offset(y: Self.depth) }
            // The edge counts in its size, as a button's does, so the gaps between cards are what the page asks for.
            .padding(.bottom, Self.depth)
    }

    /// The colour mixed into white by day and into the dark card at night.
    static func pastel(_ hex: UInt32, _ day: CGFloat, _ night: CGFloat) -> Color {
        let c = UIColor(hex: hex)
        return Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: 0x202f36).mixed(with: c, night) : UIColor.white.mixed(with: c, day) })
    }
}

extension View {
    func glassCard(radius: CGFloat = 28, tint: UInt32? = nil) -> some View { modifier(GlassCard(radius: radius, tint: tint)) }

    /// The box around a text field: its edge turns blue while it is typed in.
    func fieldBox(_ typing: Bool, in shape: some InsettableShape, fill: Color = Ink.card) -> some View {
        background { shape.fill(fill).overlay { shape.strokeBorder(typing ? Color(hex: Palette.accent) : Ink.cardEdge, lineWidth: 2.5) } }
    }
}

/// A face standing on a darker edge, which it presses down into.
struct Raised<S: Shape>: ViewModifier {
    let face: Color
    let edge: Color
    let shape: S
    let depth: CGFloat
    let pressed: Bool
    func body(content: Content) -> some View {
        content
            .background(shape.fill(face))
            .offset(y: pressed ? depth - 1 : 0)
            .background(shape.fill(edge).offset(y: depth))
            .padding(.bottom, depth)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: pressed)
            // Moves as one piece: let go just as its page slides away, the text and the face went separate ways.
            .geometryGroup()
    }
}

/// A quiet button: a raised card that sinks when pressed.
struct SoftStyle: ButtonStyle {
    var radius: CGFloat = 22
    var tint: UInt32? = nil
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(GlassCard(radius: radius, tint: tint, pressed: configuration.isPressed))
            // SwiftUI fades whatever changes as a button is let go: a new colour took 0.4 s to show.
            .transaction(value: tint) { $0.animation = nil; $0.disablesAnimations = true }
            .contentShape(.hoverEffect, .rect(cornerRadius: radius, style: .continuous))
            .hoverEffect(.highlight)
    }
}

/// A raised, chunky button: a face sitting on a darker edge, which it presses down into.
struct Chunky<S: Shape>: ButtonStyle {
    var face: Color
    var edge: Color
    var shape: S
    var depth: CGFloat = 5

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.modifier(Raised(face: face, edge: edge, shape: shape, depth: depth, pressed: configuration.isPressed))
    }
}

extension ButtonStyle where Self == Chunky<RoundedRectangle> {
    /// A chunky button in one of the vivid colours.
    static func chunky(_ face: UInt32, radius: CGFloat = 16, depth: CGFloat = 4) -> Self {
        Chunky(face: Color(hex: face), edge: Palette.edge(face), shape: RoundedRectangle(cornerRadius: radius, style: .continuous), depth: depth)
    }
}
