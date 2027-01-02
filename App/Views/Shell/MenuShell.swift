import SwiftUI

/// Opens the menu from anywhere below the shell. A class, so the environment value stays the same object while
/// the menu is dragged and pages reading it are not redrawn every frame.
final class MenuControl {
    var open: () -> Void = {}
    /// Views whose own swipes come first: one that starts on them never opens the menu.
    let keepers = NSHashTable<UIView>.weakObjects()
}

extension View {
    /// Swipes on this view stay its own, and don't open the menu.
    func keepsSwipes() -> some View { background { SwipeKeeper() } }
}

/// Marks a view's place on screen. A real view, held weakly, so the place follows the page and goes when the view does.
private struct SwipeKeeper: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        view.isUserInteractionEnabled = false
        context.environment.menu.keepers.add(view)
        return view
    }
    func updateUIView(_ view: UIView, context: Context) {}
}

/// The shadow along the page's left edge, drawn as concentric rounded outlines so it hugs the corners.
private struct PageShadow: View {
    let corner: CGFloat
    let strength: CGFloat
    /// How far the shadow reaches past the page, in points.
    private static let reach: CGFloat = 26

    var body: some View {
        Canvas { ctx, size in
            let page = CGRect(origin: .zero, size: size).insetBy(dx: Self.reach, dy: Self.reach)
            // Thin, slightly overlapping outlines, so the fade reads as smooth rather than as steps.
            for i in 0..<26 {
                let d = CGFloat(i) + 0.5
                let outline = Path(roundedRect: page.insetBy(dx: -d, dy: -d), cornerRadius: corner + d, style: .continuous)
                let fade = pow(1 - d / Self.reach, 2.2)
                ctx.stroke(outline, with: .color(.black.opacity(0.04 * fade)), lineWidth: 1.4)
            }
        }
        // Outside the drawing, so sliding the menu fades one picture rather than drawing the whole page's edge each frame.
        .opacity(strength)
        .ignoresSafeArea()
        .padding(-Self.reach)
        .allowsHitTesting(false)
    }
}

/// The menu behind the page: the page slides right to show it (menu button, or a swipe from the left edge),
/// leaving a strip of the page in view. The drag lives here, apart from the tabs, so dragging redraws only this layer.
struct MenuShell<Content: View>: View {
    /// Whether the left edge opens the menu (a tab's front page or the menu's; deeper pages keep the system swipe-back).
    let edge: Bool
    /// Whether the left edge needs a strip of its own to catch a swipe: on Review and the map the page's pan gets no touches there.
    let strip: Bool
    /// How many pages lie under the one shown that a swipe doesn't go back to.
    let below: Int
    let openPage: (MenuPage) -> Void
    @ViewBuilder let content: Content
    @State private var shift: CGFloat = 0
    @State private var dragStart: CGFloat?
    @State private var control = MenuControl()
    @State private var isOpen = false
    /// Keeps the menu in the tree until the closing spring finishes. `shift` jumps to 0 the moment a tap closes it,
    /// so gating on `shift` alone pulled the menu out while the page was still sliding back over it.
    @State private var mounted = false

    @State private var screenWidth: CGFloat = 402
    /// The screen's own corner radius: the page keeps it all the way, as if the screen itself slid aside.
    @State private var corner: CGFloat = 0
    private var width: CGFloat { min(screenWidth * 0.82, 340) }

    var body: some View {
        let progress = min(1, shift / width)
        // Square at rest, or a screenshot would show grey corners. The change is never animated: it happens while the
        // page still covers the screen, whose own corners hide it.
        let rounding = mounted || shift > 0 ? corner : 0
        let page = RoundedRectangle(cornerRadius: rounding, style: .continuous)
        ZStack(alignment: .topLeading) {
            Ink.backdrop.ignoresSafeArea()
            if mounted || shift > 0.5 {
                MenuPanel(close: { settle(false) }, open: { page in openPage(page); settle(false) })
                    .frame(width: width)
                    .overlay { EventSky() }
                    // Parallax: the menu drifts in a little behind the page, and fades in with it.
                    .offset(x: (shift - width) * 0.3)
                    .opacity(progress)
                    // A UIKit pan, as on the page: the menu scrolls, and its scroll view swallowed a SwiftUI drag.
                    .gesture(MenuPan(enabled: shift > 0.5, opens: false, changed: follow, ended: { release(fling: $0 * Animation.flick, velocity: $0) }))
            }
            content
                .environment(\.menu, control)
                .overlay {
                    // While the menu shows, the page is one big "close" target that also drags back. Always in the tree and
                    // inside the page's mask: inserted mid-animation with a mask of its own, it covered only part of the page.
                    Ink.paper.opacity(0.45 * progress)
                        .ignoresSafeArea()
                        .contentShape(.rect)
                        .onTapGesture { settle(false) }
                        // UIKit's pan here too: a SwiftUI drag held back a slow swipe's first moves, then jumped to the finger.
                        .gesture(MenuPan(enabled: shift > 0.5, opens: false, changed: follow, ended: { release(fling: $0 * Animation.flick, velocity: $0) }))
                        .allowsHitTesting(shift > 0.5)
                        .accessibilityElement()
                        .accessibilityLabel("Close menu")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityAction { settle(false) }
                        .accessibilityHidden(shift <= 0.5)
                }
                .mask { page.animation(nil, value: rounding).ignoresSafeArea() }
                .overlay {
                    page.strokeBorder(Ink.separator, lineWidth: 1).animation(nil, value: rounding).opacity(progress)
                        .ignoresSafeArea().allowsHitTesting(false)
                }
                .overlay(alignment: .leading) {
                    // A thin strip on the left edge opens the menu with a swipe. It starts below the header,
                    // clear of the menu button, and stays while dragging: removing it mid-drag would cancel the gesture.
                    if (shift < 0.5 || dragStart != nil) && edge && strip {
                        Color.clear.frame(width: 20).padding(.top, 110).contentShape(.rect).gesture(drag)
                    }
                }
                .gesture(MenuPan(enabled: edge && shift < 0.5, opens: true, below: below, keepers: control.keepers, changed: follow, ended: { release(fling: $0 * Animation.flick, velocity: $0) }))
                // The page's soft edge shadow follows its rounded corners, like Threads: a few concentric outlines that fade
                // outward. (A blurred shadow of the whole page costs a frame now and then; this is a handful of strokes.)
                .background { PageShadow(corner: corner, strength: progress) }
                .offset(x: shift)
                .ignoresSafeArea(.keyboard)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { screenWidth = $0 }
        .background { ScreenCorner(radius: $corner).ignoresSafeArea() }
        .sensoryFeedback(.impact(flexibility: .soft), trigger: isOpen)
        .onAppear {
            control.open = { settle(true) }
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "openMenu") { Task { try? await Task.sleep(for: .milliseconds(300)); settle(true) } }
            #endif
        }
    }

    private var drag: some Gesture {
        DragGesture(minimumDistance: 6, coordinateSpace: .global)
            .onChanged { follow($0.translation.width) }
            .onEnded { release(fling: $0.predictedEndTranslation.width - $0.translation.width, velocity: $0.velocity.width) }
    }

    private func follow(_ dx: CGFloat) {
        // From where the drag was recognized: the few points the finger moved before that would show as a jump in a slow one.
        if dragStart == nil { dragStart = shift - dx; hideKeyboard() }
        // Follows the finger 1:1, with a little resistance past fully open.
        let raw = (dragStart ?? 0) + dx
        shift = raw > width ? width + (raw - width) * 0.15 : max(0, raw)
    }

    private func release(fling: CGFloat, velocity: CGFloat) {
        dragStart = nil
        settle(fling > 120 ? true : fling < -120 ? false : shift > width / 2, velocity: velocity)
    }

    private func settle(_ open: Bool, velocity: CGFloat = 0) {
        // It covered the bottom of the menu.
        if open { hideKeyboard() }
        isOpen = open
        mounted = true
        let target = open ? width : 0
        let distance = target - shift
        // `.removed`: the default calls it done while the page is still a few points out, and its corners went square there.
        withAnimation(.letGo(velocity: velocity, over: distance), completionCriteria: .removed) { shift = target } completion: {
            if !isOpen { mounted = false }
        }
    }
}

/// Reads the screen's corner radius: a view that fills the window and is concentric with it takes the same one.
private struct ScreenCorner: UIViewRepresentable {
    @Binding var radius: CGFloat
    func makeUIView(context: Context) -> Probe {
        let view = Probe()
        view.cornerConfiguration = .corners(radius: .containerConcentric())
        view.isUserInteractionEnabled = false
        return view
    }
    func updateUIView(_ view: Probe, context: Context) { view.found = { if radius != $0 { radius = $0 } } }

    final class Probe: UIView {
        var found: (CGFloat) -> Void = { _ in }
        override func layoutSubviews() {
            super.layoutSubviews()
            // After this layout pass: changing state inside it isn't allowed.
            Task { [weak self] in
                guard let self, window != nil else { return }
                found(effectiveRadius(corner: .topLeft))
            }
        }
    }
}

@MainActor func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
}

/// A swipe anywhere on a page (rightward, to open the menu) or on the menu (leftward, to close it). UIKit, not a SwiftUI
/// drag: a UIKit pan can refuse to start unless the finger moves that way, so vertical scrolling, taps and horizontal
/// lists keep working as before.
private struct MenuPan: UIGestureRecognizerRepresentable {
    let enabled: Bool
    let opens: Bool
    var below = 0
    var keepers: NSHashTable<UIView>?
    let changed: (CGFloat) -> Void
    let ended: (_ velocity: CGFloat) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }
    func updateUIGestureRecognizer(_ pan: UIPanGestureRecognizer, context: Context) {
        context.coordinator.enabled = enabled
        context.coordinator.opens = opens
        context.coordinator.below = below
        context.coordinator.keepers = keepers
    }
    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        switch pan.state {
        case .changed: if context.coordinator.claims(pan) { changed(pan.translation(in: pan.view).x) }
        case .ended, .cancelled, .failed: if context.coordinator.claimed == true { ended(pan.velocity(in: pan.view).x) }
        default: break
        }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var enabled = true, opens = true, below = 0
        var keepers: NSHashTable<UIView>?
        /// Where the finger came down: by the time the pan begins it has moved on, by more than the translation says.
        private var start = CGPoint.zero
        /// Whether this swipe is the menu's; nil while a closing one hasn't shown which way it goes.
        private(set) var claimed: Bool?
        private weak var scroll: UIGestureRecognizer?
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            start = touch.location(in: nil)
            return true
        }
        /// A closing swipe runs beside the menu's own scrolling until its direction is clear: a thumb's swipe curves, and
        /// its first few points up or down gave the whole of it to the scroll view.
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            guard !opens, other is UIPanGestureRecognizer, other.view is UIScrollView else { return false }
            scroll = other
            return true
        }
        func claims(_ pan: UIPanGestureRecognizer) -> Bool {
            if let claimed { return claimed }
            let t = pan.translation(in: pan.view)
            if abs(t.x) > abs(t.y), abs(t.x) > 8 {
                claimed = true
                pan.setTranslation(.zero, in: pan.view)
                // Lets go of the scroll this swipe had begun.
                scroll?.isEnabled = false; scroll?.isEnabled = true
            } else if abs(t.y) > 30 { claimed = false }
            return claimed == true
        }
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard enabled, let pan = g as? UIPanGestureRecognizer, let view = pan.view else { return false }
            // On the menu either way counts: a rightward drag only stretches it, but left unclaimed it tapped the row under it.
            guard opens else { claimed = nil; scroll = nil; return true }
            let v = pan.velocity(in: view)
            guard v.x > abs(v.y) else { return false }
            claimed = true
            if keepers?.allObjects.contains(where: { $0.window != nil && $0.convert($0.bounds, to: nil).contains(start) }) == true { return false }
            // A horizontal list scrolled away from its start scrolls back first, as in X.
            var hit = view.hitTest(pan.location(in: view), with: nil)
            while let h = hit, h !== view {
                // On a pushed page the swipe goes back instead. Asked of UIKit: not every push is in the tab's path.
                if let nav = h.next as? UINavigationController, nav.viewControllers.count > below + 1 { return false }
                if let s = h as? UIScrollView, s.contentSize.width > s.bounds.width + 1,
                   s.contentOffset.x > -s.adjustedContentInset.left + 1 { return false }
                hit = h.superview
            }
            return true
        }
    }
}

/// The iPad sidebar: Baobao, today's streak and the words learned as in the phone's menu, the tabs and the menu's pages.
struct Sidebar: View {
    enum Item: Hashable { case tab(AppTab), page(MenuPage) }
    @Binding var selection: Item?
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    let due: Int

    var body: some View {
        List(selection: $selection) {
            Group {
                TodayCard()
                LearnedCard()
            }
            .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 12, trailing: 0)).listRowBackground(Color.clear).listRowSeparator(.hidden)
            .selectionDisabled()
            Group {
                Section {
                    ForEach(AppTab.allCases, id: \.self) { t in
                        row(t.title) { Image(uiImage: DockIcon.image(t, active: selection == .tab(t))) }
                            .badge(t == .review ? due : 0)
                            .tag(Item.tab(t))
                    }
                }
                Section {
                    row("Live Translate") { IconView(icon: .translate, size: 28) }.tag(Item.page(.translate))
                    row("Explore") { IconView(icon: .explore, size: 28) }.tag(Item.page(.explore))
                    row("Practice") { IconView(icon: .practice, size: 28) }.tag(Item.page(.practice))
                    row("Radicals") { IconView(icon: .radicals, size: 28) }.tag(Item.page(.radicals))
                    row("Pronunciation") { IconView(icon: .speaker, size: 28) }.tag(Item.page(.pronunciation))
                    row("Saved") { IconView(icon: .bookmark, size: 28) }.tag(Item.page(.saved))
                    row("Stats") { IconView(icon: .chart, size: 28) }.tag(Item.page(.stats))
                    row("Achievements") { IconView(icon: .trophy, size: 28) }.tag(Item.page(.achievements))
                    row("Settings") { IconView(icon: .gear, size: 28) }.tag(Item.page(.settings))
                } header: {
                    HStack {
                        Text("Library").font(.ui(.subheadline, .heavy)).foregroundStyle(Ink.tertiary)
                        Spacer(minLength: 0)
                    }
                }
            }
            // The app's ink, as in the phone menu: the sidebar's own was black, and grey only on the chosen row.
            .foregroundStyle(Ink.label)
        }
        .listStyle(.sidebar)
        // Close together: with the two cards above, the list still scrolls on an 11-inch iPad held sideways.
        .environment(\.defaultMinListRowHeight, 44)
        .contentMargins(.top, 0, for: .scrollContent)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // In the bar, beside the system's button that hides the sidebar: below it, the bar stood empty.
            ToolbarItem(placement: .topBarLeading) {
                HStack(spacing: 10) {
                    LiveMascot(size: 40).offset(y: 40 * mascot.level)
                    MascotName(size: 22).fixedSize()
                }
                .padding(.leading, 8)
                .accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .navigationSplitViewColumnWidth(min: 260, ideal: 300, max: 340)
        .tint(Ink.label)
    }

    // HStack instead of Label: `.listStyle(.sidebar)` overrides `.font(...)` on bare Label/Text rows with SF Pro.
    private func row<I: View>(_ title: String, @ViewBuilder icon: () -> I) -> some View {
        HStack(spacing: 12) {
            icon().frame(width: 32)
            Text(title).font(.ui(.headline, .heavy))
        }
    }
}

/// The picked mascot's name, beside it at the head of the menu.
private struct MascotName: View {
    let size: CGFloat
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao

    var body: some View { Text(mascot.name).font(.display(size, .black)).id(mascot) }
}

/// The phone menu behind the page (the web MobileMenu): the mascot, today's streak and the pages outside the tabs.
private struct MenuPanel: View {
    let close: () -> Void
    let open: (MenuPage) -> Void
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    LiveMascot(mood: .happy, size: 60, waves: true).offset(y: 60 * mascot.level)
                    MascotName(size: 28)
                }
                .padding(.horizontal, 4)
                TodayCard().padding(.top, 16)
                LearnedCard().padding(.top, 16)
                VStack(spacing: 0) {
                    row("Live Translate", "Camera and photos", .translate, .translate)
                    RowLine().padding(.leading, 64).padding(.trailing, 2)
                    row("Explore", "A map of China", .explore, .explore)
                    RowLine().padding(.leading, 64).padding(.trailing, 2)
                    row("Practice", "Games with your words", .practice, .practice)
                    RowLine().padding(.leading, 64).padding(.trailing, 2)
                    row("Radicals", "Parts of characters", .radicals, .radicals)
                    RowLine().padding(.leading, 64).padding(.trailing, 2)
                    row("Pronunciation", "Tones and pinyin", .speaker, .pronunciation)
                    RowLine().padding(.leading, 64).padding(.trailing, 2)
                    row("Saved", "Words you saved", .bookmark, .saved)
                    RowLine().padding(.leading, 64).padding(.trailing, 2)
                    row("Stats", "Study time and progress", .chart, .stats)
                    RowLine().padding(.leading, 64).padding(.trailing, 2)
                    row("Achievements", "Badges you have earned", .trophy, .achievements)
                    RowLine().padding(.leading, 64).padding(.trailing, 2)
                    row("Settings", "Goal, reviews, speech", .gear, .settings)
                }
                .glassCard()
                .padding(.top, 16)
            }
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 16)
            .padding(.top, 20)
            .padding(.bottom, 32)
        }
        .scrollIndicators(.hidden)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Menu")
        .accessibilityAction(.escape, close)
    }

    private func row(_ title: String, _ sub: String, _ icon: Icon, _ page: MenuPage) -> some View {
        Button { open(page) } label: {
            HStack(spacing: 14) {
                IconView(icon: icon, size: 34)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.ui(.headline, .heavy))
                    Text(sub).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 64)
            .contentShape(.rect)
        }
        .buttonStyle(.press)
    }
}

/// Words learned in the chosen course, out of all its words.
private struct LearnedCard: View {
    var body: some View {
        let learned = CardStore.shared.cards.filter { $0.wordId.hasPrefix(Catalog.prefix) }.count
        let total = Catalog.books.reduce(0) { $0 + $1.lessons.reduce(0) { $0 + $1.words.count } }
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                MovingIcon(.words, size: 26)
                Text("Words learned").font(.display(17, .heavy, relativeTo: .headline))
            }
            Text("\(Text("\(learned)").font(.display(28, .bold)).monospacedDigit())\(Text(" / \(total) words").font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary))")
            ProgressBar(value: Double(learned) / Double(max(total, 1)), fill: AnyShapeStyle(Color(hex: Palette.sky))).padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .accessibilityElement(children: .combine)
    }
}
