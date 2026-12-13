import SwiftUI

struct RadicalsView: View {
    @Binding var path: NavigationPath
    @State private var group = "all"
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        let shown = group == "all" ? Catalog.radicalGroups : Catalog.radicalGroups.filter { $0.id == group }
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PageHeader(eyebrow: "Building blocks of characters", title: "Radicals")
                    RadicalOfDay()
                    HStack {
                        Text("All radicals").font(.display(22, .heavy))
                        Spacer()
                        Picker("Group", selection: $group.animation(.snappy)) {
                            Text("All groups").tag("all")
                            Divider()
                            ForEach(Catalog.radicalGroups) { Text($0.label).tag($0.id) }
                        }
                        .pickerStyle(.menu)
                        .tint(Ink.label)
                        .fixedSize()
                    }
                    .padding(.top, 4)
                    ForEach(shown) { g in
                        let members = Catalog.radicals.filter { $0.group == g.id }
                        let grid = LazyVGrid(columns: columns(4, spacing: 10), spacing: 10) {
                            ForEach(members) { r in
                                NavigationLink(value: r) { RadicalTile(radical: r) }.buttonStyle(.press)
                            }
                        }
                        // On iPad the painting sits beside its radicals: full width, it stood taller than a screenful of them.
                        if size == .regular {
                            HStack(alignment: .top, spacing: 14) {
                                GroupBanner(group: g, count: members.count).frame(width: 300)
                                grid
                            }
                            .padding(.top, 6)
                        } else {
                            GroupBanner(group: g, count: members.count).padding(.top, 6)
                            grid
                        }
                    }
                }
                .foregroundStyle(Ink.label)
                .page()
            }
            .background(Ink.paper)
            .rootChrome()
            .appDestinations()
        }
    }
}

/// One radical a day, with characters built from it as little sums (子 + 宀 = 字), kept to one screenful.
private struct RadicalOfDay: View {
    var body: some View {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        let r = Catalog.radicals[day % Catalog.radicals.count]
        let all = Catalog.radicalChars[r.form] ?? []
        let chars = all.filter { !$0.other.isEmpty && !$0.meaning.isEmpty }.prefix(3)
        let tint = Palette.radicalHex(r.group)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Text(r.form).font(.han(48)).foregroundStyle(Palette.radicalInk(r.group))
                    .frame(width: 76, height: 76).glassCard(radius: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Radical of the day").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(r.meaning.capitalized).font(.display(26, .heavy))
                        Text(r.pinyin).font(.subheadline.weight(.semibold)).foregroundStyle(Ink.secondary)
                    }
                    Text(r.note).font(.footnote).foregroundStyle(Ink.secondary).lineLimit(3)
                }
                // Room for Baobao in the top right corner.
                .padding(.trailing, 64)
            }
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(chars) { c in
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(r.form)+\(c.other)=\(c.char)").font(.han(17))
                            Text(c.meaning).font(.caption2.weight(.semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Ink.card.opacity(0.7), in: .rect(cornerRadius: 14, style: .continuous))
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            .padding(.horizontal, -20)
            NavigationLink(value: r) {
                Label("All \(all.count) characters", systemImage: "arrow.right").labelStyle(TrailingIcon())
            }
            .buttonStyle(.inkPill)
        }
        .foregroundStyle(Ink.label)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glowTile(tint, radius: 32)
        .overlay(alignment: .topTrailing) {
            Image("baobao-brush").resizable().scaledToFit().frame(width: 92)
                .padding(.top, 10).padding(.trailing, 8)
                .accessibilityHidden(true)
        }
    }
}

/// A group's painted banner: its name and size on the calm left, the scene on the right.
private struct GroupBanner: View {
    let group: RadicalGroup
    let count: Int
    var body: some View {
        // The painting's own shape sets the size, so its scene is never cropped away.
        Color.clear.aspectRatio(2.84, contentMode: .fit)
            .overlay(alignment: .leading) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(group.label).font(.display(22, .heavy, relativeTo: .title3)).lineLimit(1).minimumScaleFactor(0.8)
                    Text("\(count) radicals").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                }
                .foregroundStyle(Ink.label)
                .padding(.leading, 18)
                .frame(maxWidth: 190, alignment: .leading)
            }
            .artTile("radical-\(group.id)", radius: 26)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct RadicalTile: View {
    let radical: Radical
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(radical.form).font(.han(30)).foregroundStyle(Palette.radicalInk(radical.group))
            Spacer(minLength: 4)
            Text(radical.meaning.capitalized).font(.caption.weight(.bold)).lineLimit(1).minimumScaleFactor(0.8)
            Text(radical.pinyin).font(.caption2).foregroundStyle(Ink.secondary)
        }
        .foregroundStyle(Ink.label)
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .aspectRatio(0.86, contentMode: .fit)
        .glassCard(radius: 22)
        .accessibilityElement(children: .combine)
    }
}

struct RadicalDetailView: View {
    @Environment(\.horizontalSizeClass) private var size
    let radical: Radical
    @State private var open: RadicalChar?

    var body: some View {
        let chars = Catalog.radicalChars[radical.form] ?? []
        let tint = Palette.radicalHex(radical.group)
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(alignment: .top, spacing: 16) {
                        // hanzi-writer has no data for some side forms (亻, 氵…), so draw the full character for those.
                        StrokeOrderView(char: radical.full ?? radical.form)
                            .frame(width: 124)
                            .padding(10)
                            .glassCard(radius: 26)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(radical.form).font(.han(52)).foregroundStyle(Palette.radicalInk(radical.group))
                            Text(radical.meaning.capitalized).font(.display(24, .heavy))
                            Text(radical.pinyin).font(.subheadline.weight(.semibold)).foregroundStyle(Ink.secondary)
                            if let full = radical.full, full != radical.form { Text("Side form of \(full)").font(.footnote).foregroundStyle(Ink.secondary) }
                        }
                    }
                    Text(radical.note).font(.callout)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .glowTile(tint, radius: 34)

                SectionTitle(text: "Characters", trailing: "\(chars.count)")
                LazyVGrid(columns: columns(size == .regular ? 6 : 4, spacing: 10), spacing: 10) {
                    ForEach(chars) { c in
                        Button { open = c } label: {
                            VStack(spacing: 1) {
                                Text(c.char).font(.han(30))
                                Text(c.pinyin).font(.caption.weight(.semibold))
                                Text(c.meaning.isEmpty ? " " : c.meaning).font(.caption2).foregroundStyle(Ink.secondary).lineLimit(1)
                            }
                            .padding(.horizontal, 4)
                            .frame(maxWidth: .infinity, minHeight: 86)
                        }
                        .buttonStyle(SoftStyle(radius: 20))
                        .accessibilityLabel("\(c.char), \(c.pinyin), \(c.meaning)")
                    }
                }
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .background(Ink.paper)
        .navigationTitle(radical.meaning.capitalized)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $open) { c in
            WordSheet(word: Word(id: c.char, hanzi: c.char, pinyin: c.pinyin, pos: "", meaning: c.meaning, emoji: nil), radical: radical)
        }
    }
}
