import SwiftUI

/// The web DockIcons: one ink colour on a 24 grid with a 1.9 round stroke. The open tab shows its filled form,
/// the others their outline; the fill fades so switching tabs eases between the two.
struct DockIcon: View {
    let tab: AppTab
    let active: Bool

    var body: some View {
        let parts = Self.parts(tab)
        ZStack {
            ForEach(parts.indices, id: \.self) { i in
                let p = parts[i]
                if p.fill { Grid24(path: p.path).fill(.foreground).opacity(active ? 1 : 0) }
                if p.stroke != .never {
                    Grid24(path: p.path).stroke(.foreground, style: Grid24.line(24))
                        .opacity(p.stroke == .always || (p.stroke == .whenOff && !active) ? 1 : 0)
                }
            }
        }
        .frame(width: 24, height: 24)
        .accessibilityHidden(true)
    }

    enum Stroke { case always, whenOff, never }
    struct Part { let path: Path; var fill = false; var stroke = Stroke.always }

    static func parts(_ tab: AppTab) -> [Part] {
        switch tab {
        case .home: [
            Part(path: house(door: false)),
            Part(path: Path { $0.move(to: p(12, 20.5)); $0.addLine(to: p(12, 16.3)) }, stroke: .whenOff),
            Part(path: house(door: true), fill: true, stroke: .never),
        ]
        case .review: [
            Part(path: Path { b in
                b.move(to: p(8.5, 6.5)); b.addLine(to: p(8.5, 6)); b.addQuadCurve(to: p(11, 3.5), control: p(8.5, 3.5))
                b.addLine(to: p(17, 3.5)); b.addQuadCurve(to: p(19.5, 6), control: p(19.5, 3.5))
                b.addLine(to: p(19.5, 15)); b.addQuadCurve(to: p(17, 17.5), control: p(19.5, 17.5)); b.addLine(to: p(15.5, 17.5))
            }),
            Part(path: Path(roundedRect: CGRect(x: 4.5, y: 6.5, width: 11, height: 14), cornerRadius: 2.5), fill: true),
        ]
        case .lessons: [
            Part(path: Path { b in b.addLines([p(12, 4.5), p(2, 9.5), p(12, 14.5), p(22, 9.5)]); b.closeSubpath() }, fill: true),
            Part(path: Path { b in
                b.move(to: p(6, 12.3)); b.addLine(to: p(6, 16.5))
                b.addCurve(to: p(12, 19.5), control1: p(6, 18.1), control2: p(8.7, 19.5))
                b.addCurve(to: p(18, 16.5), control1: p(15.3, 19.5), control2: p(18, 18.1)); b.addLine(to: p(18, 12.3))
            }),
            Part(path: Path { $0.move(to: p(22, 9.5)); $0.addLine(to: p(22, 15)) }),
        ]
        case .pronunciation: [
            Part(path: Path { b in
                b.move(to: p(3.5, 10)); b.addQuadCurve(to: p(5, 8.5), control: p(3.5, 8.5)); b.addLine(to: p(7.5, 8.5))
                b.addLine(to: p(12, 4.8)); b.addLine(to: p(12, 19.2)); b.addLine(to: p(7.5, 15.5)); b.addLine(to: p(5, 15.5))
                b.addQuadCurve(to: p(3.5, 14), control: p(3.5, 15.5)); b.closeSubpath()
            }, fill: true),
            // Arcs of radius 4 and 8, drawn as quads through the same ends and peak.
            Part(path: Path { $0.move(to: p(15.5, 9.2)); $0.addQuadCurve(to: p(15.5, 14.8), control: p(17.8, 12)) }),
            Part(path: Path { $0.move(to: p(18.4, 6.4)); $0.addQuadCurve(to: p(18.4, 17.6), control: p(22.97, 12)) }),
        ]
        case .radicals: [
            Part(path: Path(roundedRect: CGRect(x: 3.5, y: 3.5, width: 6.5, height: 17), cornerRadius: 2), fill: true),
            Part(path: Path(roundedRect: CGRect(x: 13, y: 3.5, width: 7.5, height: 7.5), cornerRadius: 2)),
            Part(path: Path(roundedRect: CGRect(x: 13, y: 13, width: 7.5, height: 7.5), cornerRadius: 2)),
        ]
        }
    }

    private static func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

    /// The house outline; with `door`, an arched doorway is cut into the bottom (the filled form).
    private static func house(door: Bool) -> Path {
        Path { b in
            b.move(to: p(4, 10.4)); b.addLine(to: p(10.9, 4.6)); b.addQuadCurve(to: p(13.1, 4.6), control: p(12, 3.7))
            b.addLine(to: p(20, 10.4)); b.addLine(to: p(20, 18.5)); b.addQuadCurve(to: p(18, 20.5), control: p(20, 20.5))
            if door {
                b.addLine(to: p(14.2, 20.5)); b.addLine(to: p(14.2, 16.9))
                b.addCurve(to: p(12, 14.7), control1: p(14.2, 15.7), control2: p(13.2, 14.7))
                b.addCurve(to: p(9.8, 16.9), control1: p(10.8, 14.7), control2: p(9.8, 15.7))
                b.addLine(to: p(9.8, 20.5))
            }
            b.addLine(to: p(6, 20.5)); b.addQuadCurve(to: p(4, 18.5), control: p(4, 20.5)); b.closeSubpath()
        }
    }
}

/// A path drawn on the 24-point grid, scaled to its frame.
private struct Grid24: Shape {
    let path: Path
    func path(in rect: CGRect) -> Path { path.applying(CGAffineTransform(scaleX: rect.width / 24, y: rect.height / 24)) }
    static func line(_ size: CGFloat) -> StrokeStyle { StrokeStyle(lineWidth: 1.9 * size / 24, lineCap: .round, lineJoin: .round) }
}

extension DockIcon {
    @MainActor private static var images: [String: UIImage] = [:]
    /// The icon as a template image: the system tab bar only takes images, and tints them itself.
    @MainActor static func image(_ tab: AppTab, active: Bool) -> UIImage {
        let key = "\(tab.rawValue)\(active)"
        if let i = images[key] { return i }
        let r = ImageRenderer(content: DockIcon(tab: tab, active: active).foregroundStyle(.black))
        r.scale = 3
        let i = (r.uiImage ?? UIImage()).withRenderingMode(.alwaysTemplate)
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

    private static func find(_ vc: UIViewController) -> UITabBarController? {
        if let t = vc as? UITabBarController { return t }
        for c in vc.children { if let t = find(c) { return t } }
        return vc.presentedViewController.flatMap(find)
    }
}
