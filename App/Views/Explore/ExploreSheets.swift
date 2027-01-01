import SwiftUI

extension Place.Kind {
    var name: String {
        switch self {
        case .regions: "Regions"
        case .areas: "Areas inside regions"
        case .history: "History"
        case .nature: "Nature"
        case .cities: "Cities"
        case .food: "Food"
        case .culture: "Culture"
        case .wildlife: "Wildlife"
        }
    }
    var icon: Icon {
        switch self {
        case .regions: .explore
        case .areas: .areas
        case .history: .placeHistory
        case .nature: .placeNature
        case .cities: .placeCity
        case .food: .placeFood
        case .culture: .placeCulture
        case .wildlife: .placeAnimal
        }
    }
}

extension Place {
    /// Whether a sheet tells about it.
    var opens: Bool { sort == .landmark || sort == .area }
    fileprivate var icon: Icon {
        switch sort {
        case .landmark: kind?.icon ?? .explore
        case .city: .placeCity
        case .region, .area: .explore
        case .nature: .placeNature
        }
    }
    fileprivate var typeName: String {
        switch sort {
        case .landmark: kind?.name ?? ""
        case .city: "City"
        case .region: "Region"
        case .nature: "Nature"
        case .area:
            switch type {
            case "autonomous": "Autonomous prefecture"
            case "prefecture": "Prefecture"
            case "league": "League"
            case "county": "County"
            case "forest": "Forestry district"
            default: "City area"
            }
        }
    }
}

/// A landmark: its picture, names, and what it is. An area: its names, and the landmarks in it.
struct PlaceSheet: View {
    let place: Place
    let model: MapModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let region = model.places?.region(of: place), inside = place.sort == .area ? model.places?.inside(place) ?? [] : []
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if let art = place.art {
                    art.image(136)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .glassCard(radius: 26, tint: Palette.grass)
                        .accessibilityHidden(true)
                }
                HStack(alignment: .center, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(place.zh).font(.han(36)).fixedSize(horizontal: false, vertical: true)
                        Text(place.pinyin).font(.pinyin(.title3)).foregroundStyle(Palette.accentInk)
                    }
                    Spacer(minLength: 0)
                    SpeakButton(text: place.zh, size: 52)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(place.vi).font(.display(22))
                    if place.en != place.vi { Text(place.en).font(.ui(.callout)).foregroundStyle(Ink.secondary) }
                }
                .accessibilityElement(children: .combine)
                VStack(alignment: .leading, spacing: 0) {
                    row(place.icon, "Category", Text(place.typeName))
                    if let region {
                        Divider().overlay(Ink.separator)
                        row(.explore, place.wide ? "Shown in" : "Location", Text("\(Text(region.zh).font(.han(18)))  \(Text(region.vi))"))
                    }
                }
                .padding(.horizontal, 14)
                .glassCard(radius: 20)
                if !inside.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("In this area").font(.ui(.headline, .heavy)).accessibilityAddTraits(.isHeader)
                        ForEach(inside) { p in
                            Button { model.next = p; dismiss() } label: { PlaceRow(place: p, region: nil) }.buttonStyle(.press)
                            if p != inside.last { Divider().overlay(Ink.separator).padding(.leading, 60) }
                        }
                    }
                }
                if !place.text.isEmpty { ForEach(Array(place.text.components(separatedBy: "\n\n").enumerated()), id: \.offset) { _, part in
                    Text(part).font(.ui(.body)).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                }
                }
                if !place.sources.isEmpty { VStack(alignment: .leading, spacing: 6) {
                    Text("Sources").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                    ForEach(place.sources, id: \.self) { title in
                        if let url = Self.link(title) {
                            Link(destination: url) { Text(place.sort == .area ? "Borders: OCHA (CC BY-IGO), fitted to this map" : title.contains("openstreetmap") ? "River: © OpenStreetMap contributors" : title.hasPrefix("https") ? url.host() ?? title : "Wikipedia: \(title)").multilineTextAlignment(.leading).frame(minHeight: 30) }
                                .font(.ui(.footnote)).foregroundStyle(Palette.accentInk)
                        }
                    }
                } }
            }
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 24)
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Ink.paper)
        .presentationDragIndicator(.visible)
    }

    /// An article of the English Wikipedia by its title, or a page elsewhere by its address.
    static func link(_ title: String) -> URL? {
        if title.hasPrefix("https") { return URL(string: title) }
        var c = URLComponents()
        (c.scheme, c.host, c.path) = ("https", "en.wikipedia.org", "/wiki/" + title.replacingOccurrences(of: " ", with: "_"))
        return c.url
    }

    private func row(_ icon: Icon, _ title: String, _ value: Text) -> some View {
        HStack(spacing: 12) {
            IconView(icon: icon, size: 28)
            Text(title).font(.ui(.callout)).foregroundStyle(Ink.secondary)
            Spacer(minLength: 8)
            value.font(.ui(.callout, .bold)).multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 11)
        .accessibilityElement(children: .combine)
    }
}

/// What the map shows: each group on or off, at once.
struct MapFilter: View {
    let model: MapModel

    var body: some View {
        let all = model.hidden.isEmpty
        ScrollView {
            VStack(spacing: 0) {
                Button { model.hidden = all ? Set(Place.Kind.allCases) : [] } label: {
                    Text(all ? "Unselect all" : "Select all").font(.ui(.headline, .heavy)).foregroundStyle(Palette.accentInk)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading).contentShape(.rect)
                }
                .buttonStyle(.press)
                Divider().overlay(Ink.separator).padding(.vertical, 4)
                ForEach(Place.Kind.allCases, id: \.self) { k in
                    let on = !model.hidden.contains(k)
                    Button { if on { model.hidden.insert(k) } else { model.hidden.remove(k) } } label: {
                        HStack(spacing: 12) {
                            IconView(icon: k.icon, size: 24)
                            Text(k.name).font(.ui(.subheadline, .bold))
                            Spacer(minLength: 8)
                            Text("\(model.places?.all.count { $0.group == k } ?? 0)").font(.ui(.subheadline, .semibold)).monospacedDigit().foregroundStyle(Ink.secondary)
                            PickMark(on: on, size: 22)
                        }
                        .frame(minHeight: 44).contentShape(.rect)
                    }
                    .buttonStyle(.press)
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .foregroundStyle(Ink.label)
        .frame(width: 316)
        .presentationBackground(Ink.paper)
        .presentationCompactAdaptation(.popover)
    }
}

/// Everything the map shows as a list: to search, and the way in for VoiceOver.
struct PlaceFinder: View {
    let model: MapModel
    @State private var text = ""
    @FocusState private var typing: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let all = model.places?.search(text) ?? [], found = all.filter { !model.hidden.contains($0.group) }, more = all.count - found.count
        VStack(spacing: 0) {
            SearchField(text: $text, prompt: "故宫, gu gong, Tử Cấm Thành", focused: $typing).padding(.horizontal, 16)
            .padding(.top, 26).padding(.bottom, 6)
            ScrollView {
                if more > 0, !text.isEmpty || found.isEmpty {
                    HStack {
                        Text(more == 1 ? "1 result is hidden" : "\(more) \(text.isEmpty ? "places" : "results") are hidden").font(.ui(.subheadline)).foregroundStyle(Ink.secondary)
                        Spacer(minLength: 8)
                        Button { model.hidden = [] } label: { Text("Show all").font(.ui(.subheadline, .heavy)).foregroundStyle(Palette.accentInk).frame(minHeight: 44).contentShape(.rect) }.buttonStyle(.press)
                    }
                    .padding(.horizontal, 16)
                }
                LazyVStack(spacing: 0) {
                    ForEach(found) { p in
                        Button { model.next = p; dismiss() } label: { PlaceRow(place: p, region: p.sort == .region ? nil : model.places?.region(of: p)) }.buttonStyle(.press)
                        if p != found.last { Divider().overlay(Ink.separator).padding(.leading, 76) }
                    }
                }
                .padding(.horizontal, 16).padding(.bottom, 24)
                if found.isEmpty {
                    VStack(spacing: 6) {
                        LiveMascot(mood: .thinking, size: 96)
                        Text("Nothing found").font(.display(22))
                        Text(more == 0 ? "Try a name in Chinese, pinyin, Vietnamese or English" : "The filter hides what there is")
                            .font(.ui(.callout)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 24).padding(.top, 40)
                }
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .foregroundStyle(Ink.label)
        .presentationDetents([.large])
        .presentationBackground(Ink.paper)
        .presentationDragIndicator(.visible)
    }
}

/// A place in a list.
private struct PlaceRow: View {
    let place: Place, region: Place?

    var body: some View {
        let p = place
        HStack(spacing: 14) {
            Group {
                if let art = p.art { art.image(46) } else { IconView(icon: p.icon, size: 32) }
            }
            .frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 1) {
                let zh = Text(p.zh).font(.han(20, relativeTo: .headline)), pinyin = Text(p.pinyin).font(.pinyin(.subheadline)).foregroundStyle(Palette.accentInk)
                // Side by side where both fit whole.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) { zh; pinyin }.lineLimit(1)
                    VStack(alignment: .leading, spacing: 1) { zh; pinyin }
                }
                Text(p.vi).font(.ui(.subheadline)).foregroundStyle(Ink.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 1) {
                Text(p.typeName).font(.ui(.caption, .bold))
                if let region { Text(region.vi).font(.ui(.caption)) }
            }
            .foregroundStyle(Ink.tertiary).multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 9)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Shows it on the map")
    }
}
