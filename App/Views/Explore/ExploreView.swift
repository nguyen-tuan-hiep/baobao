import SwiftUI

/// The illustrated map of China. On its own: it reads and writes nothing of the learner's, and time here is not study time
/// (see RootView's clock).
struct ExploreView: View {
    @State private var missing = false
    @State private var model = MapModel()
    @State private var finding = false
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.horizontalSizeClass) private var size
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ZStack {
            MapInk.sea
            if let map = model.map {
                MapCanvas(map: map, model: model)
                    // Settles from a little larger, not smaller: the lands around run off the screen, and would show cut edges.
                    .transition(still ? .opacity : .opacity.combined(with: .scale(scale: 1.12)))
                MapGestures(bounds: map.bounds, model: model)
                    .accessibilityElement()
                    .accessibilityLabel("Map of China")
                    .accessibilityHint("Swipe up or down to zoom. Find places lists everything on the map")
                    .accessibilityAdjustableAction { model.zoom($0 == .increment ? 2 : 0.5) }
                    .accessibilityAction(named: "Find places") { finding = true }
            } else if missing {
                VStack(spacing: 6) {
                    Text("The map can't be opened").font(.display(22))
                    Text("Try installing the app again").font(.ui(.callout)).foregroundStyle(Ink.secondary)
                }
                .foregroundStyle(Ink.label)
            }
        }
        .ignoresSafeArea()
        // On iPad the page is beside the sidebar, as every page is. The map itself keeps its size, or it would jump as the sidebar slides.
        .overlay {
            GeometryReader { g in
                // The inset changes at once; this slides with the sidebar. A phone's notch is no sidebar.
                let inset = g.safeAreaInsets.leading, side = size == .regular && inset > 100 ? inset : 0
                Ink.paper.frame(width: side).animation(still ? nil : .smooth(duration: 0.35), value: side)
                    .frame(maxWidth: .infinity, alignment: .leading).ignoresSafeArea()
            }
            .allowsHitTesting(false)
        }
        .overlay(alignment: .bottom) {
            if model.map != nil {
                HStack {
                    if let kind = model.kind {
                        Button { model.kind = nil } label: {
                            HStack(spacing: 8) { IconView(icon: kind.icon, size: 24); Text(kind.name).font(.ui(.headline)); IconView(icon: .close, size: 14) }
                                .foregroundStyle(Ink.label).padding(.horizontal, 14).frame(height: 48)
                        }
                        .buttonStyle(SoftStyle(radius: 16))
                        .accessibilityLabel("Showing \(kind.name) only")
                        .accessibilityHint("Shows everything again")
                    }
                    Spacer()
                    Button { model.showAll() } label: { IconView(icon: .overview, size: 28).frame(width: 48, height: 48) }
                        .buttonStyle(SoftStyle(radius: 16))
                        .accessibilityLabel("Show the whole map")
                }
                .padding(16)
            }
        }
        .navigationTitle("").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if model.map != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { finding = true } label: { IconView(icon: .search, size: 26) }.accessibilityLabel("Find places")
                }
            }
        }
        .sheet(isPresented: $finding, onDismiss: model.goThere) { PlaceFinder(model: model) }
        .sheet(item: $model.opened) { PlaceSheet(place: $0, region: model.places?.region(of: $0)) }
        .task {
            guard model.map == nil else { return }
            // The land first, at once. Its places take longer: they come once it has settled and the iPhone's menu has closed.
            let map = await Task.detached(priority: .userInitiated) { ExploreMap.shared }.value
            withAnimation(.smooth(duration: 0.35)) { model.map = map }
            missing = map == nil
            async let settled: ()? = try? Task.sleep(for: .seconds(0.3))
            let places = await Task.detached(priority: .userInitiated) { ExplorePlaces.shared }.value
            _ = await settled
            model.places = places
        }
        .onChange(of: scheme, initial: true) { model.dark = scheme == .dark }
        .onDisappear { model.keep() }
    }
}

/// The camera and what moves it, what the map shows, and what was chosen on it.
@MainActor @Observable final class MapModel {
    var map: ExploreMap?
    var places: ExplorePlaces? { didSet { arrange() } }
    var camera: MapCamera?
    /// The scale of the whole country: the farthest zoom.
    var floor: CGFloat = 0 { didSet { if floor != oldValue { arrange() } } }
    private(set) var spots: [MapLabels.Spot] = []
    /// Only landmarks of this kind; cities, regions and nature stay, to find one's way by.
    var kind = MapModel.keptKind { didSet {
        UserDefaults.standard.set(kind?.rawValue, forKey: Self.kindKey)
        if let k = chosen?.kind, kind != nil, k != kind { chosen = nil }
        arrange()
    } }
    var chosen: Place? { didSet { if chosen != oldValue { mark() } } }
    /// What is chosen and what is still shrinking back.
    private(set) var marks: [Mark] = []
    /// Whether anything on the map moves on its own: it is drawn frame by frame only then.
    private(set) var moving = false
    /// When each place came onto the map. One that hasn't isn't drawn yet.
    @ObservationIgnored private(set) var born: [String: CFTimeInterval] = [:]
    @ObservationIgnored var dark = false
    @ObservationIgnored private var end: CFTimeInterval = 0
    @ObservationIgnored private var coming: Task<Void, Never>?
    /// The landmark whose sheet is up. It shrinks back as the sheet goes.
    var opened: Place? { didSet { if opened == nil { chosen = nil } } }
    /// Picked in the list of places, to go to once it has closed.
    @ObservationIgnored var next: Place?
    @ObservationIgnored weak var scroll: MapScroll?
    private static let key = "explore.camera", kindKey = "explore.kind"
    private static var keptKind: Place.Kind? { UserDefaults.standard.string(forKey: kindKey).flatMap(Place.Kind.init) }

    private func arrange() {
        guard let places, floor > 0 else { return }
        spots = MapLabels.arrange(places.all.filter { $0.kind == nil || kind == nil || $0.kind == kind }, floor: floor, size: MapNames.size)
        let here = Set(spots.map(\.place.id))
        born = born.filter { here.contains($0.key) }
        coming?.cancel()
        coming = Task { await come() }
    }

    /// The width a picture is drawn at once and kept: small ones apart, as a big one shrunk that far looks rough.
    func pixels(_ s: MapLabels.Spot, _ box: CGRect) -> CGFloat { box.width <= 26 ? 26 : s.picture!.width * MapLabels.growth }

    /// Brings the places in, the important first, each as soon as it is drawn and a few to a frame, so none holds a frame up.
    /// Then draws ahead what a zoom will bring in.
    private func come() async {
        var began = CACurrentMediaTime(), n = 0
        let new = spots.filter { born[$0.place.id] == nil }
        // What is in sight goes before the rest.
        let near = new.filter { visible($0.place, margin: .zero) }, seen = Set(near.map(\.place.id))
        for s in near + new.filter({ !seen.contains($0.place.id) }) {
            if let k = camera?.scale {
                if let (box, whole) = MapLabels.picture(s, at: k, floor: floor), !whole || s.pictureFrom <= k { _ = s.place.art?.image(pixels(s, box)) }
                if s.labelFrom <= k { _ = MapNames.image(s.place, dark: dark) }
            }
            let now = CACurrentMediaTime()
            born[s.place.id] = Pop.still ? now - Pop.time : now
            move()
            n += 1
            if n == 6 || now - began > 0.005 {
                try? await Task.sleep(for: .milliseconds(16))
                if Task.isCancelled { return }
                (began, n) = (CACurrentMediaTime(), 0)
            }
        }
        try? await Task.sleep(for: .seconds(0.8))
        for s in spots {
            if Task.isCancelled { return }
            if s.place.sort == .landmark { _ = s.place.art?.image(26) }
            if let box = s.picture { _ = s.place.art?.image(box.width * MapLabels.growth) }
            _ = MapNames.image(s.place, dark: dark)
            try? await Task.sleep(for: .milliseconds(4))
        }
    }

    private func mark() {
        let now = CACurrentMediaTime()
        let from = marks.first { $0.place == chosen }?.grown(now) ?? 0
        marks = marks.compactMap { m in
            let v = m.grown(now)
            return m.place == chosen || v <= 0 || Pop.still ? nil : m.on ? Mark(place: m.place, on: false, from: v, since: now) : m
        }
        if let chosen { marks.append(Mark(place: chosen, on: true, from: from, since: Pop.still ? now - Pop.time : now)) }
        move()
    }
    /// Keeps the map drawing until what has just started is done.
    private func move() {
        end = CACurrentMediaTime() + Pop.time + 0.05
        guard !moving else { return }
        moving = true
        Task {
            while case let left = end - CACurrentMediaTime(), left > 0 { try? await Task.sleep(for: .seconds(left)) }
            moving = false
        }
    }

    // MARK: Camera

    /// Where the map was left. Explore's own setting: sync and backups don't carry it.
    @ObservationIgnored lazy var left: MapCamera? = {
        guard let v = UserDefaults.standard.array(forKey: Self.key) as? [Double], v.count == 3, v.allSatisfy(\.isFinite), v[2] > 0 else { return nil }
        return MapCamera(center: CGPoint(x: v[0], y: v[1]), scale: v[2])
    }()
    func keep() {
        guard let camera else { return }
        UserDefaults.standard.set([camera.center.x, camera.center.y, camera.scale].map(Double.init), forKey: Self.key)
    }
    func showAll() { chosen = nil; if let scroll { scroll.fly(to: scroll.overview) } }
    func zoom(_ by: CGFloat) { if let camera { scroll?.zoom(by, about: CGPoint(x: camera.size.width / 2, y: camera.size.height / 2)) } }

    // MARK: Choosing

    /// What was chosen before the last tap.
    @ObservationIgnored private var before: Place?
    /// Opens or approaches what was tapped, once no second tap can make it a zoom.
    @ObservationIgnored private var settling: Task<Void, Never>?

    /// Marks what is under the finger at once.
    func tapped(_ p: CGPoint) {
        guard let map, let camera, settling == nil else { return }
        before = chosen
        settling = Task {
            try? await Task.sleep(for: .seconds(0.3))
            guard !Task.isCancelled else { return }
            settling = nil
            guard let chosen else { return }
            if chosen.sort == .landmark { opened = chosen } else { approach(chosen, time: 0.45) }
        }
        let hit = place(at: p) ?? map.region(at: camera.world(p)).flatMap { r in places?.all.first { $0.id == r.id } }
        guard let hit, hit != chosen || hit.sort == .landmark else { chosen = nil; return }
        chosen = hit
    }
    /// It was the first of two taps, to zoom.
    func unchoose() {
        settling?.cancel()
        settling = nil
        chosen = before
    }

    /// The nearest of what is drawn under a finger. Regions are found by their land; nature is scenery.
    private func place(at p: CGPoint) -> Place? {
        guard let camera else { return nil }
        var best: (Place, CGFloat)?
        for s in spots where s.place.sort == .landmark || s.place.sort == .city {
            let at = camera.screen(s.place.at), picture = MapLabels.picture(s, at: camera.scale, floor: floor)
            func shows(_ from: CGFloat) -> Bool { MapLabels.opacity(from, until: s.place.until, at: camera.scale, floor: floor) > 0.4 }
            let boxes = [shows(0) ? picture?.box : nil, shows(s.labelFrom) ? s.label : nil]
            for case let box? in boxes {
                // Never less than a fingertip; a small one a little less, to leave some land to tap between them.
                let b = box.offsetBy(dx: at.x, dy: at.y), tip: CGFloat = picture?.whole == false ? 28 : 44
                let touch = b.insetBy(dx: min(0, (b.width - tip) / 2), dy: min(0, (b.height - tip) / 2))
                let far = hypot(b.midX - p.x, b.midY - p.y) - (b.contains(p) ? 1000 : 0)
                if touch.contains(p), far < best?.1 ?? .infinity { best = (s.place, far) }
            }
        }
        return best?.0
    }

    /// Closer to a place, but never back out from where the map already is closer.
    private func approach(_ p: Place, time: CFTimeInterval, closer: CGFloat = 1.2) {
        guard let scroll, let camera else { return }
        if p.sort == .region {
            guard let box = map?.regions.first(where: { $0.id == p.id })?.box else { return }
            let fit = scroll.view(of: box, margin: 28)
            if fit.scale > camera.scale * 1.15 || !visible(p) { scroll.fly(to: fit, time: time) }
        } else if camera.scale < closer || !visible(p) {
            scroll.fly(to: scroll.camera(on: p.at, scale: max(closer, camera.scale)), time: time)
        }
    }
    private func visible(_ p: Place, margin: CGSize = CGSize(width: 40, height: 100)) -> Bool { camera.map { CGRect(origin: .zero, size: $0.size).inset(by: UIEdgeInsets(top: 0, left: scroll?.safeAreaInsets.left ?? 0, bottom: 0, right: 0)).insetBy(dx: margin.width, dy: margin.height).contains($0.screen(p.at)) } ?? false }

    /// To what was picked in the list: there, marked, and a landmark's sheet opens on arrival.
    func goThere() {
        guard let p = next, let scroll, let camera else { return }
        next = nil
        if let k = p.kind, kind != nil, kind != k { kind = nil }
        chosen = p
        let time = 0.9
        guard p.sort == .landmark else {
            return approach(p, time: time, closer: p.sort == .city ? 1.2 : 0.3)
        }
        // Zoomed to where its picture and name show on their own, and above the sheet.
        let from = spots.first { $0.place == p }.map { max($0.pictureFrom, $0.labelFrom) } ?? 0
        let scale = min(scroll.maximumZoomScale, max(0.5, from.isFinite ? from * 1.15 : 0))
        scroll.fly(to: scroll.camera(on: CGPoint(x: p.at.x, y: p.at.y + camera.size.height * 0.2 / scale), scale: scale), time: time)
        Task {
            try? await Task.sleep(for: .seconds(UIAccessibility.isReduceMotionEnabled ? 0.1 : time + 0.1))
            if chosen == p, scroll.window != nil { opened = p }
        }
    }
}
