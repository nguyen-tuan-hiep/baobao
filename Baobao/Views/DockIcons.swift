import SwiftUI

extension AppTab {
    var drawing: Icon { switch self { case .home: .home; case .review: .cards; case .lessons: .lessons; case .pronunciation: .speaker; case .search: .search } }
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
            let roots = UIApplication.shared.connectedScenes.flatMap { ($0 as? UIWindowScene)?.windows ?? [] }.compactMap(\.rootViewController)
            bar = roots.lazy.compactMap(find).first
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

    private static func find(_ vc: UIViewController) -> UITabBarController? {
        if let t = vc as? UITabBarController { return t }
        for c in vc.children { if let t = find(c) { return t } }
        return vc.presentedViewController.flatMap(find)
    }
}
