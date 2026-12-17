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
                    PageHeader(eyebrow: "Tones and pinyin", title: "Pronunciation", pose: .lantern)
                    SectionTitle(text: "The tones")
                    // A plain Grid: the lazy one misjudged the last row with one card, which then spilled over the section below.
                    // A lone last card spans the row instead of leaving half of it empty.
                    let perRow = size == .regular ? 3 : 2, tones = Catalog.tones
                    Grid(horizontalSpacing: 12, verticalSpacing: 16) {
                        ForEach(Array(stride(from: 0, to: tones.count, by: perRow)), id: \.self) { start in
                            let row = tones[start..<min(start + perRow, tones.count)]
                            GridRow {
                                ForEach(row) { tone in
                                    ToneCard(tone: tone).popIn(tone.tone).gridCellColumns(row.count == 1 ? perRow : 1)
                                }
                            }
                        }
                    }

                    NavigationLink { PinyinChartView() } label: {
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
                    .padding(.top, 8)

                    SectionTitle(text: "Sounds")
                    Segmented(options: [("initials", "Initials"), ("finals", "Finals")], selection: $kind)
                    ForEach(Catalog.soundGroups) { group in
                        let sounds = Catalog.sounds.filter { $0.group == group.id && $0.kind == kind }
                        if !sounds.isEmpty {
                            VStack(alignment: .leading, spacing: 10) {
                                Text(group.title).font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary).padding(.leading, 4)
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 74), spacing: 10)], spacing: 14) {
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
            .rootChrome(.pronunciation)
            .appDestinations()
            .sheet(item: $open) { SoundSheet(sound: $0) }
        }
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
                ToneContour(tone: tone.tone).opacity(0.25).frame(height: 30)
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

/// The pitch line of a tone on the five-level scale (55, 35, 214, 51); the neutral tone is a short mid dash.
struct ToneContour: View {
    let tone: Int
    var body: some View {
        Line(tone: tone).stroke(Palette.tone(tone), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            .accessibilityHidden(true)
    }

    private struct Line: Shape {
        let tone: Int
        func path(in rect: CGRect) -> Path {
            let size = rect.size
            let y = { (l: Double) in (5 - l) / 4 * (size.height - 6) + 3 }
            var p = Path()
            switch tone {
            case 1: p.move(to: CGPoint(x: 3, y: y(5))); p.addLine(to: CGPoint(x: size.width - 3, y: y(5)))
            case 2: p.move(to: CGPoint(x: 3, y: y(3))); p.addLine(to: CGPoint(x: size.width - 3, y: y(5)))
            // The control point puts the bottom of the dip at level 1 whatever the size: a fixed +10 pt sent it below
            // small contours, which clipped it into a tick.
            case 3: p.move(to: CGPoint(x: 3, y: y(2))); p.addQuadCurve(to: CGPoint(x: size.width - 3, y: y(4)), control: CGPoint(x: size.width * 0.45, y: 2 * y(1) - (y(2) + y(4)) / 2))
            case 4: p.move(to: CGPoint(x: 3, y: y(5))); p.addLine(to: CGPoint(x: size.width - 3, y: y(1)))
            default: p.move(to: CGPoint(x: size.width * 0.4, y: y(2.5))); p.addLine(to: CGPoint(x: size.width * 0.6, y: y(2.5)))
            }
            return p
        }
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
        HStack( spacing: 12) {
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
