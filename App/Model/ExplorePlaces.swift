import SwiftUI

/// Something with a name on Explore's map. Explore's own content, from explore-places.json: nothing here comes from the
/// course's words or goes to them.
struct Place: Identifiable, Sendable, Equatable {
    enum Sort: Int, Sendable { case landmark, city, region, nature, area }
    /// What the map can show or hide. Everything is in one of them.
    enum Kind: String, CaseIterable, Decodable, Sendable { case regions, areas, history, nature, cities, food, culture, wildlife }
    let id: String, sort: Sort, zh, pinyin, en, vi: String
    /// On the map, in its kilometres.
    let at: CGPoint
    /// The camera's scale it shows from; 0 for always. Neighbours can hold it back longer (see `MapLabels`).
    let from: CGFloat
    /// The region it is in, or is.
    let region: String?
    /// The scale it is gone by: inside a city its dot means nothing, and one picture can't stand for a range of mountains.
    /// Closer than its, a region is wider than the screen: its name leaves the room to what is in it.
    var until: CGFloat { sort == .city ? 5 : sort == .region ? 2 : sort == .nature && art != nil ? 1.6 : .infinity }
    var kind: Kind?
    var art: ExploreArt?
    /// Found all over an area: the map shows it at one spot of it only.
    var wide = false
    var text = ""
    /// An area's: city, autonomous, prefecture, league, county or forest.
    var type: String?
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
            Place(id: $0.id, sort: .region, zh: $0.zh, pinyin: file.pinyin[$0.id] ?? "", en: $0.en, vi: $0.vi, at: $0.at, from: 0, region: $0.id)
        }
        let areas = map.areas.map {
            Place(id: $0.id, sort: .area, zh: $0.zh, pinyin: $0.pinyin, en: $0.en, vi: $0.vi, at: $0.at, from: 0.3, region: $0.region, type: $0.type,
                  sources: ["https://data.humdata.org/dataset/cod-ab-chn"])
        }
        all = landmarks + file.cities.map { spot($0, .city) } + regions + file.nature.map { spot($0, .nature) } + areas
        names = Dictionary(uniqueKeysWithValues: regions.map { ($0.id, $0) })
    }

    func region(of p: Place) -> Place? { p.region.flatMap { names[$0] } }

    /// The sights and cities in an area. What is found all over stands at one spot of it only, so it isn't any area's.
    func inside(_ area: Place) -> [Place] {
        guard let land = ExploreMap.shared?.areas.first(where: { $0.id == area.id })?.land else { return [] }
        return all.filter { $0.region == area.region && $0.sort == .landmark && !$0.wide && land.contains($0.at, eoFill: true) }
    }

    /// What the map shows with some groups hidden.
    func shown(without hidden: Set<Place.Kind>) -> [Place] {
        // An area called as its city is named by the city, if that shows.
        let cities = hidden.contains(.cities) ? [] : Set(all.filter { $0.sort == .city }.map { [$0.region, $0.zh] })
        return all.filter { !hidden.contains($0.group) && !($0.sort == .area && cities.contains([$0.region, $0.zh])) }
    }

    // MARK: Search

    /// "Běi Jīng", "bắc kinh" and "bac kinh" are the same to a search.
    private static func plain(_ s: String) -> String {
        s.replacingOccurrences(of: "đ", with: "d").replacingOccurrences(of: "Đ", with: "D")
            .folding(options: [.diacriticInsensitive, .caseInsensitive, .widthInsensitive], locale: Locale(identifier: "en_US"))
            .filter { $0.isLetter || $0.isNumber }
    }

    /// Best first: a name that starts with `query`, one that holds it, and then what lies in a region of that name.
    func search(_ query: String, kind: Place.Kind? = nil) -> [Place] {
        let pool = kind.map { k in all.filter { $0.group == k } } ?? all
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
        let areas = places.all.filter { $0.sort == .area }
        assert(areas.count == 353 && areas.allSatisfy { map.area(at: $0.at)?.id == $0.id && map.region(at: $0.at)?.id == $0.region }, "an area's name stands in it")
        assert(places.all.filter { $0.sort == .city }.allSatisfy { c in map.area(at: c.at).map { $0.zh == c.zh } ?? ["CN-BJ", "CN-SH", "CN-TJ", "CN-CQ", "HK", "MO"].contains(c.region) }, "a city is in its own area")
        assert(places.search("").count == places.all.count && places.search("dai ly").contains { $0.id == "CN-YN Dali" }, "everything is listed, areas too")
        assert(places.inside(areas.first { $0.id == "CN-SC Ngawa" }!).contains { $0.id == "jiuzhaigou" }, "what is in an area")
        assert(!places.all.contains { ($0.kind == .history || $0.kind == .nature) && $0.wide }, "a sight stands where it is")
        for only in Place.Kind.allCases + [nil] as [Place.Kind?] {
            let some = places.shown(without: Set(Place.Kind.allCases.filter { $0 != only }))
            assert(some.allSatisfy { $0.group == only } && some.isEmpty == (only == nil)
                   && MapLabels.arrange(some, floor: 0.07) { CGSize(width: CGFloat(max($0.zh.count * 14, $0.vi.count * 6)), height: 28) }.count == some.count, "the map with \(only?.rawValue ?? "nothing") only")
        }
        assert(places.shown(without: []).allSatisfy { $0.zh != "杭州" || $0.sort == .city } && places.shown(without: [.cities]).count { $0.sort == .area } == areas.count, "an area has its name when its city is hidden")
        MapLabels.selfCheck(places)
    }
    #endif
}

/// Which names show at which zoom, and how big each picture is there, so none cover each other. Names keep their size on
/// screen: each gets one scale to show from. A picture is as big as it fits at every zoom, whichever it is, and never
/// shrinks as the map grows. All is found once: nothing has to be worked out while the map is dragged.
struct MapLabels {
    struct Spot {
        let place: Place
        /// Around the place's point, in screen points. Pictures stand on it, at their full size; a city's is its dot.
        let picture: CGRect?, label: CGRect
        /// A picture is big enough for its name from `pictureFrom`; scenery shows from there.
        let pictureFrom, labelFrom: CGFloat
        /// How wide the picture is at each step of the zoom.
        let sizes: [CGFloat]
    }
    /// The closest zoom, in points to a kilometre: enough to part the sights on either side of the Huangpu, 2 km apart.
    static let closest: CGFloat = 60
    /// Sizes are found for scales this much apart.
    static let step: CGFloat = 1.06
    /// Wherever there is room for it. Smaller on a phone, where the whole country is some 380 points wide.
    static func pictureSize(_ p: Place, floor: CGFloat) -> CGFloat { (p.sort == .landmark ? 1 : 0.6) * (floor < 0.1 ? 73 : 94) }
    /// Where there is no room.
    static func smallest(_ p: Place, floor: CGFloat) -> CGFloat { p.sort == .city ? 5 : floor < 0.1 ? 15 : 20 }

    /// What a picture is drawn in at a zoom. A landmark or a city isn't gone for want of room among the others: it
    /// stands there small, and may be covered until it isn't (`whole`). Only under a region's name it is gone, 0 wide.
    static func picture(_ s: Spot, at k: CGFloat, floor: CGFloat) -> (box: CGRect, whole: Bool)? {
        guard let box = s.picture else { return nil }
        let x = min(CGFloat(s.sizes.count - 1), max(0, log(k / floor) / log(step))), i = min(Int(x), s.sizes.count - 2)
        let from = s.sizes[i], t = min(1, max(0, (k / (floor * pow(step, CGFloat(i))) - 1) / (step - 1)))
        let size = from + (s.sizes[i + 1] - from) * t
        return (box.scaled(size / box.width), s.place.sort == .nature || size > smallest(s.place, floor: floor) + 0.01)
    }

    /// `floor` is the farthest zoom; `size` a name's.
    static func arrange(_ places: [Place], floor: CGFloat, size: (Place) -> CGSize) -> [Spot] {
        let scales = Array(sequence(first: floor) { $0 < closest ? $0 * step : nil }), steps = scales.count
        /// What is drawn from the step `there` on: a name, or a picture a point wide and its sizes.
        struct Taken { let place: Place, box: CGRect, sizes: [CGFloat]?, reach: CGFloat, there: Int }
        var taken: [Taken] = []
        func reach(_ b: CGRect) -> CGFloat { max(-b.minX, b.maxX, -b.minY, b.maxY) }
        func first(_ from: CGFloat) -> Int { scales.firstIndex { $0 >= from * 0.999 } ?? steps }
        /// The steps at which two that reach `far` together may meet: for most pairs, few.
        func near(_ d: CGPoint, _ far: CGFloat, until: CGFloat) -> Int {
            let most = min(until, far / max(abs(d.x), abs(d.y), 1e-9))
            return most <= floor ? 0 : min(steps, Int((log(most / floor) / log(step)).rounded(.up)))
        }
        /// The step from which a box stays clear of all that is placed.
        func clear(_ p: Place, _ box: CGRect, _ from: Int) -> Int {
            let far = reach(box)
            return taken.reduce(from) { from, t in
                let d = CGPoint(x: t.place.at.x - p.at.x, y: t.place.at.y - p.at.y)
                // Out of each other's reach already: most pairs.
                guard from < steps, max(abs(d.x), abs(d.y)) * scales[from] < far + t.reach, t.place.id != p.id else { return from }
                var i = near(d, far + t.reach, until: t.place.until) - 1
                while i >= max(from, t.there) {
                    let k = scales[i]
                    if (t.sizes.map { t.box.scaled($0[i]) } ?? t.box).offsetBy(dx: d.x * k, dy: d.y * k).intersects(box) { return i + 1 }
                    i -= 1
                }
                return from
            }
        }
        func order(_ p: Place) -> Int { p.sort == .landmark ? 0 : p.sort == .city ? 1 : p.sort == .region ? 2 : p.sort == .nature ? 3 : 4 }
        let sorted = places.enumerated().sorted { ($0.1.from, order($0.1), $0.0) < ($1.1.from, order($1.1), $1.0) }.map(\.1)
        var pictures: [String: (box: CGRect, from: Int, sizes: [CGFloat])] = [:], labels: [String: (box: CGRect, from: Int)] = [:]
        /// A picture a point wide.
        let box = CGRect(x: -0.5, y: -88 / 96, width: 1, height: 1)
        /// From the farthest zoom in, step by step: all grow together, a level at a time, each until it meets another, and keep
        /// what they have. So where it is crowded all are small, and only the smallest cover each other. The regions' names
        /// were there first: none grows into one, and those under one are gone.
        func growPictures(_ all: [Place]) {
            guard let one = all.first else { return }
            let n = all.count, full = pictureSize(one, floor: floor), small = smallest(one, floor: floor)
            var now = [CGFloat](repeating: small, count: n), levels = [full]
            while levels[0] > small * 1.2 { levels.insert(levels[0] / 1.2, at: 0) }
            var sizes = [[CGFloat]](repeating: [], count: n), next = [[(j: Int, d: CGPoint, end: Int)]](repeating: [], count: n)
            for i in 0..<n {
                for j in i + 1..<max(n, i + 1) {
                    let d = CGPoint(x: all[j].at.x - all[i].at.x, y: all[j].at.y - all[i].at.y), far = full * 2
                    guard max(abs(d.x), abs(d.y)) * floor < far else { continue }
                    let end = near(d, far, until: .infinity)
                    next[i].append((j, d, end))
                    next[j].append((i, CGPoint(x: -d.x, y: -d.y), end))
                }
            }
            /// How wide each can be for the names, now and closer in, and whether it is under one.
            var widest = [[CGFloat]](repeating: [CGFloat](repeating: full, count: steps), count: n), under = [[Bool]](repeating: [Bool](repeating: false, count: steps), count: n)
            for (i, p) in all.enumerated() {
                for t in taken {
                    let d = CGPoint(x: t.place.at.x - p.at.x, y: t.place.at.y - p.at.y), name = t.box.insetBy(dx: -3, dy: -3)
                    var least = full, s = near(d, full + t.reach + 3, until: t.place.until) - 1
                    while s >= 0 {
                        if s >= t.there {
                            let b = name.offsetBy(dx: d.x * scales[s], dy: d.y * scales[s])
                            let room = max(b.minX / box.maxX, b.maxX / box.minX, b.minY / box.maxY, b.maxY / box.minY)
                            if room < small { under[i][s] = true }
                            least = min(least, room)
                        }
                        widest[i][s] = min(widest[i][s], least)
                        s -= 1
                    }
                }
            }
            /// How wide one can be before it meets another, `z` wide, on each of its four sides.
            func meeting(_ d: CGPoint, _ k: CGFloat, _ z: CGFloat) -> SIMD4<Double> {
                let x = d.x * k + box.minX * z, y = d.y * k + box.minY * z
                return SIMD4(x / box.maxX, (x + z) / box.minX, y / box.maxY, (y + z) / box.minY)
            }
            for (s, k) in scales.enumerated() {
                let was = now
                var met = now.map { $0 >= full }
                for level in levels {
                    for i in 0..<n where !met[i] && now[i] < level {
                        var room = min(level, widest[i][s])
                        if room < level { met[i] = true }
                        for (j, d, end) in next[i] where s <= end {
                            var sides = meeting(d, k, now[j])
                            // On a side where they were clear a step ago as well: then they are in between too.
                            if s > 0 { sides.replace(with: 0, where: meeting(d, scales[s - 1], was[j]) .< Double(was[i] - 1e-6)) }
                            let most = max(0, sides.max())
                            if most < room { room = most; met[i] = true }
                            if room <= now[i] { break }
                        }
                        now[i] = max(now[i], room)
                    }
                }
                for i in 0..<n { sizes[i].append(under[i][s] ? 0 : now[i]) }
            }
            for (i, p) in all.enumerated() {
                // Big enough for its name.
                let from = sizes[i].firstIndex { $0 >= full * 0.6 } ?? steps
                pictures[p.id] = (box.scaled(full), from, sizes[i])
                taken.append(Taken(place: p, box: box, sizes: sizes[i], reach: full, there: 0))
            }
        }
        /// A dot hides under the pictures rather than keep them small.
        func addDot(_ p: Place) {
            let dot = CGRect(x: -4, y: -4, width: 8, height: 8), from = first(p.from)
            pictures[p.id] = (dot, from, scales.indices.map { $0 < from ? smallest(p, floor: floor) : 8 })
            taken.append(Taken(place: p, box: dot, sizes: nil, reach: 4, there: from))
        }
        /// Scenery shows only where there is room for all of it.
        func addScenery(_ p: Place) {
            guard p.art != nil else { return }
            let size = pictureSize(p, floor: floor), box = box.scaled(size), from = clear(p, box, first(p.from))
            pictures[p.id] = (box, from, scales.map { _ in size })
            taken.append(Taken(place: p, box: box, sizes: nil, reach: reach(box), there: from))
        }
        func addLabel(_ p: Place) {
            let s = size(p), under = pictures[p.id]?.from ?? 0, edge: CGFloat = (floor < 0.1 ? 73 : 94) / 2 + 4
            func box(_ x: CGFloat, _ y: CGFloat) -> CGRect { CGRect(x: x - s.width / 2, y: y - s.height / 2, width: s.width, height: s.height) }
            let choices: [CGRect] = switch p.sort {
            // Clear of the picture's foot, full grown.
            case .landmark: [box(0, 8 + s.height / 2)]
            case .city: [box(7 + s.width / 2, 0), box(-7 - s.width / 2, 0), box(0, 6 + s.height / 2), box(0, -6 - s.height / 2),
                         // Beside or over the picture that hides it.
                         box(edge + s.width / 2, 0), box(-edge - s.width / 2, 0), box(0, -2 * edge - s.height / 2)]
            case .region, .area: [box(0, 0), box(0, 34), box(0, -34), box(44, 0), box(-44, 0)]
            case .nature: p.art == nil ? [box(0, 12), box(0, -12)] : [box(0, 5 + s.height / 2)]
            }
            // The first place that is nearly as early as the best.
            let from = p.sort == .landmark ? under : max(under, first(p.from))
            // Away from its dot or its land's middle only from closer by: from afar it would name another place.
            let ends = choices.enumerated().map { clear(p, $1, max(from, p.sort == .city && $0 > 3 ? first(2) : p.sort == .region && $0 > 0 ? first(0.15) : 0)) }, best = ends.min()!
            let i = ends.firstIndex { $0 <= best + 1 }!
            labels[p.id] = (choices[i], ends[i])
            taken.append(Taken(place: p, box: choices[i], sizes: nil, reach: reach(choices[i]), there: ends[i]))
        }
        // The regions' names first, to find one's way by from afar. Then pictures; the other names take the room they leave,
        // cities' first and areas' last.
        sorted.filter { $0.sort == .region }.forEach(addLabel)
        growPictures(sorted.filter { $0.sort == .landmark })
        let cities = sorted.filter { $0.sort == .city }
        cities.forEach(addDot); cities.forEach(addLabel)
        sorted.filter { $0.sort == .landmark }.forEach(addLabel)
        sorted.filter { $0.sort == .nature }.forEach { addScenery($0); addLabel($0) }
        sorted.filter { $0.sort == .area }.forEach(addLabel)
        func scale(_ i: Int) -> CGFloat { i < steps ? scales[i] : .infinity }
        return sorted.map { p in
            let l = labels[p.id]!, picture = pictures[p.id]
            return Spot(place: p, picture: picture?.box, label: l.box, pictureFrom: picture.map { scale($0.from) } ?? .infinity, labelFrom: scale(l.from), sizes: picture?.sizes ?? [])
        }
    }

    /// Comes in over the first bit of zoom past `from`; there at once at the farthest zoom.
    static func opacity(_ from: CGFloat, until: CGFloat, at scale: CGFloat, floor: CGFloat) -> Double {
        let out = until.isFinite ? min(1, max(0, Double((1 - scale / until) / 0.3))) : 1
        return out * (from <= floor * 1.001 ? 1 : min(1, max(0, Double((scale / from - 1) / 0.12))))
    }

    #if DEBUG
    static func selfCheck(_ places: ExplorePlaces) {
        for floor in [0.07, 0.17] as [CGFloat] {
            let spots = arrange(places.all, floor: floor) { CGSize(width: CGFloat(max($0.zh.count * 14, $0.vi.count * 6)), height: 28) }
            assert(spots.count == places.all.count, "each place is arranged")
            for p in spots where p.place.sort == .landmark { assert(p.pictureFrom < closest && p.labelFrom < closest, "\(p.place.id) can be reached by zooming in") }
            for p in spots { assert(zip(p.sizes, p.sizes.dropFirst()).allSatisfy { $0 <= $1 || $1 == 0 }, "\(p.place.id) never shrinks as the map grows, but under a name") }
            for k in [floor, 0.1234, 0.2, 0.5, 2, 12] as [CGFloat] where k >= floor {
                // What is drawn: the smallest pictures may cover each other, but nothing else.
                let boxes = spots.flatMap { s -> [(id: String, box: CGRect, name: Bool, small: Bool)] in
                    guard k < s.place.until else { return [] }
                    func at(_ b: CGRect) -> CGRect { b.offsetBy(dx: s.place.at.x * k, dy: s.place.at.y * k).insetBy(dx: 0.3, dy: 0.3) }
                    let picture = s.place.sort == .city || s.place.sort == .nature && s.pictureFrom > k ? nil : picture(s, at: k, floor: floor)
                    return [picture.flatMap { $0.box.width < smallest(s.place, floor: floor) ? nil : $0 }.map { (s.place.id, at($0.box), false, !$0.whole) }, s.labelFrom <= k ? (s.place.id, at(s.label), true, false) : nil].compactMap { $0 }
                }
                for (i, a) in boxes.enumerated() {
                    for b in boxes[(i + 1)...] where a.id != b.id && a.box.intersects(b.box) {
                        assert(a.small && b.small, "\(a.id) and \(b.id) at \(k)")
                    }
                }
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
    /// Cities and scenery that aren't landmarks are with the landmarks of their kind.
    var group: Kind { kind ?? (sort == .city ? .cities : sort == .area ? .areas : sort == .region ? .regions : .nature) }
}
