import SwiftUI

/// A round button a row shows when swiped left, as in Messages.
struct RowAction {
    let glyph: String, label: String
    let color: Color
    let perform: () -> Void

    static func delete(_ label: String = "Delete", _ perform: @escaping () -> Void) -> RowAction {
        RowAction(glyph: "trash", label: label, color: Color(hex: Palette.cherry), perform: perform)
    }
}

extension View {
    /// Swipe left and the row slides aside, staying open on its buttons. A swipe most of the way across runs the last one.
    func rowSwipe(_ enabled: Bool = true, _ actions: [RowAction]) -> some View { modifier(RowSwipe(enabled: enabled, actions: actions)) }
}

/// The one row standing open (nil when none): opening another closes it, as does a tap or a swipe right on any row.
@Observable @MainActor final class OpenRow {
    static let shared = OpenRow()
    var id: UUID?
}

private struct RowSwipe: ViewModifier {
    let enabled: Bool
    let actions: [RowAction]
    @State private var id = UUID()
    @State private var x: CGFloat = 0
    /// Where the row stood as the finger came down.
    @State private var start: CGFloat?
    @State private var width: CGFloat = 0
    /// A button's size, growing with the text size; the space beside it and its glyph follow.
    @ScaledMetric private var size: CGFloat = 52
    private var gap: CGFloat { size / 5 }
    /// How much of the row's width a swipe covers to run the last action: well past half, so it isn't run by accident.
    private static let fullShare: CGFloat = 0.6
    private var shelf: CGFloat { CGFloat(actions.count) * (size + gap) }
    /// At least half a button past the shelf, so a narrow row can still just stand open.
    private var mark: CGFloat { max(shelf + size / 2, width * Self.fullShare) }
    private var full: Bool { -x > mark }

    func body(content: Content) -> some View {
        let open = x < 0
        content
            // While a row stands open, a tap on any row only closes it: it doesn't also open what was tapped.
            .overlay { if OpenRow.shared.id != nil { Color.clear.contentShape(.rect).onTapGesture { OpenRow.shared.id = nil } } }
            .offset(x: x)
            // Always there, only as wide as the strip uncovered: put in and taken out, they vanished before the row was back.
            .overlay(alignment: .trailing) { buttons.allowsHitTesting(x < 0).accessibilityHidden(true) }
            .gesture(RowPan(enabled: enabled, open: OpenRow.shared.id != nil, changed: follow, ended: release))
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            // Scrolled away from: it closes. Only an open row is followed: the others have nothing to report as the list scrolls.
            .onGeometryChange(for: CGFloat?.self) { open ? $0.frame(in: .scrollView).minY.rounded() : nil } action: { old, new in
                if let old, let new, old != new, start == nil { close() }
            }
            .onChange(of: OpenRow.shared.id) { _, open in if open != id && x < 0 { close() } }
            .onChange(of: enabled) { close() }
            // Left behind (another screen or tab, or deleted): no row stays open.
            .onDisappear { close() }
            // Past the mark, and back short of it while the finger is still down: not as the row springs shut.
            .sensoryFeedback(.impact, trigger: full) { _, now in now || start != nil }
            .accessibilityActions { ForEach(actions.indices, id: \.self) { i in Button(actions[i].label, action: actions[i].perform) } }
    }

    private var buttons: some View {
        let uncovered = max(0, -x), shown = min(1, uncovered / shelf)
        // Past the shelf the last one grows with the finger, point for point: switched on at the mark, it leapt to an oval.
        let stretch = max(0, uncovered - shelf)
        // The others fade as it takes over.
        let faded = width > 0 ? min(1, stretch / (width * Self.fullShare)) : 0
        return HStack(spacing: gap) {
            ForEach(actions.indices, id: \.self) { i in
                let last = i == actions.count - 1
                Button { close(); actions[i].perform() } label: {
                    Glyph(actions[i].glyph, size: size * 0.4).foregroundStyle(.white)
                        // Past the mark the glyph slides to the leading end and rides the finger, as in Messages: letting go now runs it.
                        .modifier(Slide(share: last && full ? 1 : 0, room: last ? stretch / 2 : 0))
                        .animation(.snappy(duration: 0.25), value: full)
                        .frame(width: size + (last ? stretch : 0), height: size)
                        .background(actions[i].color, in: .capsule)
                }
                .buttonStyle(.press)
                .opacity(last ? 1 : 1 - 0.7 * faded)
                .accessibilityLabel(actions[i].label)
            }
        }
        .scaleEffect(0.5 + 0.5 * shown, anchor: .trailing)
        .opacity(shown)
        .frame(width: uncovered, alignment: .trailing)
        .clipped()
    }

    private func follow(_ dx: CGFloat) {
        if start == nil { start = x; OpenRow.shared.id = id }
        x = min(0, (start ?? 0) + dx)
    }

    private func release(_ finished: Bool, velocity: CGFloat) {
        // Where the finger left the row decides, not how fast it was going; the speed only carries into the spring.
        let go = finished && full
        let open = !go && x < -shelf / 2
        settle(open ? -shelf : 0, velocity: velocity)
        if go { actions.last?.perform() }
    }

    private func close() { settle(0) }

    private func settle(_ target: CGFloat, velocity: CGFloat = 0) {
        start = nil
        if target == 0, OpenRow.shared.id == id { OpenRow.shared.id = nil }
        let distance = target - x
        // Only over a real distance: a flick ending a few points short would be thrown far past.
        withAnimation(.letGo(velocity: abs(distance) > size ? velocity : 0, over: distance)) { x = target }
    }
}

/// Moves its content `share` of the way across `room`. Only the share animates: the room follows the finger as it is, so
/// the slide keeps going, either way, while the finger moves.
private struct Slide: ViewModifier, Animatable {
    var share: CGFloat
    let room: CGFloat
    nonisolated var animatableData: CGFloat {
        get { share }
        set { share = newValue }
    }
    func body(content: Content) -> some View { content.offset(x: -share * room) }
}

/// UIKit, as the menu's pan is: it can refuse to start unless the finger goes sideways, so scrolling and taps keep working.
private struct RowPan: UIGestureRecognizerRepresentable {
    let enabled: Bool
    let open: Bool
    let changed: (CGFloat) -> Void
    let ended: (_ finished: Bool, _ velocity: CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }
    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
        context.coordinator.enabled = enabled
        context.coordinator.open = open
    }
    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        // Counted from where the pan is recognised: from the touch, the row jumped those first points at once.
        case .began: pan.setTranslation(.zero, in: pan.view)
        case .changed: changed(pan.translation(in: pan.view).x)
        case .ended: ended(true, pan.velocity(in: pan.view).x)
        case .cancelled, .failed: ended(false, 0)
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var enabled = true, open = false
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard enabled, let pan = g as? UIPanGestureRecognizer else { return false }
            let v = pan.velocity(in: pan.view)
            // Rightward only while a row is open, to close it: otherwise it opens the menu.
            return abs(v.x) > abs(v.y) && (open || v.x < 0)
        }
    }
}
