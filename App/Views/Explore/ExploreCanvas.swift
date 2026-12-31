import SwiftUI

/// The map in the app's own colours: its green and blue, paler, so the pictures and the names stand out; the lands around
/// in the greys of a card.
enum MapInk {
    static let sea = Ink.dyn(0xddf4ff, 0x17303f)
    static let water = Ink.dyn(0x84d8ff, 0x2f86b3)
    static let around = Ink.group
    static let aroundEdge = Ink.cardEdge
    static let land = Ink.dyn(0xdcf7bd, 0x2b4a34)
    static let landEdge = Ink.dyn(0x8fd64f, 0x4f8f3a)
    static let border = Ink.dyn(0xb4e384, 0x47704c)
    static let chosen = Ink.dyn(0xffe88a, 0x75662a)
    static let name = Ink.label
    static let regionName = Ink.dyn(0x43800a, 0xa5dd86)
    static let waterName = Ink.dyn(0x1278ad, 0x84d8ff)
    static let landName = Ink.dyn(0x94600f, 0xffc56b)
}

struct MapCanvas: View {
    let map: ExploreMap
    let model: MapModel
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // Read here, not in the drawing, which doesn't follow changes.
        let camera = model.camera, spots = model.spots, marks = model.marks, floor = model.floor
        // Runs only while something comes, grows or shrinks.
        TimelineView(.animation(paused: !model.moving)) { _ in
        let now = CACurrentMediaTime(), born = model.born
        Canvas { screen, size in
            var c = screen
            guard let camera else { return }
            let k = camera.scale, near = k > 0.14
            let detail = near ? map.close : map.whole
            /// How far a layer has come in between two zooms.
            func shown(_ from: CGFloat, _ to: CGFloat) -> Double { min(1, max(0, (k - from) / (to - from))) }
            c.concatenate(camera.transform)
            func stroke(_ path: Path, _ color: Color, _ width: CGFloat, _ opacity: Double = 1) {
                guard opacity > 0 else { return }
                c.stroke(path, with: .color(color.opacity(opacity)), style: StrokeStyle(lineWidth: width / k, lineCap: .round, lineJoin: .round))
            }
            /// Land stands on a darker lower edge, as the app's cards and buttons do.
            func raise(_ path: Path, _ color: Color, _ by: CGFloat) {
                var c = c
                c.translateBy(x: 0, y: by / k)
                c.fill(path, with: .color(color))
            }
            raise(map.around, MapInk.aroundEdge, 3)
            c.fill(map.around, with: .color(MapInk.around))
            raise(detail.land, MapInk.landEdge, 5)
            c.fill(detail.land, with: .color(MapInk.land))
            for m in marks where m.place.sort == .region {
                if let r = map.regions.first(where: { $0.id == m.place.id }) { c.fill(r.land, with: .color(MapInk.chosen.opacity(min(1, max(0, m.grown(now))))), style: FillStyle(eoFill: true)) }
            }
            // The regions' borders are faint from afar, and under the rivers many of them follow.
            stroke(detail.borders, MapInk.border, 1.2, 0.35 + 0.65 * shown(0.09, 0.18))
            stroke(detail.streams, MapInk.water, 1.2, shown(0.12, 0.2))
            stroke(detail.rivers, MapInk.water, near ? 2 : 1.4)
            c.fill(map.lakes, with: .color(MapInk.water))
            stroke(detail.coast, MapInk.landEdge, 2)

            // Pictures and names keep their size, so they are drawn on the screen and not on the land.
            let view = CGRect(origin: .zero, size: size)
            // `image` is made only if it shows: making all of them held the page back as it opened.
            func put(_ image: @autoclosure () -> Image, _ box: CGRect, at p: CGPoint, _ opacity: Double) {
                let box = box.offsetBy(dx: p.x, dy: p.y)
                guard opacity > 0, box.intersects(view) else { return }
                var c = screen
                c.opacity = opacity
                c.draw(image(), in: box)
            }
            func dot(_ s: CGFloat, at p: CGPoint, _ opacity: Double) {
                let box = CGRect(x: p.x - s / 2, y: p.y - s / 2, width: s, height: s)
                if opacity > 0, box.intersects(view) { Self.dot(screen, box, opacity) }
            }
            /// How far a place has come in since the map opened.
            func come(_ p: Place) -> CGFloat { born[p.id].map { Pop.up(now - $0) } ?? 0 }
            func there(_ s: MapLabels.Spot) -> Double { MapLabels.opacity(0, until: s.place.until, at: k, floor: floor) }
            var small: [(MapLabels.Spot, CGRect)] = []
            @MainActor func draw(_ s: MapLabels.Spot, _ box: CGRect) {
                let p = camera.screen(s.place.at), come = come(s.place)
                if s.place.sort == .city { return dot(box.width * come, at: p, there(s)) }
                guard let art = s.place.art else { return }
                put(art.image(model.pixels(s, box)), box.scaled(come), at: p, s.place.sort == .nature ? MapLabels.opacity(s.pictureFrom, until: s.place.until, at: k, floor: floor) : there(s))
            }
            // The most important last, on top; the small ones over them all, or the big would hide them; then the names.
            for s in spots.reversed() where !marks.contains(where: { $0.place == s.place && $0.grown(now) > 0 }) {
                guard let (box, whole) = MapLabels.picture(s, at: k, floor: floor) else { continue }
                if whole { draw(s, box) } else { small.append((s, box)) }
            }
            for (s, box) in small { draw(s, box) }
            for s in spots.reversed() {
                let out = marks.first { $0.place == s.place }.map { 1 - min(1, max(0, $0.grown(now))) } ?? 1
                put(MapNames.image(s.place, dark: scheme == .dark).0, s.label, at: camera.screen(s.place.at),
                    MapLabels.opacity(s.labelFrom, until: s.place.until, at: k, floor: floor) * min(1, come(s.place)) * out)
            }
            // What was chosen is there at any zoom: it grows out of what stood there, its name on a pill, and shrinks back into it.
            for m in marks {
                let v = m.grown(now), chosen = m.place, p = camera.screen(chosen.at)
                guard v > 0 else { continue }
                let was = spots.first { $0.place == chosen }.flatMap { MapLabels.picture($0, at: k, floor: floor)?.box.width } ?? 0
                if chosen.sort == .city { dot(was + (12 - was) * v, at: p, 1) }
                if let picture = chosen.art {
                    let full = MapLabels.pictureSize(chosen, floor: floor), art = was + (1.25 * MapLabels.grown(k, floor: floor) * full - was) * v
                    put(picture.image(1.25 * MapLabels.growth * full), CGRect(x: -art / 2, y: -art * 88 / 96, width: art, height: art), at: p, 1)
                }
                let (name, size) = MapNames.image(chosen, dark: scheme == .dark, chosen: true)
                let top: CGFloat = chosen.sort == .region ? -size.height / 2 : chosen.art == nil ? 9 : 12
                put(name, CGRect(x: -size.width / 2, y: top, width: size.width, height: size.height).scaled(v), at: p, min(1, v * 1.5))
            }
        }
        }
        .accessibilityHidden(true)
    }

    private static func dot(_ c: GraphicsContext, _ box: CGRect, _ opacity: Double) {
        c.fill(Path(ellipseIn: box), with: .color(Color.white.opacity(opacity)))
        c.fill(Path(ellipseIn: box.insetBy(dx: 1.8, dy: 1.8)), with: .color(Color(hex: Palette.accent).opacity(opacity)))
    }
}

/// Something chosen on the map, or let go: how far it has grown out of its place.
struct Mark {
    let place: Place, on: Bool, from: CGFloat, since: CFTimeInterval
    func grown(_ now: CFTimeInterval) -> CGFloat {
        if on { return from + (1 - from) * Pop.up(now - since) }
        let t = min(1, max(0, (now - since) / 0.25))
        return from * (1 - t * t * (3 - 2 * t))
    }
}

/// From 0 to 1, a little past it and back, in about half a second; at once with Reduce Motion.
enum Pop {
    static let time: CFTimeInterval = 0.6
    @MainActor static var still: Bool { UIAccessibility.isReduceMotionEnabled }
    static func up(_ t: CFTimeInterval) -> CGFloat { t <= 0 ? 0 : t >= time ? 1 : 1 - exp(-10 * t) * cos(11 * t) }
}

extension ExploreArt {
    /// Drawn once at a size and kept.
    @MainActor func image(_ size: CGFloat) -> Image {
        Drawn.image("explore.\(rawValue)", size: size) { c, s in var c = c; c.scaleBy(x: s.width / 96, y: s.height / 96); draw(c) }
    }
}

/// The names on the map, Chinese over Vietnamese, drawn once each: laying out text for every frame of a drag is slow.
@MainActor enum MapNames {
    private static var kept: [String: (Image, CGSize)] = [:]

    // With larger text, up to where names would crowd out the map; the list of places follows it all the way.
    private static var grow: CGFloat { min(1.35, max(1, UIFontMetrics.default.scaledValue(for: 10) / 10)) }
    private static func layout(_ p: Place, pad: CGSize) -> (lines: [(String, UIFont)], sizes: [CGSize], size: CGSize) {
        let big: CGFloat = p.sort == .region ? 16 : p.sort == .nature ? 12.5 : 14.5
        let han = UIFont(name: "LXGW WenKai GB", size: big * grow) ?? .systemFont(ofSize: big * grow)
        let lines = [(p.zh, han), (p.vi, Fonts.uiKit((p.sort == .nature ? 9.5 : 10.5) * grow, .heavy))]
        let sizes = lines.map { ($0.0 as NSString).size(withAttributes: [.font: $0.1]) }
        return (lines, sizes, CGSize(width: ceil(sizes.map(\.width).max()! + 2 * pad.width), height: ceil(sizes[0].height + sizes[1].height - 2 + 2 * pad.height)))
    }
    private static let pad = CGSize(width: 2, height: 1)
    /// Without drawing it: every name is measured as the map opens, few are seen.
    static func size(_ p: Place) -> CGSize { layout(p, pad: pad).size }

    static func image(_ p: Place, dark: Bool, chosen: Bool = false) -> (Image, CGSize) {
        let key = "\(p.id) \(dark) \(chosen) \(grow)"
        if let had = kept[key] { return had }
        let color: Color = switch p.sort {
        case _ where chosen: .white
        case .landmark, .city: MapInk.name
        case .region: MapInk.regionName
        case .nature: p.art == nil ? MapInk.waterName : MapInk.landName
        }
        let trait = UITraitCollection(userInterfaceStyle: dark ? .dark : .light)
        let ink = UIColor(color).resolvedColor(with: trait), halo = UIColor(MapInk.land).resolvedColor(with: trait)
        let pad = chosen ? CGSize(width: 10, height: 5.5) : pad
        let (lines, sizes, size) = layout(p, pad: pad)
        let format = UIGraphicsImageRendererFormat(); format.scale = 3
        let picture = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            if chosen {
                // On its darker edge, as a button.
                let face = CGRect(origin: .zero, size: CGSize(width: size.width, height: size.height - 3))
                UIColor(Palette.edge(Palette.accent)).setFill()
                UIBezierPath(roundedRect: face.offsetBy(dx: 0, dy: 3), cornerRadius: 12).fill()
                UIColor(Color(hex: Palette.accent)).setFill()
                UIBezierPath(roundedRect: face, cornerRadius: 12).fill()
            }
            for stroke in chosen ? [false] : [true, false] {
                var y = pad.height - (chosen ? 1.5 : 0)
                for (line, s) in zip(lines, sizes) {
                    // A rim of the land's colour keeps a name readable over borders and rivers.
                    let look: [NSAttributedString.Key: Any] = stroke ? [.font: line.1, .strokeColor: halo, .strokeWidth: 24] : [.font: line.1, .foregroundColor: ink]
                    (line.0 as NSString).draw(at: CGPoint(x: (size.width - s.width) / 2, y: y), withAttributes: look)
                    y += s.height - 2
                }
            }
        }
        let made = (Image(uiImage: picture), size)
        kept[key] = made
        return made
    }
}
