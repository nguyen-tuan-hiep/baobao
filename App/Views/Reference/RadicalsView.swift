import SwiftUI

struct RadicalsView: View {
    @State private var group = "all"
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        let shown = group == "all" ? Catalog.radicalGroups : Catalog.radicalGroups.filter { $0.id == group }
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: "Building blocks of characters", title: "Radicals", pose: .brush)
                RadicalOfDay().popIn(1)
                HStack {
                    Text("All radicals").font(.display(22, .heavy)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    Menu {
                        Picker("Group", selection: $group) {
                            Text("All groups").tag("all")
                            Divider()
                            ForEach(Catalog.radicalGroups) { Text($0.label).tag($0.id) }
                        }
                        .pickerStyle(.inline)
                    } label: { MenuValue(text: Catalog.radicalGroups.first { $0.id == group }?.label ?? "All groups") }
                    .accessibilityLabel("Group")
                    .fixedSize()
                }
                .padding(.top, 8)
                ForEach(shown) { g in
                    let members = Catalog.radicals.filter { $0.group == g.id }
                    SectionTitle(text: g.label, trailing: "\(members.count) radicals")
                    LazyVGrid(columns: columns(size == .regular ? 6 : 4, spacing: 10), spacing: 10) {
                        ForEach(Array(members.enumerated()), id: \.element.id) { i, r in
                            NavigationLink(value: r) { RadicalTile(radical: r).zoomSource(r.id) }.buttonStyle(.press).softScroll().popIn(i % 4)
                        }
                    }
                }
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One radical a day, with characters built from it as little sums (子 + 宀 = 字), kept to one screenful.
private struct RadicalOfDay: View {
    var body: some View {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date.now.studyNoon) ?? 0
        let r = Catalog.radicals[day % Catalog.radicals.count]
        let all = Catalog.radicalChars[r.form] ?? []
        let chars = all.filter { !$0.other.isEmpty && !$0.meaning.isEmpty }.prefix(3)
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top, spacing: 14) {
                Text(r.form).font(.han(48)).foregroundStyle(Ink.label)
                    .frame(width: 76, height: 76).glassCard(radius: 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Radical of the day").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(r.meaning.capitalized).font(.display(26, .heavy))
                        Text(r.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Ink.secondary)
                    }
                    Text(r.note).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary).lineLimit(3)
                }
                // Room for Baobao in the top right corner.
                .padding(.trailing, 64)
            }
            ScrollView(.horizontal) {
                HStack(spacing: 8) {
                    ForEach(chars) { c in
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(r.form)+\(c.other)=\(c.char)").font(.han(17))
                            Text(c.meaning).font(.ui(.caption2, .bold)).foregroundStyle(Ink.secondary).lineLimit(1)
                        }
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .background(Ink.fill, in: .rect(cornerRadius: 14, style: .continuous))
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollIndicators(.hidden)
            // With nothing to scroll it would still take the swipe back.
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .padding(.horizontal, -20)
            NavigationLink(value: r) {
                Label("All \(all.count) characters", glyph: "arrow").labelStyle(TrailingIcon())
            }
            .buttonStyle(.inkPill)
        }
        .foregroundStyle(Ink.label)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: 32)
        .overlay(alignment: .topTrailing) {
            LiveMascot(.brush, size: 74)
                .padding(.top, 8).padding(.trailing, 2)
                .accessibilityHidden(true)
        }
    }
}

private struct RadicalTile: View {
    let radical: Radical
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(radical.form).font(.han(30)).foregroundStyle(Ink.label)
            Spacer(minLength: 4)
            Text(radical.meaning.capitalized).font(.ui(.caption, .heavy)).lineLimit(1).minimumScaleFactor(0.8)
            Text(radical.pinyin).font(.pinyin(.caption2, .semibold)).foregroundStyle(Ink.secondary)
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
                            // Only a side form (亻): otherwise it is the same character as the strokes beside it.
                            if let full = radical.full, full != radical.form { Text(radical.form).font(.han(52)) }
                            Text(radical.meaning.capitalized).font(.display(24, .heavy))
                            Text(radical.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Ink.secondary)
                            if let full = radical.full, full != radical.form { Text("Side form of \(full)").font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary) }
                        }
                    }
                    Text(radical.note).font(.ui(.callout, .semibold)).padding(.trailing, 92)
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .bottomTrailing) { LiveMascot(.brush, size: 84).padding(.trailing, 14).padding(.bottom, 12).accessibilityHidden(true) }
                .glassCard(radius: 34)

                SectionTitle(text: "Characters", trailing: "\(chars.count)")
                LazyVGrid(columns: columns(size == .regular ? 6 : 4, spacing: 10), spacing: 10) {
                    ForEach(chars) { c in
                        let tone = Tones.of(c.pinyin, count: 1)[0]
                        Button { open = c } label: {
                            VStack(spacing: 1) {
                                Text(c.char).font(.han(30))
                                Text(c.pinyin).font(.pinyin(.caption, .heavy)).foregroundStyle(Palette.tone(tone))
                                Text(c.meaning.isEmpty ? " " : c.meaning).font(.ui(.caption2, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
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
