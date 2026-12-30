import AppIntents
import SwiftUI
import WidgetKit

/// A home screen widget is one of the app's raised cards: a white face with a thick grey outline, standing on a lower edge.
struct CardFace: View {
    var body: some View {
        ZStack {
            Ink.cardEdge
            ContainerRelativeShape().fill(Ink.card).padding(EdgeInsets(top: 2.5, leading: 2.5, bottom: 7, trailing: 2.5))
        }
    }
}

/// A widget's name with its icon, as the app's cards have.
struct Heading: View {
    let text: String
    let icon: Icon
    var body: some View {
        HStack(spacing: 6) {
            IconView(icon: icon, size: 22)
            Text(text).font(.display(15, .black, relativeTo: .subheadline)).foregroundStyle(Ink.label).lineLimit(1)
        }
    }
}

/// How far along today's minutes are. Not the app's ProgressBar, which fills up once on screen: a widget is a still picture.
struct Bar: View {
    let value: Double
    var body: some View {
        Capsule().fill(Ink.fill)
            .overlay(alignment: .leading) {
                GeometryReader { g in
                    Capsule().fill(Palette.streak).frame(width: value <= 0 ? 0 : max(g.size.height, g.size.width * min(1, value))).widgetAccentable()
                }
            }
            .frame(height: 9)
    }
}

/// The face of a widget's button: the app's green key, or a rating's tinted one.
struct KeyFace: ViewModifier {
    var rating: Int? = nil
    var pressed = false
    @Environment(\.widgetRenderingMode) private var mode
    func body(content: Content) -> some View {
        let label = content.frame(maxWidth: .infinity, minHeight: 34)
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        if mode != .fullColor {
            // Tinted or clear Home Screen: a solid face would hide the label, both being drawn in one colour.
            label.foregroundStyle(.white).background(.white.opacity(0.2), in: shape)
        } else if let rating {
            let tint = [Palette.cherry, Palette.tangerine, Palette.grass, Palette.sky][rating - 1]
            label.foregroundStyle(Palette.tone(rating)).modifier(GlassCard(radius: 13, tint: tint, pressed: pressed))
        } else {
            label.foregroundStyle(Ink.pillFG)
                .modifier(Raised(face: Ink.pillBG, edge: Palette.edge(Palette.grass), shape: shape, depth: GlassCard.depth, pressed: pressed))
        }
    }
}

struct KeyStyle: ButtonStyle {
    var rating: Int? = nil
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.modifier(KeyFace(rating: rating, pressed: configuration.isPressed))
    }
}

/// A key that says what a tap on the widget does: the whole widget is the button (its widgetURL), as a small one allows no links.
struct TapKey: View {
    let text: String
    var body: some View {
        Text(text).font(.display(14, .black, relativeTo: .footnote)).textCase(.uppercase).lineLimit(1).modifier(KeyFace())
    }
}

/// The small widgets' shared layout: what matters beside Baobao, both on one line, and a row across the whole width below.
struct SmallLayout<Lead: View, Foot: View>: View {
    let pose: Pose
    @ViewBuilder let lead: Lead
    @ViewBuilder let foot: Foot
    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                VStack(alignment: .leading, spacing: -4) { lead }.lineLimit(1).minimumScaleFactor(0.5).padding(.trailing, 4).frame(maxWidth: .infinity, alignment: .leading)
                // Its props reach past its box: let them into the margin rather than push the text.
                MascotPicture(pose: pose, size: 56).padding(.leading, -2).padding(.trailing, -9).accessibilityHidden(true)
            }
            .frame(maxHeight: .infinity)
            foot
        }
    }
}

/// "Show answer", on the Review widget.
struct ShowAnswerKey<I: AppIntent>: View {
    let intent: I
    var body: some View {
        Button(intent: intent) {
            Text("Show answer").font(.display(14, .black, relativeTo: .footnote)).textCase(.uppercase)
        }
        .buttonStyle(KeyStyle())
    }
}

/// The four ratings, in the Review tab's colours.
struct RatingKeys<I: AppIntent>: View {
    /// What each one runs, from its rating (1 for Again).
    let intent: (Int) -> I
    var body: some View {
        HStack(spacing: 7) {
            ForEach(Array(["Again", "Hard", "Good", "Easy"].enumerated()), id: \.offset) { i, label in
                Button(intent: intent(i + 1)) { Text(label).font(.display(15, .black, relativeTo: .footnote)).lineLimit(1).minimumScaleFactor(0.8) }
                    .buttonStyle(KeyStyle(rating: i + 1))
            }
        }
    }
}

/// Baobao as a picture: on a tinted Home Screen a live drawing turns into one flat blob, a desaturated picture keeps his face.
struct MascotPicture: View {
    let pose: Pose
    let size: CGFloat
    var body: some View {
        let _ = WidgetSnapshot.adoptMascot()
        let r = ImageRenderer(content: PosedMascot(pose: pose, size: size))
        r.scale = 3
        return Image(uiImage: r.uiImage ?? UIImage()).widgetAccentedRenderingMode(.desaturated)
    }
}
