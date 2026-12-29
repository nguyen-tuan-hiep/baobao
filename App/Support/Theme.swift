import SwiftUI
import CoreImage
import CoreText

// MARK: - Controls

/// The one strong action on a screen ("Continue →"): a chunky green button.
struct InkPillStyle: ButtonStyle {
    var full = false
    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        configuration.label
            .font(.display(17, .black, relativeTo: .callout))
            .textCase(.uppercase)
            .labelStyle(HeavyIcon())
            .padding(.horizontal, 22)
            .frame(maxWidth: full ? .infinity : nil, minHeight: 48)
            .foregroundStyle(Ink.pillFG)
            .overlay { PillDressing() }
            .modifier(Raised(face: Ink.pillBG, edge: Palette.edge(Palette.grass), shape: shape, depth: 4, pressed: configuration.isPressed))
            .contentShape(.hoverEffect, shape)
            // A trackpad or mouse pointer (iPad) lifts the button; touch never shows it.
            .hoverEffect(.lift)
            .modifier(HatRoom(on: full))
    }
}

/// What an event sets on a full-width button (Santa's hat, a bat) stands clear of what is above it.
struct HatRoom: ViewModifier {
    var on = true
    @AppStorage(Settings.event) private var event = SeasonEvent.none
    func body(content: Content) -> some View { content.padding(.top, on && event != .none ? 10 : 0) }
}

/// A button's mark and its text, a little apart.
private struct HeavyIcon: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) { configuration.icon; configuration.title }
    }
}

/// No press look at all: for rows whose own card shows the result at once (picked, or the page it opens).
struct StillStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

/// Press feedback for tiles that are links.
struct PressStyle: ButtonStyle {
    /// Off inside glass that changes size: the hover effect is drawn apart from the view and lags behind it.
    var hover = true
    /// A small button needs more than a card to show it is pressed.
    var scale: CGFloat = 0.96
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .hoverEffect(.lift, isEnabled: hover)
            .scaleEffect(configuration.isPressed ? scale : 1)
            // Down with the finger at once, back up with a little bounce.
            .animation(configuration.isPressed ? .snappy(duration: 0.12) : .spring(response: 0.35, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == InkPillStyle {
    static var inkPill: InkPillStyle { InkPillStyle() }
    static var inkPillFull: InkPillStyle { InkPillStyle(full: true) }
}
extension ButtonStyle where Self == PressStyle {
    static var press: PressStyle { PressStyle() }
    static var pressSmall: PressStyle { PressStyle(hover: false, scale: 0.88) }
}

/// A choice of a few: an outlined track with a pale blue tile that slides to the one chosen. Only the tile is animated:
/// what the choice shows just changes, or the old and new content would fade through each other.
struct Segmented<T: Hashable>: View {
    let options: [(T, String)]
    @Binding var selection: T
    /// A mark beside each label; with `iconOnly`, in its place (the label is still read out).
    var glyphs: [T: String] = [:]
    var iconOnly = false
    var font = Font.ui(.subheadline, .heavy)
    @Namespace private var slot
    private let slide = Animation.snappy(duration: 0.3, extraBounce: 0.12)

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { value, label in
                let on = value == selection
                Button { selection = value } label: {
                    HStack(spacing: 6) {
                        if let g = glyphs[value] { Glyph(g, size: iconOnly ? 20 : 16) }
                        if !iconOnly { Text(label).font(font).lineLimit(1).minimumScaleFactor(0.7) }
                    }
                        .foregroundStyle(on ? Palette.accentInk : Ink.secondary)
                        .padding(.horizontal, 10)
                        .frame(maxWidth: .infinity, minHeight: 36)
                        .contentShape(.rect)
                }
                .buttonStyle(.press)
                .matchedGeometryEffect(id: value, in: slot)
                .accessibilityLabel(label)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        // One tile that moves to the chosen label's frame: a tile under each label would fade out and in as it slides.
        .background {
            if options.contains(where: { $0.0 == selection }) {
                let tile = RoundedRectangle(cornerRadius: 12, style: .continuous)
                let edge = Ink.dyn(0x84d8ff, 0x3f85a7)
                tile.fill(Ink.dyn(0xddf4ff, 0x20394a)).overlay { tile.strokeBorder(edge, lineWidth: 2) }
                    .background { tile.fill(edge).offset(y: 3) }
                    .matchedGeometryEffect(id: selection, in: slot, isSource: false)
            }
        }
        .animation(slide, value: selection)
        .padding(4).padding(.bottom, 3)
        .background { RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Ink.card).strokeBorder(Ink.cardEdge, lineWidth: 2) }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// What every page opens with: its name on the plain page, Baobao beside it.
struct PageHeader: View {
    let eyebrow: String
    let title: String
    let pose: Pose
    /// In place of the posing Baobao, for a page whose Baobao does more (Review's reacts to answers).
    var mascot: AnyView? = nil
    /// Every page header's Baobao, posing or not.
    static let mascot: CGFloat = 100
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        let still = reduce
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 0) {
                Text(eyebrow).font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary).lineLimit(1).minimumScaleFactor(0.7)
                Text(title).font(.display(32, .black, relativeTo: .largeTitle)).foregroundStyle(Ink.label).lineLimit(1).minimumScaleFactor(0.6).accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.bottom, 6)
            // Scrolled away, the title fades out before the bar's buttons run over it, and the mascot shrinks back behind them.
            .scrollTransition(.interactive) { view, phase in view.opacity(1 + 1.6 * min(0, phase.value)) }
            // The header is as tall as the title and Baobao from his head down; his props, steam and raised arms reach up
            // over the space above instead of pushing the title down.
            // Laid over a space as big as Baobao from his head down, not pulled up with a negative padding: a Form's header
            // (Settings) ignores that.
            let box = PosedMascot.frame(Self.mascot)
            Color.clear.frame(width: box.width, height: box.height - PosedMascot.headroom(Self.mascot))
                .overlay(alignment: .bottom) { if let mascot { mascot } else { LiveMascot(pose, size: Self.mascot) } }
                .scrollTransition(.interactive) { view, phase in
                    let out = still ? 0 : -min(0, phase.value)
                    return view.scaleEffect(1 - 0.45 * out, anchor: .bottom).opacity(1 - out)
                }
        }
    }
}

extension View {
    /// Runs when the view is held, in place of the tap. Not a context menu: iOS leaves its lifted picture standing for a
    /// second after the menu closes, so a scroll then tore it off the page.
    func onHold(_ action: @escaping () -> Void) -> some View {
        highPriorityGesture(LongPressGesture(minimumDuration: 0.4).onEnded { _ in
            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
            action()
        })
    }
}

/// Asks before a destructive action with iOS's bottom action sheet (title, red action, separate Cancel).
/// SwiftUI's confirmationDialog shows as a popover beside its button on iOS 26.
@MainActor func confirmDestructive(_ title: String, message: String, action: String, style: UIAlertAction.Style = .destructive, perform: @escaping () -> Void) {
    let sheet = UIAlertController(title: title, message: message, preferredStyle: .actionSheet)
    sheet.addAction(UIAlertAction(title: action, style: style) { _ in perform() })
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
