import SwiftUI

extension Place.Kind {
    var name: String {
        switch self {
        case .regions: "Regions"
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

/// Everything on the map as a list: to search, to show one kind only, and the way in for VoiceOver.
struct PlaceFinder: View {
    let model: MapModel
    @State private var text = ""
    @FocusState private var typing: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let all = model.places?.search(text) ?? [], found = model.kind.map { k in all.filter { $0.belongs(to: k) } } ?? all
        VStack(spacing: 0) {
            VStack(spacing: 12) {
                SearchField(text: $text, prompt: "故宫, gu gong, Tử Cấm Thành", focused: $typing).padding(.horizontal, 16)
                ScrollView(.horizontal) {
                    HStack(spacing: 8) {
                        chip(nil, all.count)
                        ForEach(Place.Kind.allCases, id: \.self) { k in chip(k, all.count { $0.belongs(to: k) }) }
                    }
                    .padding(.horizontal, 16).padding(.bottom, 6)
                }
                .scrollIndicators(.hidden)
            }
            .padding(.top, 26)
            ScrollView {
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
                        Text(model.kind == nil ? "Try a name in Chinese, pinyin, Vietnamese or English" : "Only \(model.kind!.name) is shown. Tap All to look everywhere")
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

    private func chip(_ kind: Place.Kind?, _ count: Int) -> some View {
        let on = model.kind == kind
        return Button { model.kind = kind } label: {
            HStack(spacing: 6) {
                if let kind { IconView(icon: kind.icon, size: 20.4) }
                // The picture is 17 tall, the name and the number a capital's 12. Nunito's sit high in their line: down to the picture's middle.
                Group {
                    Text(kind?.name ?? "All").font(.ui(.headline, .heavy))
                    Text("\(count)").font(.ui(.headline, .bold)).monospacedDigit().opacity(0.7)
                }
                .offset(y: 0.67)
            }
            .foregroundStyle(on ? Palette.accentInk : Ink.secondary)
            .padding(.horizontal, 13).frame(minHeight: 44)
        }
        .buttonStyle(SoftStyle(radius: 15, tint: on ? Palette.accent : nil))
        .accessibilityAddTraits(on ? .isSelected : [])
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
