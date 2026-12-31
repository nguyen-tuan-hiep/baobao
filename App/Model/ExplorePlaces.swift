import SwiftUI

/// Something with a name on Explore's map. Explore's own content, from explore-places.json: nothing here comes from the
/// course's words or goes to them.
struct Place: Identifiable, Sendable, Equatable {
    enum Sort: Int, Sendable { case landmark, city, region, nature }
    enum Kind: String, CaseIterable, Decodable, Sendable { case regions, history, nature, cities, food, culture, wildlife }
    let id: String, sort: Sort, zh, pinyin, en, vi: String
    /// On the map, in its kilometres.
    let at: CGPoint
    /// The camera's scale it shows from; 0 for always. Neighbours can hold it back longer (see `MapLabels`).
    let from: CGFloat
    /// The region it is in, or is.
    let region: String?
    /// The scale it is gone by: inside a city its dot means nothing, and one picture can't stand for a range of mountains.
    var until: CGFloat { sort == .city ? 5 : sort == .nature && art != nil ? 1.6 : .infinity }
    var kind: Kind?
    var art: ExploreArt?
    /// Found all over an area: the map shows it at one spot of it only.
    var wide = false
    var text = ""
    /// What `text` was written from: titles of English Wikipedia articles, or addresses.
    var sources: [String] = []

    static func == (a: Place, b: Place) -> Bool { a.id == b.id }
}

struct ExplorePlaces: Sendable {
    let all: [Place]
    private let names: [String: Place]

    static let shared: ExplorePlaces? = {
        guard let map = ExploreMap.shared, let url = Bundle.main.url(forResource: "explore-places", withExtension: "json"),
              let data = try? Data(contentsOf: url), let file = try? JSONDecoder().decode(File.self, from: data) else { return nil }
        return ExplorePlaces(file, map)
    }()

    fileprivate struct File: Decodable {
        struct Landmark: Decodable {
            let id, zh, pinyin, en, vi: String, kind: Place.Kind, at: [Double]?, region: String?, from: CGFloat, wide: Bool?, text: String, sources: [String]
        }
        struct Spot: Decodable { let zh, pinyin, en, vi: String, at: [Double], from: CGFloat, art: String? }
        let landmarks: [Landmark], cities, nature: [Spot], pinyin: [String: String]
    }

    private init(_ file: File, _ map: ExploreMap) {
        func point(_ at: [Double]) -> CGPoint { Albers.point(longitude: at[0], latitude: at[1]) }
        func spot(_ s: File.Spot, _ sort: Place.Sort) -> Place {
            let at = point(s.at)
            return Place(id: "\(sort) \(s.en)", sort: sort, zh: s.zh, pinyin: s.pinyin, en: s.en, vi: s.vi, at: at, from: s.from,
                         region: sort == .city ? map.region(at: at)?.id : nil, art: s.art.flatMap(ExploreArt.init))
        }
        let landmarks = file.landmarks.compactMap { l -> Place? in
            // One that stands for a whole region goes where the region's name does.
            guard let at = l.at.map(point) ?? map.regions.first(where: { $0.id == l.region })?.at else { return nil }
            return Place(id: l.id, sort: .landmark, zh: l.zh, pinyin: l.pinyin, en: l.en, vi: l.vi, at: at, from: l.from, region: map.region(at: at)?.id,
                         kind: l.kind, art: ExploreArt(rawValue: l.id), wide: l.wide ?? false, text: l.text, sources: l.sources)
        }
        let regions = map.regions.map {
            Place(id: $0.id, sort: .region, zh: $0.zh, pinyin: file.pinyin[$0.id] ?? "", en: $0.en, vi: $0.vi, at: $0.at, from: 0.11, region: $0.id)
        }
        all = landmarks + file.cities.map { spot($0, .city) } + regions + file.nature.map { spot($0, .nature) }
        names = Dictionary(uniqueKeysWithValues: regions.map { ($0.id, $0) })
    }

    func region(of p: Place) -> Place? { p.region.flatMap { names[$0] } }

    // MARK: Search

    /// "Běi Jīng", "bắc kinh" and "bac kinh" are the same to a search.
    private static func plain(_ s: String) -> String {
        s.replacingOccurrences(of: "đ", with: "d").replacingOccurrences(of: "Đ", with: "D")
            .folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US"))
            .filter { $0.isLetter || $0.isNumber }
    }

    /// Best first: a name that starts with `query`, one that holds it, and then what lies in a region of that name.
    func search(_ query: String, kind: Place.Kind? = nil) -> [Place] {
        let pool = kind.map { k in all.filter { $0.belongs(to: k) } } ?? all
        let q = Self.plain(query)
        guard !q.isEmpty else { return query.contains { !$0.isWhitespace } ? [] : pool }
        func rank(_ p: Place) -> Int? {
            let own = [p.zh, p.pinyin, p.en, p.vi].map(Self.plain)
            if own.contains(q) { return 0 }
            if own.contains(where: { $0.hasPrefix(q) }) { return 1 }
            if own.contains(where: { $0.contains(q) }) { return 2 }
            guard let r = region(of: p) else { return nil }
            return [r.zh, r.pinyin, r.en, r.vi].contains { Self.plain($0).hasPrefix(q) } ? 3 : nil
        }
        return pool.enumerated().compactMap { i, p in rank(p).map { ($0, i, p) } }.sorted { ($0.0, $0.1) < ($1.0, $1.1) }.map(\.2)
    }

    #if DEBUG
    static func selfCheck() {
        guard let map = ExploreMap.shared, let places = shared else { assertionFailure("explore-places.json"); return }
        assert(Set(places.all.map(\.id)).count == places.all.count, "ids are unique")
        let font = CTFontCreateWithName("LXGW WenKai GB" as CFString, 20, nil)
        for p in places.all {
            assert(!p.zh.isEmpty && !p.pinyin.isEmpty && !p.vi.isEmpty && !p.en.isEmpty, "\(p.id): names")
            for c in (p.zh + p.text).utf16 where (0x4e00...0x9fff).contains(c) {
                var c = c, glyph = CGGlyph()
                assert(CTFontGetGlyphsForCharacters(font, &c, &glyph, 1), "\(p.id): the font lacks a character; run scripts/add-font-characters.py")
            }
            guard p.sort == .landmark else { continue }
            assert(p.region != nil && p.art != nil && !p.text.isEmpty && !p.sources.isEmpty, "\(p.id): in a region, drawn, told and sourced")
        }
        for (id, region) in [("greatWall", "CN-BJ"), ("potala", "CN-XZ"), ("mogao", "CN-GS"), ("panda", "CN-SC"), ("tulou", "CN-FJ"), ("sophia", "CN-HL"), ("westLake", "CN-ZJ"), ("everest", "CN-XZ"), ("heavenLake", "CN-JL"), ("victoriaHarbour", "HK"), ("saintPaul", "MO"), ("nanshanGuanyin", "CN-HI"), ("hangingTemple", "CN-SX"), ("camel", "CN-XJ"), ("antelope", "CN-QH")] {
            assert(places.all.first { $0.id == id }?.region == region, "\(id) is in \(region)")
        }
        assert(places.all.allSatisfy { p in p.sort != .city || p.region != nil } && map.regions.count == 33, "cities are in regions")
        assert(Set(places.all.filter { $0.sort == .landmark }.compactMap(\.region)).count == 33, "every region has a landmark")
        func first(_ q: String) -> String? { places.search(q).first?.id }
        assert(first("故宫") == "forbiddenCity" && first("gugong") == "forbiddenCity" && first("Gù Gōng") == "forbiddenCity" && first("tu cam thanh") == "forbiddenCity"
               && first("Forbidden") == "forbiddenCity" && first("diem tam") == "dimSum", "search by each name, without marks")
        assert(places.search("tứ xuyên").map(\.id).contains("jiuzhaigou") && places.search("zzz").isEmpty && places.search("?!").isEmpty, "search by region; no match")
        assert(places.search("bac kinh", kind: .food).map(\.id) == ["pekingDuck", "zhajiangmian", "instantMutton", "tanghulu"], "kinds")
        assert(places.search("hangzhou", kind: .cities).first?.sort == .city && places.search("changjiang", kind: .nature).first?.sort == .nature, "a kind has its cities and rivers")
        assert(places.all.allSatisfy { p in Place.Kind.allCases.count { p.belongs(to: $0) } == 1 }, "everything is in one group: they add up to All")
        MapLabels.selfCheck(places)
    }
    #endif
}

/// Which pictures and names show at which zoom, so none cover each other. Names keep their size on screen and pictures grow
/// more slowly than the map, so two of them can only part as it grows: each gets one scale to show from, found once, the important first. Nothing then
/// moves, flickers or has to be worked out while the map is dragged.
struct MapLabels {
    struct Spot {
        let place: Place
        /// Around the place's point, in screen points. Pictures stand on it, at their size for the farthest zoom (see `grown`);
        /// a city's is its dot.
        let picture: CGRect?, label: CGRect
        let pictureFrom, labelFrom: CGFloat
    }
    /// The closest zoom, in points to a kilometre: enough to part the Temple of Heaven from the Forbidden City, 4 km away.
    static let closest: CGFloat = 40
    /// At the farthest zoom. Smaller on a phone, where the whole country is some 380 points wide.
    static func pictureSize(_ p: Place, floor: CGFloat) -> CGFloat { (p.sort == .landmark ? 1 : 0.6) * (floor < 0.1 ? 54 : 70) }
    /// Pictures are this much bigger from five times closer in.
    static let growth: CGFloat = 1.35
    static func grown(_ scale: CGFloat, floor: CGFloat) -> CGFloat { 1 + (growth - 1) * min(1, max(0, log(scale / floor) / log(5))) }

    /// What a picture is drawn in at a zoom. A landmark or a city is never gone for want of room: until its picture parts from
    /// its neighbours it stands there small, and grows as the zoom gets to `pictureFrom`. Whole from a tenth past it.
    static func picture(_ s: Spot, at k: CGFloat, floor: CGFloat) -> (box: CGRect, whole: Bool)? {
        guard let box = s.picture else { return nil }
        let full = s.place.sort == .city ? box : box.scaled(grown(k, floor: floor))
        guard s.place.sort != .nature, s.pictureFrom > floor * 1.001 else { return (full, true) }
        let t = min(1, max(0, (k / s.pictureFrom - 0.7) / 0.4))
        let small: CGFloat = s.place.sort == .city ? 5 : floor < 0.1 ? 15 : 20
        return (box.scaled((small + (full.width - small) * t * t * (3 - 2 * t)) / box.width), t == 1)
    }

    /// `floor` is the farthest zoom; `size` a name's.
    static func arrange(_ places: [Place], floor: CGFloat, size: (Place) -> CGSize) -> [Spot] {
        var taken: [(at: CGPoint, box: CGRect, grows: Bool, from: CGFloat, until: CGFloat)] = []
        /// The scale from which `box` stays clear of all that is placed.
        func clear(_ p: Place, _ box: CGRect, grows: Bool = false, _ from: CGFloat) -> CGFloat {
            taken.reduce(max(from, floor)) { k, t in
                let d = CGPoint(x: p.at.x - t.at.x, y: p.at.y - t.at.y)
                // Full grown they part at `end`; smaller, a little earlier.
                var end = parting(d, grows ? box.scaled(growth) : box, t.grows ? t.box.scaled(growth) : t.box)
                // It only comes down from here: most pairs need no closer look.
                guard end > max(k, t.from) else { return k }
                if grows || t.grows, end.isFinite {
                    while end > floor {
                        let k = end / 1.03, g = grown(k, floor: floor)
                        let a = (grows ? box.scaled(g) : box).offsetBy(dx: d.x * k, dy: d.y * k)
                        if a.intersects(t.grows ? t.box.scaled(g) : t.box) { break }
                        end = k
                    }
                }
                end = min(t.until, end)
                return end > max(k, t.from) ? end : k
            }
        }
        func order(_ p: Place) -> Int { p.sort == .landmark ? 0 : p.sort == .city ? 1 : p.sort == .region ? 2 : 3 }
        let sorted = places.enumerated().sorted { ($0.1.from, order($0.1), $0.0) < ($1.1.from, order($1.1), $1.0) }.map(\.1)
        var pictures: [String: (box: CGRect, from: CGFloat)] = [:], labels: [String: (box: CGRect, from: CGFloat)] = [:]
        func addPicture(_ p: Place) {
            let box: CGRect
            if p.sort == .city { box = CGRect(x: -4, y: -4, width: 8, height: 8) } else if p.art != nil {
                let s = pictureSize(p, floor: floor)
                box = CGRect(x: -s / 2, y: -s * 88 / 96, width: s, height: s)
            } else { return }
            let grows = p.sort != .city, from = clear(p, box, grows: grows, p.from)
            pictures[p.id] = (box, from)
            if from.isFinite { taken.append((p.at, box, grows, from, p.until)) }
        }
        func addLabel(_ p: Place) {
            let s = size(p), under = pictures[p.id]
            func box(_ x: CGFloat, _ y: CGFloat) -> CGRect { CGRect(x: x - s.width / 2, y: y - s.height / 2, width: s.width, height: s.height) }
            let choices: [CGRect] = switch p.sort {
            // Clear of the picture's foot, full grown.
            case .landmark: [box(0, 8 + s.height / 2)]
            case .city: [box(7 + s.width / 2, 0), box(-7 - s.width / 2, 0), box(0, 6 + s.height / 2), box(0, -6 - s.height / 2)]
            case .region: [box(0, 0), box(0, 34), box(0, -34), box(44, 0), box(-44, 0)]
            case .nature: p.art == nil ? [box(0, 12), box(0, -12)] : [box(0, 5 + s.height / 2)]
            }
            // The first place that is nearly as early as the best.
            let ends = choices.map { clear(p, $0, under?.from ?? p.from) }, best = ends.min()!
            let i = ends.firstIndex { $0 <= best * 1.1 }!
            labels[p.id] = (choices[i], ends[i])
            if ends[i].isFinite { taken.append((p.at, choices[i], false, ends[i], p.until)) }
        }
        // The famous sights and big cities with their names, then the other pictures, then the other names.
        let early = sorted.filter { $0.from == 0 && $0.sort != .nature }, late = sorted.filter { !($0.from == 0 && $0.sort != .nature) }
        early.forEach(addPicture); early.forEach(addLabel)
        late.filter { $0.sort != .nature }.forEach(addPicture); late.filter { $0.sort != .nature }.forEach(addLabel)
        late.filter { $0.sort == .nature }.forEach { addPicture($0); addLabel($0) }
        return sorted.map { p in
            let l = labels[p.id]!
            return Spot(place: p, picture: pictures[p.id]?.box, label: l.box, pictureFrom: pictures[p.id]?.from ?? .infinity, labelFrom: l.from)
        }
    }

    /// Two boxes whose points are `d` kilometres apart: the scale past which they no longer meet; 0 if they never do.
    static func parting(_ d: CGPoint, _ a: CGRect, _ b: CGRect) -> CGFloat {
        /// The scales at which they overlap along one axis: |k·d + o| < w.
        func span(_ d: CGFloat, _ o: CGFloat, _ w: CGFloat) -> (CGFloat, CGFloat)? {
            guard abs(d) > 1e-9 else { return abs(o) < w ? (0, .infinity) : nil }
            // No array here: this runs about a million times as the map opens.
            let e = (-w - o) / d, f = (w - o) / d
            return max(e, f) > 0 ? (max(0, min(e, f)), max(e, f)) : nil
        }
        guard let x = span(d.x, a.midX - b.midX, (a.width + b.width) / 2), let y = span(d.y, a.midY - b.midY, (a.height + b.height) / 2) else { return 0 }
        let low = max(x.0, y.0), high = min(x.1, y.1)
        return high > low ? high : 0
    }

    /// Comes in over the first bit of zoom past `from`; there at once at the farthest zoom.
    static func opacity(_ from: CGFloat, until: CGFloat, at scale: CGFloat, floor: CGFloat) -> Double {
        let out = until.isFinite ? min(1, max(0, Double((1 - scale / until) / 0.3))) : 1
        return out * (from <= floor * 1.001 ? 1 : min(1, max(0, Double((scale / from - 1) / 0.12))))
    }

    #if DEBUG
    static func selfCheck(_ places: ExplorePlaces) {
        let square = CGRect(x: -10, y: -10, width: 20, height: 20)
        assert(parting(CGPoint(x: 100, y: 0), square, square) == 0.2 && parting(.zero, square, square) == .infinity && parting(CGPoint(x: 1, y: 0), square, square.offsetBy(dx: 0, dy: 30)) == 0, "parting")
        for floor in [0.07, 0.17] as [CGFloat] {
            let spots = arrange(places.all, floor: floor) { CGSize(width: CGFloat(max($0.zh.count * 14, $0.vi.count * 6)), height: 28) }
            assert(spots.count == places.all.count, "each place is arranged")
            for p in spots where p.place.sort == .landmark { assert(p.pictureFrom < closest && p.labelFrom < closest, "\(p.place.id) can be reached by zooming in") }
            for p in spots where p.place.sort == .landmark || p.place.sort == .city {
                let far = picture(p, at: floor, floor: floor), near = picture(p, at: closest, floor: floor)
                assert(far != nil && (far!.whole || far!.box.width <= near!.box.width), "\(p.place.id) is there from afar, small or whole")
                assert(p.pictureFrom > closest / 1.1 || near!.whole, "\(p.place.id) is whole from close by")
            }
            for k in [floor, 0.12, 0.2, 0.5, 2, 12] as [CGFloat] where k >= floor {
                let boxes = spots.flatMap { s -> [(String, CGRect)] in
                    let at = CGPoint(x: s.place.at.x * k, y: s.place.at.y * k)
                    return [s.pictureFrom <= k && k < s.place.until ? s.picture.map { (s.place.id, (s.place.sort == .city ? $0 : $0.scaled(grown(k, floor: floor))).offsetBy(dx: at.x, dy: at.y).insetBy(dx: 0.01, dy: 0.01)) } : nil,
                            s.labelFrom <= k && k < s.place.until ? (s.place.id, s.label.offsetBy(dx: at.x, dy: at.y).insetBy(dx: 0.01, dy: 0.01)) : nil].compactMap { $0 }
                }
                for (i, a) in boxes.enumerated() { for b in boxes[(i + 1)...] where a.0 != b.0 { assert(!a.1.intersects(b.1), "\(a.0) and \(b.0) at \(k)") } }
            }
        }
    }
    #endif
}

extension CGRect {
    /// About the origin: a picture's foot.
    func scaled(_ k: CGFloat) -> CGRect { CGRect(x: minX * k, y: minY * k, width: width * k, height: height * k) }
}

extension Place {
    /// Cities and scenery that aren't landmarks are listed with the landmarks of their kind.
    func belongs(to k: Kind) -> Bool { kind == k || k == .cities && sort == .city || k == .nature && sort == .nature || k == .regions && sort == .region }
}
