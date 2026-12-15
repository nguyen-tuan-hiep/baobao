import SwiftUI

struct PronunciationView: View {
    @Environment(\.horizontalSizeClass) private var size
    @Binding var path: NavigationPath
    @State private var kind = "initials"
    @State private var open: Sound?

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    PageHeader(eyebrow: "Tones and pinyin", title: "Pronunciation")
                    SectionTitle(text: "The tones")
                    // A plain Grid: the lazy one misjudged the last row with one card, which then spilled over Tone pairs.
                    // A lone last card spans the row instead of leaving half of it empty.
                    let perRow = size == .regular ? 3 : 2, tones = Catalog.tones
                    Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                        ForEach(Array(stride(from: 0, to: tones.count, by: perRow)), id: \.self) { start in
                            let row = tones[start..<min(start + perRow, tones.count)]
                            GridRow {
                                ForEach(row) { tone in
                                    ToneCard(tone: tone).gridCellColumns(row.count == 1 ? perRow : 1)
                                }
                            }
                        }
                    }

                    SectionTitle(text: "Tone pairs", trailing: "Tap to hear")
                    ScrollView(.horizontal) {
                        HStack(spacing: 10) {
                            ForEach(Catalog.tonePairs) { pair in
                                Button { Speech.shared.say(pair.hanzi) } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack(spacing: 4) { ForEach(Array(pair.tones.enumerated()), id: \.offset) { ToneContour(tone: $1).frame(width: 22, height: 14) } }
                                        Text(pair.hanzi).font(.han(26))
                                        Text(pair.pinyin).font(.subheadline.weight(.semibold))
                                        Text(pair.meaning).font(.caption).foregroundStyle(Ink.secondary).lineLimit(1)
                                    }
                                    .padding(14)
                                    .frame(width: 120, alignment: .leading)
                                }
                                .buttonStyle(SoftStyle(radius: 22))
                                .accessibilityLabel("\(pair.hanzi), \(pair.pinyin), \(pair.meaning)")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                    }
                    .scrollIndicators(.hidden)
                    .padding(.horizontal, -16)

                    SectionTitle(text: "Sounds")
                    Segmented(options: [("initials", "Initials"), ("finals", "Finals")], selection: $kind)
                    ForEach(Catalog.soundGroups) { group in
                        let sounds = Catalog.sounds.filter { $0.group == group.id && $0.kind == kind }
                        if !sounds.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(group.title).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary).padding(.leading, 4)
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 10)], spacing: 10) {
                                    ForEach(sounds) { sound in
                                        Button { open = sound; Speech.shared.say(sound.say) } label: {
                                            VStack(spacing: 2) {
                                                Text(sound.label).font(.display(22, .heavy))
                                                Text(sound.say).font(.han(15)).foregroundStyle(Ink.secondary)
                                            }
                                            .frame(maxWidth: .infinity, minHeight: 68)
                                        }
                                        .buttonStyle(SoftStyle(radius: 20))
                                        .accessibilityLabel("\(sound.label), as in \(sound.pinyin)")
                                    }
                                }
                            }
                            .padding(.top, 4)
                        }
                    }
                }
                .foregroundStyle(Ink.label)
                .page()
            }
            .background(Ink.paper)
            .rootChrome()
            .appDestinations()
            .sheet(item: $open) { SoundSheet(sound: $0) }
        }
    }
}

private struct ToneCard: View {
    let tone: ToneGuide
    var body: some View {
        Button { Speech.shared.say(tone.say) } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(tone.label).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    Spacer()
                    Image(systemName: "speaker.wave.2.fill").font(.footnote).foregroundStyle(Ink.tertiary)
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(tone.pinyin).font(.display(32, .black)).foregroundStyle(Palette.tone(tone.tone)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(tone.say).font(.han(20))
                }
                ToneContour(tone: tone.tone).frame(height: 30)
                Text(tone.direction).font(.caption).foregroundStyle(Ink.secondary).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(SoftStyle(radius: 26))
        .accessibilityLabel("\(tone.label), \(tone.pinyin). \(tone.direction)")
    }
}

/// The pitch line of a tone on the five-level scale (55, 35, 214, 51); the neutral tone is a short mid dash.
struct ToneContour: View {
    let tone: Int
    var body: some View {
        Canvas { ctx, size in
            let y = { (l: Double) in (5 - l) / 4 * (size.height - 6) + 3 }
            var p = Path()
            switch tone {
            case 1: p.move(to: CGPoint(x: 3, y: y(5))); p.addLine(to: CGPoint(x: size.width - 3, y: y(5)))
            case 2: p.move(to: CGPoint(x: 3, y: y(3))); p.addLine(to: CGPoint(x: size.width - 3, y: y(5)))
            // The control point puts the bottom of the dip at level 1 whatever the size: a fixed +10 pt sent it below
            // small contours (the tone pairs'), which clipped it into a tick.
            case 3: p.move(to: CGPoint(x: 3, y: y(2))); p.addQuadCurve(to: CGPoint(x: size.width - 3, y: y(4)), control: CGPoint(x: size.width * 0.45, y: 2 * y(1) - (y(2) + y(4)) / 2))
            case 4: p.move(to: CGPoint(x: 3, y: y(5))); p.addLine(to: CGPoint(x: size.width - 3, y: y(1)))
            default: p.move(to: CGPoint(x: size.width * 0.4, y: y(2.5))); p.addLine(to: CGPoint(x: size.width * 0.6, y: y(2.5)))
            }
            ctx.stroke(p, with: .color(Palette.tone(tone)), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }
}

private struct SoundSheet: View {
    let sound: Sound
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(sound.label).font(.display(56, .black))
                    HStack(spacing: 6) { Text(sound.pinyin).font(.title3.weight(.semibold)); Text(sound.say).font(.han(22)) }.foregroundStyle(Ink.secondary)
                }
                Spacer()
                SpeakButton(text: sound.say, size: 56)
            }
            row("Sounds like", sound.approximate, "ear")
            row("Mouth", sound.mouth, "mouth")
            row("Watch out", sound.caution, "exclamationmark.triangle")
            Spacer(minLength: 0)
        }
        .foregroundStyle(Ink.label)
        .padding(24)
        .padding(.top, 8)
        .presentationDetents([.medium])
        .presentationDragIndicator(.visible)
    }

    private func row(_ title: String, _ text: String, _ icon: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon).font(.body.weight(.semibold)).frame(width: 36, height: 36).background(Ink.fill, in: .circle)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                Text(text).font(.body)
            }
        }
    }
}
