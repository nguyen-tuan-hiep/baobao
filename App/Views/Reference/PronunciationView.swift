import SwiftUI

struct PronunciationView: View {
    @Environment(\.horizontalSizeClass) private var size
    @State private var kind = "initials"
    @State private var open: Sound?

    var body: some View {
        // A menu page now: it opens over the current tab, in that tab's stack.
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: "Tones and pinyin", title: "Pronunciation", pose: .tones)
                SectionTitle(text: "The tones")
                // A plain Grid: the lazy one misjudged the last row with one card, which then spilled over the section below.
                // A lone last card spans the row instead of leaving half of it empty.
                let perRow = size == .regular ? 3 : 2, tones = Catalog.tones
                Grid(horizontalSpacing: 12, verticalSpacing: 12) {
                    ForEach(Array(stride(from: 0, to: tones.count, by: perRow)), id: \.self) { start in
                        let row = tones[start..<min(start + perRow, tones.count)]
                        GridRow {
                            ForEach(row) { tone in
                                ToneCard(tone: tone).popIn(tone.tone).gridCellColumns(row.count == 1 ? perRow : 1)
                            }
                        }
                    }
                }

                NavigationLink { PinyinChartView().studyTime().eventSky().innerPage() } label: {
                    HStack(spacing: 14) {
                        Text("pīn").font(.pinyin(.headline, .heavy)).foregroundStyle(.white)
                            .frame(width: 48, height: 48).background(Color(hex: Palette.accent), in: .rect(cornerRadius: 14, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Pinyin chart").font(.display(19, .black, relativeTo: .headline))
                            Text("Every syllable, in each of its tones").font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary)
                        }
                        Spacer(minLength: 0)
                        Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
                    }
                    .padding(14)
                }
                .buttonStyle(SoftStyle())

                SectionTitle(text: "Sounds")
                Segmented(options: [("initials", "Initials"), ("finals", "Finals")], selection: $kind)
                ForEach(Catalog.soundGroups) { group in
                    let sounds = Catalog.sounds.filter { $0.group == group.id && $0.kind == kind }
                    if !sounds.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(group.title).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary).padding(.leading, 4)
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
                    }
                }
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .background(Ink.paper)
        .sheet(item: $open) { SoundSheet(sound: $0) }
    }
}

private struct ToneCard: View {
    let tone: ToneGuide
    @State private var plays = 0
    var body: some View {
        Button { Speech.shared.say(tone.say); plays += 1 } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(tone.label).font(.ui(.footnote, .heavy)).foregroundStyle(Ink.secondary)
                    Spacer()
                    SpeakerMark(plays: plays, size: 22).foregroundStyle(Color(hex: Palette.accent))
                }
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(tone.pinyin).font(.pinyin(.largeTitle, .heavy)).foregroundStyle(Palette.tone(tone.tone)).lineLimit(1).minimumScaleFactor(0.6)
                    Text(tone.say).font(.han(20))
                }
                // A short line on a small staff, as the web draws it, not one across the whole card.
                ToneContour(tone: tone.tone).opacity(0.25)
                    .background { ToneStaff() }
                    .frame(width: 56, height: 56)
                    // The pitch line draws itself as the voice says it.
                    .overlay { ToneContour(tone: tone.tone).mask(alignment: .leading) {
                        Rectangle().keyframeAnimator(initialValue: 1.0, trigger: plays) { $0.scaleEffect(x: $1, anchor: .leading) } keyframes: { _ in
                            LinearKeyframe(0, duration: 0.01); LinearKeyframe(0, duration: 0.15); CubicKeyframe(1, duration: 0.7)
                        }
                    } }
                Text(tone.direction).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(SoftStyle(radius: 26))
        .accessibilityLabel("\(tone.label), \(tone.pinyin). \(tone.direction)")
    }
}

/// The pitch line of a tone on the five-level scale (55, 35, 214, 51) in a square, the neutral tone a short mid dash.
/// Same geometry as the web's ToneContour (a 100-unit box): short and thick, not stretched across its card.
struct ToneContour: View {
    let tone: Int
    var body: some View {
        GeometryReader { g in
            Line(tone: tone).stroke(Palette.tone(tone), style: StrokeStyle(lineWidth: g.size.width * 0.11, lineCap: .round, lineJoin: .round))
        }
        .accessibilityHidden(true)
    }

    private struct Line: Shape {
        let tone: Int
        func path(in rect: CGRect) -> Path {
            let k = rect.width / 100
            let y = { (l: Double) in (90 - (l - 1) / 4 * 80) * k }
            let x = { (v: Double) in v * k }
            var p = Path()
            switch tone {
            case 1: p.move(to: CGPoint(x: x(10), y: y(5))); p.addLine(to: CGPoint(x: x(90), y: y(5)))
            case 2: p.move(to: CGPoint(x: x(10), y: y(3))); p.addLine(to: CGPoint(x: x(90), y: y(5)))
            case 3: p.move(to: CGPoint(x: x(10), y: y(2))); p.addQuadCurve(to: CGPoint(x: x(90), y: y(4)), control: CGPoint(x: x(50), y: y(1) + 12 * k))
            case 4: p.move(to: CGPoint(x: x(10), y: y(5))); p.addLine(to: CGPoint(x: x(90), y: y(1)))
            default: p.move(to: CGPoint(x: x(35), y: y(3))); p.addLine(to: CGPoint(x: x(65), y: y(3)))
            }
            return p
        }
    }
}

/// The five dotted pitch levels behind a ToneContour.
private struct ToneStaff: View {
    var body: some View {
        GeometryReader { g in
            let k = g.size.width / 100
            Path { p in for y in [10.0, 30, 50, 70, 90] { p.move(to: CGPoint(x: 6 * k, y: y * k)); p.addLine(to: CGPoint(x: 94 * k, y: y * k)) } }
                .stroke(Ink.separator, style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [2, 5]))
        }
        .accessibilityHidden(true)
    }
}

private struct SoundSheet: View {
    let sound: Sound
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(sound.label).font(.display(56, .black))
                        HStack(spacing: 6) { Text(sound.pinyin).font(.pinyin(.title3, .bold)); Text(sound.say).font(.han(22)) }.foregroundStyle(Ink.secondary)
                    }
                    Spacer()
                    SpeakButton(text: sound.say, size: 56)
                }
                row("Sounds like", sound.approximate, .ear)
                row("Mouth", sound.mouth, .mouth)
                row("Watch out", sound.caution, .warning)
            }
            .foregroundStyle(Ink.label)
            .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(480)])
        .presentationBackground(Ink.paper)
        .presentationDragIndicator(.visible)
    }

    private func row(_ title: String, _ text: String, _ icon: Icon) -> some View {
        HStack(spacing: 12) {
            IconView(icon: icon, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                Text(text).font(.ui(.callout, .semibold)).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .glassCard(radius: 20)
    }
}
