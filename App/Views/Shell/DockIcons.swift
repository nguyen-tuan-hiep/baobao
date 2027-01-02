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

    /// The home indicator's room.
    static var home: CGFloat { shown()?.view.window?.safeAreaInsets.bottom ?? 0 }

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

/// The tab bar slides off the screen on a page opened from another, until the way back. On the others it does once the page
/// has scrolled down 16 points, and comes back once it's pulled up as far, as often as the finger turns. Only moved, never changed: the system's own way, drawing it in, took frames from the
/// scrolling, and goes only one way in a touch. Its room under the page stays, so nothing is laid out anew.
@MainActor @Observable final class TabBarSlide: NSObject, UIGestureRecognizerDelegate {
    static let shared = TabBarSlide()
    /// Scrolled away, or it would be: on an inner page it's gone as it is, and Chat's box still folds by this.
    private(set) var away = false
    @ObservationIgnored fileprivate var inner = false { didSet { move() } }
    /// On the map, say: there, down is only another way to look around.
    @ObservationIgnored var stays = false
    /// In Live Translate: nothing scrolls there, but the same swipes move the bar.
    @ObservationIgnored var anywhere = false
    /// Chat's pages are sliding, as long as the finger takes.
    @ObservationIgnored var turning = false
    @ObservationIgnored private let pan = UIPanGestureRecognizer()
    /// Which way the finger goes, once it has gone 16 points, and where it last turned.
    @ObservationIgnored private var down: Bool?
    @ObservationIgnored private var mark: CGFloat = 0
    @ObservationIgnored private var long = false

    private override init() {
        super.init()
        pan.addTarget(self, action: #selector(panned))
        pan.delegate = self
        pan.cancelsTouchesInView = false
        // Not a pinch.
        pan.maximumNumberOfTouches = 1
    }

    func follow(_ bar: UITabBarController) {
        if pan.view !== bar.view { bar.view.addGestureRecognizer(pan) }
    }

    func show() { slide(away: false) }

    /// A page came in, or was come back to: it may be too short to scroll the bar back. Once it's in place, so Chat's box
    /// stands still meanwhile.
    func pageCame() {
        guard away else { return }
        Task {
            repeat { try? await Task.sleep(for: .seconds(0.6)) } while turning
            show()
        }
    }

    private func slide(away now: Bool) {
        // On iPad the bar is at the top, and stays.
        guard now != away, let bar = TabBarIcons.shown()?.tabBar, !now || bar.traitCollection.horizontalSizeClass == .compact else { return }
        away = now
        move()
    }

    private func move() {
        guard let bar = TabBarIcons.shown()?.tabBar else { return }
        let now = (away || inner) && bar.traitCollection.horizontalSizeClass == .compact
        // What's under it takes the touches meanwhile.
        bar.isUserInteractionEnabled = !now
        bar.accessibilityElementsHidden = now && inner
        UIView.animate(springDuration: UIAccessibility.isReduceMotionEnabled ? 0 : 0.38, bounce: 0, options: [.allowUserInteraction, .beginFromCurrentState]) {
            // Its insides, a little past the edge for the shadow. Not its frame: the system sets that again now and then, and the
            // bar came back to another place.
            bar.bounds.origin.y = now ? -(bar.bounds.height + 20) : 0
        }
    }

    @objc private func panned() {
        guard pan.state == .began || pan.state == .changed else { return }
        let t = pan.translation(in: nil), moved = t.y - mark
        if let down, down == (moved < 0) { mark = t.y } else if abs(moved) > 16, down != nil || abs(t.y) > abs(t.x) {
            (down, mark) = (moved < 0, t.y)
            if moved > 0 || (long && !stays) { slide(away: moved < 0) }
        }
    }

    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        (down, mark) = (nil, 0)
        long = anywhere || g.view.map { scrolls($0.hitTest(g.location(in: $0), with: nil)) } ?? false
        return true
    }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

    /// A page longer than the screen is under the finger.
    private func scrolls(_ touched: UIView?) -> Bool {
        sequence(first: touched, next: { $0?.superview }).contains {
            guard let s = $0 as? UIScrollView, s.isScrollEnabled else { return false }
            return s.contentSize.height + s.adjustedContentInset.top + s.adjustedContentInset.bottom > s.bounds.height + 1
        }
    }
}

/// Tells the tab bar whether the page coming in is opened from another. The system's own hiding took the bar away in a single
/// frame, and laid the page out again once it was in.
struct PageBar: UIViewControllerRepresentable {
    let inner: Bool
    func makeUIViewController(context: Context) -> Holder { Holder(inner) }
    func updateUIViewController(_ holder: Holder, context: Context) {}

    final class Holder: UIViewController {
        private let inner: Bool
        init(_ inner: Bool) { self.inner = inner; super.init(nibName: nil, bundle: nil) }
        required init?(coder: NSCoder) { fatalError() }
        override func loadView() { view = UIView(); view.isUserInteractionEnabled = false }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            // Not in a sheet, nor beside the iPad's sidebar.
            guard let bar = tabBarController?.tabBar, bar.traitCollection.horizontalSizeClass == .compact else { return }
            if inner {
                // In a moment: a page is put in with animations off.
                DispatchQueue.main.async { TabBarSlide.shared.inner = true }
            } else if let c = transitionCoordinator, c.isInteractive {
                // Swiped back to: once let go, unless the finger thought better of it.
                c.notifyWhenInteractionChanges { if !$0.isCancelled { TabBarSlide.shared.inner = false } }
            } else { TabBarSlide.shared.inner = false }
        }
    }
}

extension View {
    /// A page opened from another has the tab bar's room too, down to the home indicator's.
    func innerPage() -> some View { modifier(InnerPage()) }
}

private struct InnerPage: ViewModifier {
    @Environment(\.horizontalSizeClass) private var size
    func body(content: Content) -> some View {
        content.environment(\.inner, true).safeAreaPadding(.bottom, size == .compact ? TabBarIcons.home : 0)
            .ignoresSafeArea(.container, edges: size == .compact ? .bottom : [])
    }
}
