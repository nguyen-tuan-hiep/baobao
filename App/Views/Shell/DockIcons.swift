import SwiftUI

extension AppTab {
    var drawing: Icon { switch self { case .home: .home; case .review: .cards; case .lessons: .lessons; case .chat: .ai; case .search: .search } }
}

/// The tab icons as images: the system tab bar only takes images. The open tab's is larger.
@MainActor enum DockIcon {
    private static var images: [String: UIImage] = [:]
    static func image(_ tab: AppTab, active: Bool) -> UIImage {
        let key = "\(tab.rawValue)\(active)"
        if let i = images[key] { return i }
        let r = ImageRenderer(content: IconView(icon: tab.drawing, size: active ? 32 : 27).frame(width: 32, height: 32))
        r.scale = 3
        let i = (r.uiImage ?? UIImage()).withRenderingMode(.alwaysOriginal)
        images[key] = i
        return i
    }
}

/// SwiftUI's Tab takes one image, so the tab under the finger while dragging the bar stayed an outline.
/// UIKit's item has a selected image the bar shows wherever the lens is; set both on the underlying items.
@MainActor enum TabBarIcons {
    private static weak var cachedBar: UITabBarController?

    static func apply() async {
        // Fast path: if we already found the tab bar and its items still have our selectedImage, skip scanning.
        if let bar = cachedBar,
           let items = bar.tabBar.items, !items.isEmpty,
           zip(items, AppTab.allCases).allSatisfy({ $0.selectedImage === DockIcon.image($1, active: true) }) {
            return
        }
        // The bar is built after the first SwiftUI pass, and SwiftUI may set the items again; try for a moment.
        var bar: UITabBarController?
        for _ in 0..<20 {
            bar = shown()
            if bar?.tabBar.items?.isEmpty == false { break }
            try? await Task.sleep(for: .milliseconds(50))
        }
        guard let bar else { return }
        cachedBar = bar
        for (item, t) in zip(bar.tabBar.items ?? [], AppTab.allCases) {
            let normal = DockIcon.image(t, active: false)
            let active = DockIcon.image(t, active: true)
            if item.image !== normal { item.image = normal }
            if item.selectedImage !== active { item.selectedImage = active }
        }
    }

    /// The chosen tab's icon jumps and squashes. The bar's own image views, found by the picture they show;
    /// if a future iOS draws the bar another way, nothing jumps.
    static func hop(_ tab: AppTab) {
        guard let bar = cachedBar?.tabBar, !UIAccessibility.isReduceMotionEnabled else { return }
        let shown = [DockIcon.image(tab, active: true), DockIcon.image(tab, active: false)]
        func visit(_ v: UIView) {
            if let i = v as? UIImageView, let image = i.image, shown.contains(where: { $0 === image }) {
                for (path, values) in [("transform.translation.y", [0, 2, -9, 0, -2, 0]), ("transform.scale.y", [1, 0.8, 1.15, 0.85, 1.05, 1]), ("transform.scale.x", [1, 1.15, 0.92, 1.12, 0.98, 1])] {
                    let a = CAKeyframeAnimation(keyPath: path)
                    a.values = values; a.keyTimes = [0, 0.15, 0.42, 0.68, 0.84, 1]; a.duration = 0.55
                    i.layer.add(a, forKey: path)
                }
            }
            v.subviews.forEach(visit)
        }
        visit(bar)
    }

    /// The bar on screen now: the system may have built another since.
    static func shown() -> UITabBarController? {
        if let bar = cachedBar, bar.viewIfLoaded?.window != nil { return bar }
        let roots = UIApplication.shared.connectedScenes.flatMap { ($0 as? UIWindowScene)?.windows ?? [] }.compactMap(\.rootViewController)
        return roots.lazy.compactMap(find).first
    }

    private static func find(_ vc: UIViewController) -> UITabBarController? {
        if let t = vc as? UITabBarController { return t }
        for c in vc.children { if let t = find(c) { return t } }
        return vc.presentedViewController.flatMap(find)
    }
}

/// Whether the tab bar is drawn in to its two round ends, for what sits above it to follow. UIKit doesn't tell, but
/// the bar holds two shapes, the wide one and the round one, and hides the one not in use. If a future iOS draws
/// it another way, this stays false, and nothing moves.
@MainActor @Observable final class TabBarShape {
    static let shared = TabBarShape()
    private(set) var small = false
    @ObservationIgnored private var watches: [NSKeyValueObservation] = []

    /// Called as each scroll begins, as the system builds the shapes anew now and then (another text size, say).
    func follow(_ bar: UITabBar) {
        let shapes = bar.subviews.filter { $0.frame.midX < bar.bounds.midX }
        let round = { [weak bar] (shape: UIView) in shape.bounds.width < (bar?.bounds.width ?? 0) / 3 }
        // Both show while one turns into the other: then what was seen last still holds.
        let seen = shapes.filter { !$0.isHidden }
        if seen.count == 1 { set(round(seen[0])) }
        // Whichever shows itself is the one the bar is turning into, from the start of its motion.
        watches = shapes.map { shape in
            shape.observe(\.isHidden) { [weak self] shape, _ in
                MainActor.assumeIsolated { if !shape.isHidden { self?.set(round(shape)) } }
            }
        }
    }

    private func set(_ now: Bool) { if small != now { small = now } }
}

/// The tab bar draws in as the page scrolls down, and opens again as soon as it's pulled back up: by itself, the
/// system waits for a quick flick or the top of the page.
struct ShrinkingTabBar: ViewModifier {
    let fixed: Bool
    @State private var up = false
    /// The bar is out of its window behind the keyboard: the scroll that puts the keyboard away, drawing the bar in before it
    /// was back, crashed in UIKit ("Cannot morph from a view that is not in the hierarchy"). So not before
    /// the keyboard is gone and the finger lifted.
    @State private var held = false
    @State private var keyboard = false
    @State private var touched = false

    func body(content: Content) -> some View {
        content
            .tabBarMinimizeBehavior(fixed || up || held ? .never : .onScrollDown)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboard = true; held = true }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardDidHideNotification)) { _ in keyboard = false; if !touched { held = false } }
            .gesture(ScrollPan(touched: { touched = $0; if !$0, !keyboard, held { held = false } }) {
                if $0 == nil, let bar = TabBarIcons.shown()?.tabBar { TabBarShape.shared.follow(bar) }
                // Let go, it's the system's again: the bar stays open, and the next scroll down is watched from its start.
                let now = $0 == true
                if up != now { up = now }
            })
    }
}

/// Which way one finger pulls the page, beside whatever else it does there: true is back up, nil is just touched or let go.
struct ScrollPan: UIGestureRecognizerRepresentable {
    var touched: (Bool) -> Void = { _ in }
    let turned: (Bool?) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let g = UIPanGestureRecognizer()
        g.cancelsTouchesInView = false
        g.maximumNumberOfTouches = 1
        g.delegate = context.coordinator
        return g
    }

    func handleUIGestureRecognizerAction(_ g: UIPanGestureRecognizer, context: Context) {
        let t = g.translation(in: g.view)
        if g.state == .began || g.state == .ended || g.state == .cancelled { touched(g.state == .began); return turned(nil) }
        guard g.state == .changed, abs(t.y) > 12 else { return }
        // Counted afresh from here, so turning back mid-drag is seen too.
        g.setTranslation(.zero, in: g.view)
        if abs(t.y) > abs(t.x) { turned(t.y > 0) }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}
