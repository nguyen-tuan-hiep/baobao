import SwiftUI
import AVFoundation
import PhotosUI
import Translation

/// Live Translate: point the camera at Chinese, or pick a photo, and the translation lies over the text. All on the device,
/// nothing kept. Apart from studying: it changes no card, and time here is not study time.
struct TranslateView: View {
    @State private var model = LiveTranslation()
    @State private var picking = false
    @State private var photo: PhotosPickerItem?
    @State private var original = false
    @State private var opened: TextBlock?
    @State private var listing = false
    /// The zoom a pinch began at.
    @State private var pinched: CGFloat?
    /// The iPhone's tab bar is open, and the camera's buttons are above it.
    @State private var tabs = false
    /// The still picture is zoomed in: a finger then moves it about.
    @State private var zoomed = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.horizontalSizeClass) private var width
    @Environment(\.accessibilityReduceMotion) private var reduce

    /// What the page is busy with: as it changes the last work is cancelled, and the camera let go.
    private struct Work: Hashable { var still: UUID?, script: String?, awake: Bool }

    var body: some View {
        let live = model.still == nil, translator = model.translator
        // The camera's picture fills the page; a photo, and no picture at all, lie on paper like everywhere else.
        let full = model.still?.frozen ?? (model.camera == .running)
        ZStack {
            full ? Color.black : Ink.paper
            picture
            if live, let trouble { Trouble(text: trouble, settings: model.camera == .denied) { picking = true } }
        }
        // Nothing scrolls here, but the bar draws in and opens under the same swipes as on the pages that do.
        .gesture(ScrollPan { if let up = $0, compact, model.still == nil || !zoomed { tabs = up } })
        // Up and down to the screen's edges; sideways it keeps clear of the iPad's sidebar.
        .ignoresSafeArea(edges: .vertical)
        .overlay(alignment: .top) { languages.padding(.top, 8) }
        .overlay(alignment: .bottom) {
            ZStack(alignment: .bottom) {
                VStack(spacing: 12) {
                    notice.frame(maxWidth: 460)
                    controls
                }
                .padding(.bottom, tabs ? 74 : 0)
                if compact { TabDock(open: $tabs) }
            }
            // Where the system's bar stands, open and drawn in.
            .padding(.horizontal, !compact ? 16 : tabs ? 21 : 28).padding(.bottom, !compact ? 10 : tabs ? 21 : 28)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .ignoresSafeArea(edges: compact ? .bottom : [])
            // Springs open; a bounce on the way in would squeeze the round one out of shape.
            .animation(reduce ? nil : tabs ? .bouncy(duration: 0.45, extraBounce: 0.03) : .smooth(duration: 0.38), value: tabs)
            .animation(reduce ? nil : .smooth(duration: 0.25), value: translator.state)
        }
        // Drawn in again by itself, or at once by anything done on the page. Not under VoiceOver, which takes longer to find a tab.
        .task(id: tabs) {
            guard tabs, !UIAccessibility.isVoiceOverRunning else { return }
            try? await Task.sleep(for: .seconds(4))
            if !Task.isCancelled { tabs = false }
        }
        .toolbarVisibility(compact ? .hidden : .automatic, for: .tabBar)
        .navigationTitle("").navigationBarTitleDisplayMode(.inline)
        // The clock too: white over the picture. On iPad it stands over the sidebar.
        .toolbarColorScheme(full && width != .regular ? .dark : nil, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if !live {
                    Button { listing = true } label: { IconView(icon: .page, size: 26).frame(width: 40, height: 44) }
                        .accessibilityLabel("All the text").disabled(model.blocks.isEmpty)
                } else if model.hasTorch, model.camera == .running {
                    Button { model.toggleTorch() } label: {
                        IconView(icon: model.torch ? .torch : .torchOff, size: 26).frame(width: 40, height: 44)
                    }
                    .accessibilityLabel("Flashlight").accessibilityValue(model.torch ? "On" : "Off")
                }
            }
        }
        // Not asleep while inactive: the camera's own question, and the system's download sheet, make the app that.
        .task(id: Work(still: model.still?.id, script: live ? nil : translator.source.id, awake: live && phase != .background)) {
            if !live { await model.readStill() } else if phase != .background { await model.live() }
        }
        .task(id: translator.pair) { await model.prepare() }
        // A download goes on after its sheet is closed, or from Settings: looked for until it is in.
        .task(id: translator.state == .needsDownload && phase == .active) {
            while !Task.isCancelled, translator.state == .needsDownload, phase == .active {
                try? await Task.sleep(for: .seconds(4))
                if !Task.isCancelled { await translator.check(); model.translateMissing() }
            }
        }
        .translationTask(translator.download) { await translator.fetch(with: $0); model.translateMissing() }
        .photosPicker(isPresented: $picking, selection: $photo, matching: .images)
        .task(id: photo) {
            guard let picked = photo else { return }
            if let data = try? await picked.loadTransferable(type: Data.self) { await model.open(data) } else if !Task.isCancelled { model.cantOpen() }
            // So the same photo can be picked again.
            if !Task.isCancelled { photo = nil }
        }
        .onChange(of: opened != nil || listing || picking) { model.resting = $1 }
        .sheet(item: $opened) { TextSheet(block: $0, translator: translator) }
        .sheet(isPresented: $listing) { AllText(blocks: model.blocks, translator: translator) }
    }

    private var compact: Bool { width != .regular }

    // MARK: The picture

    private var picture: some View {
        GeometryReader { g in
            if let still = model.still {
                Zoomable(zoomed: $zoomed) {
                    ZStack {
                        Image(decorative: still.image, scale: 1).resizable().aspectRatio(contentMode: still.frozen ? .fill : .fit)
                            .frame(width: g.size.width, height: g.size.height).clipped()
                        overlay(PictureFit(model.size, in: g.size, fills: still.frozen), g.size.width)
                    }
                }
                .id(still.id)
            } else {
                CameraPreview(camera: model.source).accessibilityHidden(true).opacity(model.camera == .running ? 1 : 0)
                let fit = PictureFit(model.size, in: g.size, fills: true)
                if model.camera == .running { overlay(fit, g.size.width).modifier(Riding(model: model, fit: fit)) }
            }
        }
        .clipped()
        .contentShape(.rect)
        .simultaneousGesture(TapGesture().onEnded { tabs = false })
        .simultaneousGesture(MagnifyGesture().onChanged { v in
            tabs = false
            guard model.still == nil, model.camera == .running else { return }
            let from = pinched ?? model.zoom
            pinched = from
            model.zoom(to: from * v.magnification)
        }.onEnded { _ in pinched = nil })
    }

    private func overlay(_ fit: PictureFit, _ width: CGFloat) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(model.blocks) { b in
                BlockCover(block: b, fit: fit, width: width, original: original || model.translator.state != .ready) { opened = b }
                    .equatable()
                    // Only comes and goes softly: words sliding to their new places can't be read.
                    .transaction { $0.animation = nil }
                    .transition(.opacity)
            }
        }
        .animation(reduce ? nil : .linear(duration: 0.2), value: model.blocks.map(\.id))
        .accessibilityElement(children: .contain)
    }

    // MARK: What lies over it

    private var languages: some View {
        let t = Bindable(model.translator)
        return HStack(spacing: 4) {
            Menu {
                Picker("From", selection: t.source) { ForEach(Translator.sources) { Text("Chinese, \($0.name)").tag($0) } }
            } label: { MenuValue(text: model.translator.source.name).padding(.leading, 16).padding(.trailing, 8).frame(minHeight: 44) }
                .accessibilityLabel("From Chinese, \(model.translator.source.name)")
            Glyph("arrow", size: 14).foregroundStyle(Ink.secondary)
            Menu {
                Picker("Into", selection: t.target) {
                    // The one chosen stays in the list even if it can't be had: the notice says why.
                    ForEach(Translator.targets.filter { !model.translator.missing.contains($0.id) || $0 == model.translator.target }) { Text($0.name).tag($0) }
                }
            } label: { MenuValue(text: model.translator.target.name).padding(.leading, 8).padding(.trailing, 16).frame(minHeight: 44) }
                .accessibilityLabel("Into \(model.translator.target.name)")
        }
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    /// Why the camera shows nothing.
    private var trouble: String? {
        switch model.camera {
        case .denied: "Baobao may not use the camera. Allow it in Settings, or pick a photo."
        case .unavailable: "There is no camera here. Pick a photo instead."
        case .interrupted(let why): why
        case .off, .running: nil
        }
    }

    @ViewBuilder private var notice: some View {
        let t = model.translator
        switch t.state {
        case .needsDownload, .downloading:
            let busy = t.state == .downloading
            card {
                Text(t.problem ?? "Chinese and \(t.target.name) are downloaded once. After that it works offline.")
                Button(busy ? "Downloading…" : "Download") { t.askDownload() }.buttonStyle(.inkPillFull).disabled(busy).opacity(busy ? 0.6 : 1)
            }
        case .unsupported:
            card {
                Text("\(t.source.name) Chinese can't be translated into \(t.target.name) on this device. Tap a text to read and hear it.")
            }
        case .checking, .ready:
            if let status {
                Text(status).font(.ui(.footnote, .bold)).foregroundStyle(Ink.label).multilineTextAlignment(.center)
                    .padding(.horizontal, 16).padding(.vertical, 9)
                    .glassEffect(.regular, in: .capsule)
                    .accessibilityAddTraits(.updatesFrequently)
            }
        }
    }

    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        VStack(spacing: 12, content: content)
            .font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.label).multilineTextAlignment(.center)
            .padding(16).frame(maxWidth: .infinity)
            // Mostly the card's own colour: glass this large stays light over a dark picture, and its text with it.
            .glassEffect(.regular.tint(Ink.card.opacity(0.7)), in: .rect(cornerRadius: 28, style: .continuous))
    }

    private var status: String? {
        if let p = model.problem { return p }
        guard model.still != nil || model.camera == .running else { return nil }
        if model.reading { return model.still == nil ? "Point the camera at Chinese text" : "Reading…" }
        if model.blocks.isEmpty { return model.still == nil ? "No Chinese text in view" : "No Chinese text in this picture" }
        return !original && model.blocks.allSatisfy { $0.translation == nil } ? "Translating…" : nil
    }

    /// One piece of glass, as tall as the tab bar below and with the app's icons in it like there.
    private var controls: some View {
        let live = model.still == nil, off = live && model.camera != .running
        return HStack(spacing: 0) {
            control(.photo, "Pick a photo") { picking = true }
            control(live ? .freeze : .camera, live ? "Freeze the picture" : "Back to the camera") { if live { model.freeze() } else { model.resume() } }
                .disabled(off).opacity(off ? 0.4 : 1)
            control(original ? .translate : .original, original ? "Show the translation" : "Show the original") { original.toggle() }
        }
        .padding(.horizontal, 6)
        .glassEffect(.regular.interactive(), in: .capsule)
    }

    private func control(_ icon: Icon, _ name: String, _ act: @escaping () -> Void) -> some View {
        Button { tabs = false; act() } label: { IconView(icon: icon, size: 29).frame(width: 66, height: compact ? 48 : 56).contentShape(.rect) }
            .buttonStyle(.pressSmall)
            .accessibilityLabel(name)
    }
}

/// The iPhone's tab bar, drawn in to one tab as the system does on scrolling, with room between its ends for the page's own
/// buttons. The system's own can't be told to draw in, so this page hides it and shows this one: a single glass that stretches.
private struct TabDock: View {
    @Binding var open: Bool
    @Environment(\.tab) private var tab
    @Environment(\.due) private var due
    @Environment(\.selectTab) private var selectTab
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        // Search stands apart at the other end.
        let kept = tab == .search ? .home : tab, height: CGFloat = open ? 62 : 48
        HStack(spacing: 8) {
            HStack(spacing: 0) {
                ForEach(AppTab.allCases.filter { $0 != .search }, id: \.self) { t in
                    Button { if open { go(t) } else { open = true } } label: {
                        IconView(icon: t.drawing, size: open && t == tab ? 32 : 27)
                            .overlay(alignment: .topTrailing) { if t == .review, due > 0, open { badge } }
                            .frame(maxWidth: open || t == kept ? .infinity : 0, maxHeight: .infinity)
                            .background { Capsule().fill(Ink.label.opacity(open && t == tab ? 0.1 : 0)) }
                            .contentShape(.rect)
                    }
                    .buttonStyle(.pressSmall)
                    .opacity(open || t == kept ? 1 : 0)
                    .allowsHitTesting(open || t == kept).accessibilityHidden(!open && t != kept)
                    .accessibilityLabel(open ? t.title : "Tab Bar").accessibilityHint(open ? "" : "Shows all the tabs")
                    .accessibilityAddTraits(open && t == tab ? .isSelected : [])
                }
            }
            .padding(open ? 4 : 0)
            .frame(maxWidth: open ? .infinity : 48).frame(height: height)
            .clipShape(.capsule)
            .glassEffect(.regular.interactive(), in: .capsule)
            if !open { Spacer(minLength: 0) }
            Button { go(.search) } label: { IconView(icon: .search, size: 27).frame(width: height, height: height).contentShape(.circle) }
                .buttonStyle(.pressSmall)
                .glassEffect(.regular.interactive(), in: .circle)
                .accessibilityLabel(AppTab.search.title)
        }
    }

    /// The tab this page lies on goes back to its own first page, as in the system's bar.
    private func go(_ t: AppTab) { if t == tab { dismiss() } else { selectTab(t) } }

    private var badge: some View {
        Text("\(due)").font(.ui(.caption2, .bold)).monospacedDigit().foregroundStyle(.white)
            .padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18)
            .background(.red, in: .capsule).fixedSize().offset(x: 10, y: -6)
            .accessibilityHidden(true)
    }
}

/// Carries the translations along with the camera's picture, from frame to frame. Apart, so that only this is done anew each time.
private struct Riding: ViewModifier {
    let model: LiveTranslation
    let fit: PictureFit
    func body(content: Content) -> some View {
        let m = model.motion
        content.scaleEffect(m.scale, anchor: .topLeading)
            .offset(x: fit.origin.x * (1 - m.scale) + m.x * fit.scale, y: fit.origin.y * (1 - m.scale) + m.y * fit.scale)
    }
}

/// In place of the picture when there is no camera to be had.
private struct Trouble: View {
    let text: String
    let settings: Bool
    let pick: () -> Void
    @Environment(\.openURL) private var openURL
    var body: some View {
        VStack(spacing: 16) {
            LiveMascot(mood: .sad, size: 96)
            Text(text).font(.ui(.headline, .bold)).foregroundStyle(Ink.label).multilineTextAlignment(.center)
            if settings { Button("Open Settings") { if let u = URL(string: UIApplication.openSettingsURLString) { openURL(u) } }.buttonStyle(.inkPill) }
            else { Button("Pick a photo", action: pick).buttonStyle(.inkPill) }
        }
        .padding(.horizontal, 32).frame(maxWidth: 420)
    }
}

/// The camera's picture, drawn by the system straight from the camera.
private struct CameraPreview: UIViewRepresentable {
    let camera: Camera
    final class Preview: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
    }
    func makeUIView(context: Context) -> Preview {
        let v = Preview()
        camera.attach(v.layer as! AVCaptureVideoPreviewLayer)
        return v
    }
    func updateUIView(_ view: Preview, context: Context) {}
}

/// Lets a picture be pinched larger where the fingers are, and moved about, as in Photos: the system's own scroll view,
/// so that nothing is laid out while it moves. Twice tapped, it comes closer there, or goes back.
private struct Zoomable<Content: View>: UIViewRepresentable {
    @Binding var zoomed: Bool
    @ViewBuilder let content: Content

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> Scroller { Scroller(context.coordinator) }
    func updateUIView(_ view: Scroller, context: Context) {
        context.coordinator.zoomed = $zoomed
        context.coordinator.host.rootView = Sharpened(zoom: context.coordinator.zoom, content: content)
    }

    struct Sharpened: View {
        let zoom: Zoom
        let content: Content?
        var body: some View { content.environment(\.sharpness, zoom.sharpness) }
    }

    final class Coordinator: NSObject, UIScrollViewDelegate {
        let zoom = Zoom()
        lazy var host = UIHostingController(rootView: Sharpened(zoom: zoom, content: nil))
        var zoomed: Binding<Bool>?

        func viewForZooming(in view: UIScrollView) -> UIView? { host.view }
        /// Pinched smaller than the page, it stays in the middle until it springs back.
        func scrollViewDidZoom(_ view: UIScrollView) {
            host.view.center = CGPoint(x: max(view.contentSize.width, view.bounds.width) / 2, y: max(view.contentSize.height, view.bounds.height) / 2)
        }
        func scrollViewDidEndZooming(_ view: UIScrollView, with: UIView?, atScale scale: CGFloat) {
            // Sharp only so far: the words take memory.
            zoom.sharpness = min(2.5, max(1, scale))
            zoomed?.wrappedValue = scale > 1.01
        }
        @objc func twice(_ tap: UITapGestureRecognizer) {
            guard let view = tap.view as? UIScrollView else { return }
            if view.zoomScale > 1.01 { return view.setZoomScale(1, animated: true) }
            let at = tap.location(in: host.view), size = CGSize(width: view.bounds.width / 2.5, height: view.bounds.height / 2.5)
            view.zoom(to: CGRect(x: at.x - size.width / 2, y: at.y - size.height / 2, width: size.width, height: size.height), animated: true)
        }
    }

    final class Scroller: UIScrollView {
        private var page = CGSize.zero
        private let picture: UIView

        init(_ c: Coordinator) {
            picture = c.host.view
            super.init(frame: .zero)
            c.host.safeAreaRegions = []
            picture.backgroundColor = .clear
            addSubview(picture)
            delegate = c
            maximumZoomScale = 6
            contentInsetAdjustmentBehavior = .never
            showsVerticalScrollIndicator = false; showsHorizontalScrollIndicator = false
            // No blur under the bars: it is done anew with every move.
            topEdgeEffect.isHidden = true; bottomEdgeEffect.isHidden = true
            let twice = UITapGestureRecognizer(target: c, action: #selector(Coordinator.twice))
            twice.numberOfTapsRequired = 2
            addGestureRecognizer(twice)
        }
        required init?(coder: NSCoder) { fatalError() }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard page != bounds.size else { return }
            // Another size (the iPad turned): from the whole picture again.
            page = bounds.size
            zoomScale = 1
            picture.frame = CGRect(origin: .zero, size: page)
            contentSize = page
        }
    }
}

/// How finely words are drawn: finer once the fingers let go of a picture made larger.
@MainActor @Observable private final class Zoom { var sharpness: CGFloat = 1 }
private extension EnvironmentValues { @Entry var sharpness: CGFloat = 1 }

/// Written larger and shown smaller, in the same place: sharp when the picture is made larger. Apart, so that only this is done anew.
private struct Words: View {
    let text: String
    let font: CGFloat
    let size: CGSize
    let alignment: TextAlignment
    @Environment(\.sharpness) private var k
    var body: some View {
        Text(text).font(Font(Typeset.font(font * k))).multilineTextAlignment(alignment)
            .frame(width: size.width * k, height: size.height * k, alignment: alignment == .center ? .center : .leading)
            .scaleEffect(1 / k)
            .frame(width: size.width, height: size.height)
    }
}

// MARK: - Over the text

/// Covers a block with its translation, on the colour it is printed on; without one, or to see the original, only outlines it.
/// Tapped, it tells more.
struct BlockCover: View, Equatable {
    let block: TextBlock
    let fit: PictureFit
    /// How wide the page is: a cover stays on it.
    let width: CGFloat
    let original: Bool
    let open: () -> Void
    @Environment(\.dynamicTypeSize) private var type

    /// Fitting the words takes time: not again while nothing of theirs has changed.
    nonisolated static func == (a: Self, b: Self) -> Bool { a.block == b.block && a.fit == b.fit && a.width == b.width && a.original == b.original }

    var body: some View {
        let box = CGSize(width: block.box.size.width * fit.scale, height: block.box.size.height * fit.scale)
        let shown = original ? nil : block.translation
        let set = shown.map { Typeset.fit($0, in: box, line: block.lineHeight * fit.scale, vertical: block.vertical, smallest: Self.smallest(type)) }
        let size = set?.size ?? CGSize(width: box.width + 6, height: box.height + 6)
        let shape = RoundedRectangle(cornerRadius: min(8, size.height / 4), style: .continuous)
        // A longer one grows away from where the text begins.
        let extra = block.vertical ? 0 : (size.width - box.width) / 2 - 3, turn = abs(block.box.angle) < 0.035 ? 0 : block.box.angle
        let at = fit.place(block.box.center), x = at.x + extra * cos(turn)
        // Not a Button: a page full of them would take the two fingers that zoom.
        Group {
            ZStack {
                if let shown, let set {
                    let p = block.paper
                    shape.fill(Color(red: Double(p.x), green: Double(p.y), blue: Double(p.z)))
                    Words(text: shown, font: set.font, size: CGSize(width: size.width - 6, height: size.height), alignment: block.vertical ? .center : .leading)
                        .foregroundStyle(p.brightness > 0.5 ? Color.black : .white)
                } else {
                    shape.fill(Color(hex: Palette.sky).opacity(0.1))
                    shape.strokeBorder(Color(hex: Palette.sky), lineWidth: 1.5)
                }
            }
            .frame(width: size.width, height: size.height)
            // Small print still takes a finger.
            .contentShape(Rectangle().inset(by: min(0, (size.height - 36) / 2)))
        }
        .onTapGesture(perform: open)
        .rotationEffect(.radians(turn))
        // One that reached in from the edge grew out over it.
        .position(x: extra > 0 ? max(at.x - extra, min(x, width - 8 - size.width / 2)) : x, y: at.y + extra * sin(turn))
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel(block.translation.map { "\($0). \(block.text)" } ?? block.text)
        .accessibilityHint("Shows the words in it")
    }

    private static func smallest(_ type: DynamicTypeSize) -> CGFloat {
        min(20, UIFontMetrics(forTextStyle: .footnote).scaledValue(for: 11, compatibleWith: UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(type))))
    }
}

/// How large a translation is written to fit where the text was.
enum Typeset {
    /// Its sizes are the picture's, so Dynamic Type only raises the smallest.
    static func font(_ size: CGFloat) -> UIFont { Fonts.uiKit(size, .bold) }

    /// As large as the text it covers if there is room, else smaller; then wider, and last taller.
    static func fit(_ text: String, in box: CGSize, line: CGFloat, vertical: Bool, smallest: CGFloat) -> (font: CGFloat, size: CGSize) {
        let largest = max(smallest, min(line * 0.74, 64))
        // A little over the edge: strokes reach out of the box they are read in.
        let over = max(4, line * 0.14)
        // Words don't fit in the width of a column of characters.
        let wide = max(box.width, min(box.width * 1.7, 260), vertical ? min(150, box.height) : 0)
        // A paragraph has others above and below it: smaller rather than over them, and zoomed in it is large again.
        let crowded = !vertical && box.height > line * 1.7, smallest = crowded ? smallest * 0.6 : smallest
        // A word is as much wider as it is larger: measured once. One too long for the line would be broken in two.
        let word = text.split(separator: " ").map { ($0 as NSString).size(withAttributes: [.font: font(20)]).width }.max() ?? 0
        let steps = largest > smallest ? Int(log(smallest / largest) / log(0.93)) : 0
        for width in vertical ? [wide] : crowded ? [box.width] : [box.width, wide] {
            // Halved each time rather than one after another: a page of paragraphs is set at once.
            var low = 0, high = steps, best: (CGFloat, CGSize)?
            while low <= high {
                let step = (low + high) / 2, size = largest * pow(0.93, CGFloat(step))
                let need = word * size / 20 > width + 1 ? nil : measure(text, size, width)
                if let need, need.height <= box.height + 4, need.width <= width + 1 { best = (size, need); high = step - 1 } else { low = step + 1 }
            }
            if let (size, need) = best {
                return (size, CGSize(width: (vertical ? max(box.width, need.width + 8) : width) + 6, height: max(box.height, need.height) + over))
            }
        }
        let last = crowded ? box.width : max(wide, 60), need = measure(text, smallest, last)
        return (smallest, CGSize(width: last + 6, height: max(box.height, need.height) + over))
    }

    private static func measure(_ text: String, _ size: CGFloat, _ width: CGFloat) -> CGSize {
        let all = (text as NSString).boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude),
                                                  options: [.usesLineFragmentOrigin, .usesFontLeading], attributes: [.font: font(size)], context: nil)
        return CGSize(width: all.width.rounded(.up), height: all.height.rounded(.up))
    }

    #if DEBUG
    static func selfCheck() {
        let small = fit("Ngày mai tôi muốn đến thư viện học bài.", in: CGSize(width: 300, height: 30), line: 30, vertical: false, smallest: 11)
        assert(small.font < 30 * 0.74 && small.font >= 11 && small.size.height <= 36, "Typeset: one line \(small)")
        let long = fit(String(repeating: "một câu dài ", count: 20), in: CGSize(width: 60, height: 20), line: 20, vertical: false, smallest: 11)
        assert(long.font == 11 && long.size.height > 40, "Typeset: grows \(long)")
        let column = fit("Ánh trăng sáng trước giường", in: CGSize(width: 24, height: 200), line: 24, vertical: true, smallest: 11)
        assert(column.size.width > 60, "Typeset: column \(column)")
    }
    #endif
}
