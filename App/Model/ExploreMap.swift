import SwiftUI

/// Where a place falls on Explore's flat map: Albers' equal-area cone, for a country much wider than it is tall. Regions keep
/// their true sizes beside each other; north leans over toward the far east and west. In kilometres, x to the right and y
/// down, from 105°E 36°N.
enum Albers {
    private static let radius = 6371.0088, middle = 105.0
    private static let south = 25 * Double.pi / 180, north = 47 * Double.pi / 180, origin = 36 * Double.pi / 180
    private static let n = (sin(south) + sin(north)) / 2
    private static let c = cos(south) * cos(south) + 2 * n * sin(south)
    private static let r0 = reach(origin)
    private static func reach(_ latitude: Double) -> Double { radius * max(0, c - 2 * n * sin(latitude)).squareRoot() / n }

    static func point(longitude: Double, latitude: Double) -> CGPoint {
        let r = reach(latitude * .pi / 180), a = n * (longitude - middle) * .pi / 180
        return CGPoint(x: r * sin(a), y: r * cos(a) - r0)
    }
    static func place(at p: CGPoint) -> (longitude: Double, latitude: Double) {
        let y = p.y + r0, k = hypot(p.x, y) * n / radius
        return (middle + atan2(p.x, y) / n * 180 / .pi, asin(min(1, max(-1, (c - k * k) / (2 * n)))) * 180 / .pi)
    }
}

/// What part of the map is on screen. Every layer is drawn through it.
struct MapCamera: Equatable {
    /// The map's point in the middle of the screen.
    var center: CGPoint
    /// Points on screen to a kilometre.
    var scale: CGFloat
    var size: CGSize = .zero

    var transform: CGAffineTransform {
        CGAffineTransform(translationX: size.width / 2, y: size.height / 2).scaledBy(x: scale, y: scale).translatedBy(x: -center.x, y: -center.y)
    }
    func screen(_ p: CGPoint) -> CGPoint { p.applying(transform) }
    func world(_ p: CGPoint) -> CGPoint { p.applying(transform.inverted()) }

    /// Zoomed so that what is under `p` on screen stays there.
    func zoomed(to new: CGFloat, about p: CGPoint) -> MapCamera {
        let w = world(p)
        return MapCamera(center: CGPoint(x: w.x - (p.x - size.width / 2) / new, y: w.y - (p.y - size.height / 2) / new), scale: new, size: size)
    }
    /// On the way to another camera, `t` from 0 to 1. One point of the screen stands still throughout, so a double tap
    /// zooms on what was tapped.
    func toward(_ to: MapCamera, _ t: CGFloat) -> MapCamera {
        let s = scale * pow(to.scale / scale, t)
        let k = abs(to.scale / scale - 1) < 0.001 ? t : (1 / scale - 1 / s) / (1 / scale - 1 / to.scale)
        return MapCamera(center: CGPoint(x: center.x + (to.center.x - center.x) * k, y: center.y + (to.center.y - center.y) * k), scale: s, size: size)
    }
}

/// Explore's geography, projected once. Built from Natural Earth by scripts/build-explore-map.py; it has nothing to do with
/// the course or the learner's progress.
struct ExploreMap: Sendable {
    /// The same lines simplified for the whole country and for close up.
    struct Detail: Sendable { var land = Path(), coast = Path(), borders = Path(), rivers = Path(), streams = Path(), brooks = Path() }
    private(set) var whole = Detail(), close = Detail()
    private(set) var around = Path(), lakes = Path()
    /// A province, municipality or autonomous region. `at` is well inside it, for its name.
    struct Region: Sendable { let id, zh, en, vi: String, at: CGPoint, land: Path, box: CGRect }
    private(set) var regions: [Region] = []
    func region(at p: CGPoint) -> Region? { regions.first { $0.box.contains(p) && $0.land.contains(p, eoFill: true) } }
    /// A city, prefecture or county inside a province; municipalities, Hong Kong and Macau have none. `type` as in explore-areas.tsv.
    struct Area: Sendable { let id, region, zh, pinyin, en, vi, type: String, at: CGPoint, land: Path, box: CGRect }
    private(set) var areas: [Area] = []
    /// The borders between a province's areas.
    private(set) var inner = Path()
    func area(at p: CGPoint) -> Area? { areas.first { $0.box.contains(p) && $0.land.contains(p, eoFill: true) } }
    var bounds: CGRect { whole.land.boundingRect }

    /// Nil if the file is missing or damaged.
    static let shared: ExploreMap? = {
        guard let url = Bundle.main.url(forResource: "explore-map", withExtension: "json"), let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else { return nil }
        return ExploreMap(file)
    }()

    fileprivate struct File: Decodable {
        /// `k`: "in" between two regions, "out" the country's edge, "far" other countries', "area" inside a region. `c` whole, `f` close up;
        /// thousandths of a degree, longitude then latitude.
        struct Arc: Decodable { let k: String, c: [Int], f: [Int]? }
        struct Region: Decodable { let id, zh, en, vi: String, at: [Int], rings: [[Int]] }
        struct Area: Decodable { let id, region, zh, pinyin, en, vi, type: String, at: [Int], rings: [[Int]] }
        struct River: Decodable { let rank: Double, c: [Int], f: [Int] }
        struct Lake: Decodable { let f: [Int] }
        let arcs: [Arc], regions: [Region], areas: [Area], around: [[Int]], rivers: [River], lakes: [Lake]
    }

    private init(_ file: File) {
        func points(_ flat: [Int]) -> [CGPoint] {
            stride(from: 0, to: flat.count - 1, by: 2).map { Albers.point(longitude: Double(flat[$0]) / 1000, latitude: Double(flat[$0 + 1]) / 1000) }
        }
        func detail(_ lines: [[CGPoint]], rivers: [[CGPoint]]) -> Detail {
            var d = Detail()
            for r in file.regions { for ring in r.rings { Self.add(ring, of: lines, to: &d.land) } }
            for (arc, line) in zip(file.arcs, lines) {
                if arc.k == "in" { d.borders.addLines(line) } else if arc.k == "out" { d.coast.addLines(line) }
            }
            for (river, line) in zip(file.rivers, rivers) { if river.rank <= 4 { d.rivers.addLines(line) } else if river.rank <= 6 { d.streams.addLines(line) } else { d.brooks.addLines(line) } }
            return d
        }
        let coarse = file.arcs.map { points($0.c) }
        whole = detail(coarse, rivers: file.rivers.map { points($0.c) })
        let fine = file.arcs.map { points($0.f ?? $0.c) }
        close = detail(fine, rivers: file.rivers.map { points($0.f) })
        regions = file.regions.map { r in
            var land = Path()
            for ring in r.rings { Self.add(ring, of: fine, to: &land) }
            return Region(id: r.id, zh: r.zh, en: r.en, vi: r.vi, at: points(r.at)[0], land: land, box: land.boundingRect)
        }
        areas = file.areas.map { a in
            var land = Path()
            for ring in a.rings { Self.add(ring, of: fine, to: &land) }
            return Area(id: a.id, region: a.region, zh: a.zh, pinyin: a.pinyin, en: a.en, vi: a.vi, type: a.type, at: points(a.at)[0], land: land, box: land.boundingRect)
        }
        for (arc, line) in zip(file.arcs, fine) where arc.k == "area" { inner.addLines(line) }
        for ring in file.around { Self.add(ring, of: coarse, to: &around) }
        for lake in file.lakes { lakes.addLines(points(lake.f)); lakes.closeSubpath() }
    }

    /// A ring is a chain of arcs; one written as ~i runs backward.
    private static func add(_ ring: [Int], of lines: [[CGPoint]], to path: inout Path) {
        path.addLines(ring.flatMap { $0 >= 0 ? lines[$0] : lines[~$0].reversed() })
        path.closeSubpath()
    }

    #if DEBUG
    static func selfCheck() {
        for (lon, lat) in [(73.6, 39.4), (116.397, 39.916), (134.7, 48.3), (109.5, 18.2), (105, 36)] {
            let back = Albers.place(at: Albers.point(longitude: lon, latitude: lat))
            assert(abs(back.longitude - lon) < 1e-9 && abs(back.latitude - lat) < 1e-9, "projected there and back")
        }
        let beijing = Albers.point(longitude: 116.397, latitude: 39.916), shanghai = Albers.point(longitude: 121.474, latitude: 31.23)
        assert(abs(hypot(beijing.x - shanghai.x, beijing.y - shanghai.y) - 1068) < 25, "Beijing to Shanghai")

        let a = MapCamera(center: beijing, scale: 0.1, size: CGSize(width: 400, height: 800)), tap = CGPoint(x: 90, y: 610), under = a.world(tap)
        let b = a.zoomed(to: 0.4, about: tap)
        for t in [0, 0.3, 0.8, 1] as [CGFloat] {
            let p = a.toward(b, t).screen(under)
            assert(hypot(p.x - tap.x, p.y - tap.y) < 0.01, "the tapped point stands still at \(t)")
        }
        assert(a.toward(b, 1).scale == b.scale && a.screen(a.center) == CGPoint(x: 200, y: 400), "camera ends")

        guard let map = shared else { assertionFailure("explore-map.json"); return }
        let holds = { (lon: Double, lat: Double) in map.close.land.contains(Albers.point(longitude: lon, latitude: lat)) }
        assert(holds(116.397, 39.916) && holds(91.117, 29.657) && holds(110.2, 19.2) && holds(114.17, 22.38), "Beijing, Lhasa, Hainan, Hong Kong")
        assert(!holds(105.85, 21.03) && !holds(106.9, 47.9) && !holds(127, 37.5), "Hanoi, Ulaanbaatar, Seoul")
        // Never on the map as the country's: Woody Island and Itu Aba. Taiwan is not drawn at all.
        for (lon, lat) in [(112.34, 16.83), (114.37, 10.38), (120.96, 23.7), (121.5, 25.05)] {
            assert(!holds(lon, lat) && !map.around.contains(Albers.point(longitude: lon, latitude: lat)), "left out: \(lon), \(lat)")
        }
        for r in map.regions { assert(map.region(at: r.at)?.id == r.id, "\(r.en)'s name stands in it") }
        let south = map.close.land.cgPath.boundingBoxOfPath.maxY
        assert(south < Albers.point(longitude: 109.5, latitude: 18).y + 1, "nothing south of Hainan")
    }
    #endif
}
