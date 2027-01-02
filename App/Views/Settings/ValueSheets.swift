import SwiftUI

/// Minutes after midnight as the user's clock shows them ("8:30 PM" or "20:30").
func clock(_ minutes: Int) -> String {
    Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now)!.formatted(date: .omitted, time: .shortened)
}

/// The reminder time: "when due", or a time of day dialled on a ruler under a big clock face.
struct ReminderTimeSheet: View {
    @Binding var time: Int
    /// The ruler's centred quarter hour; kept while "When due" is on so switching back restores it.
    @State private var index: Int

    init(time: Binding<Int>) {
        _time = time
        // Set before the first layout, so the ruler opens centred on it rather than scrolling there.
        _index = State(initialValue: time.wrappedValue >= 0 ? time.wrappedValue / 15 : 20 * 4)
    }

    var body: some View {
        let fixed = time >= 0
        VStack(spacing: 0) {
            Segmented(options: [(false, "When due"), (true, "Set time")], selection: Binding(get: { fixed }, set: { time = $0 ? index * 15 : -1 }),
                      glyphs: [false: "stack", true: "clock"])
            .frame(width: 260)
            .padding(.top, 28)
            Spacer(minLength: 0)
            MovingIcon(.clock, size: 64).padding(.bottom, 8)
            BigValue(title: "Remind me", value: fixed ? clock(time) : "When due",
                     note: fixed ? "Once, on days with words to review." : "Whenever words fall due.")
            Spacer()
            Ruler(index: $index, count: 24 * 4, name: "Reminder time", value: clock(index * 15)) { k in
                let m = k * 15
                return m % 60 == 0 ? .major(clock(m).replacingOccurrences(of: ":00", with: "")) : m % 30 == 0 ? .mid : .minor
            }
            .opacity(fixed ? 1 : 0.25)
            .allowsHitTesting(fixed)
            .animation(.easeOut(duration: 0.2), value: fixed)
            DoneButton()
        }
        .foregroundStyle(Ink.label)
        .presentationBackground(Ink.card)
        .onChange(of: index) { _, i in if time >= 0 { time = i * 15 } }
    }
}

/// A numeric setting picked from a few fixed stops on a slider under its big current value; changes apply as it moves.
struct ValueSheet<V: Strideable>: View {
    let title: String
    let icon: Icon
    @Binding var selection: V
    let values: [V]
    let text: (V) -> String
    let label: (V) -> String?
    let note: (V) -> String?
    /// − and + either side of the value, for stepping one stop at a time as well as sliding.
    let stepper: Bool
    @State private var index: Int

    init(_ title: String, icon: Icon, selection: Binding<V>, values: [V], text: @escaping (V) -> String,
         note: @escaping (V) -> String? = { _ in nil }, stepper: Bool = false, label: @escaping (V) -> String?) {
        self.title = title; self.icon = icon; _selection = selection; self.values = values; self.text = text; self.label = label; self.note = note
        self.stepper = stepper
        // The nearest stop, since the speed used to be a continuous slider.
        let v = selection.wrappedValue
        _index = State(initialValue: values.indices.min { abs(values[$0].distance(to: v)) < abs(values[$1].distance(to: v)) } ?? 0)
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            MovingIcon(icon, size: 64).padding(.bottom, 8)
            if stepper {
                Text(title).font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary)
                HStack(spacing: 20) {
                    StepButton(name: "Fewer", icon: "minus", enabled: index > 0) { withAnimation(.snappy) { index -= 1 } }
                    Text(text(selection))
                        .font(.display(60, .heavy, relativeTo: .largeTitle)).monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.2), value: index)
                        .frame(minWidth: 96)
                    StepButton(name: "More", icon: "plus", enabled: index < values.count - 1) { withAnimation(.snappy) { index += 1 } }
                }
            } else {
                BigValue(title: title, value: text(selection), note: note(selection))
            }
            Spacer(minLength: 0)
            Stops(index: $index, labels: values.map(label), name: title, value: text(values[index]))
                .padding(.horizontal, 24)
            DoneButton()
        }
        .padding(.top, 20)
        .foregroundStyle(Ink.label)
        .presentationBackground(Ink.card)
        .presentationDetents([.height(450)])
        .onChange(of: index) { _, i in selection = values[i] }
    }
}

private struct BigValue: View {
    let title: String
    let value: String
    let note: String?
    var body: some View {
        Text(title).font(.ui(.subheadline, .bold)).foregroundStyle(Ink.secondary)
        Text(value)
            .font(.display(60, .heavy, relativeTo: .largeTitle)).monospacedDigit()
            .lineLimit(1).minimumScaleFactor(0.5)
            .contentTransition(.numericText())
            .animation(.snappy(duration: 0.2), value: value)
            .padding(.horizontal, 24)
        if let note {
            Text(note).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.tertiary).multilineTextAlignment(.center).padding(.horizontal, 32)
        }
    }
}

private struct DoneButton: View {
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Button("Done") { dismiss() }
            .buttonStyle(InkPillStyle(full: true))
            .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 8)
    }
}

/// A discrete slider: a dot per stop, the track filled up to a raised knob, a label under each stop. Tap or drag.
struct Stops: View {
    @Binding var index: Int
    let labels: [String?]
    let name: String
    let value: String
    /// For a menu.
    var small = false
    @GestureState private var held = false

    var body: some View {
        // The track's height and middle, and the knob's size.
        let track: CGFloat = small ? 12 : 24, mid: CGFloat = small ? 18 : 24, knob: CGFloat = small ? 26 : 44
        GeometryReader { geo in
            let inset: CGFloat = small ? 16 : 22, w = geo.size.width - 2 * inset, last = max(labels.count - 1, 1)
            let x = { (i: Int) in inset + w * CGFloat(i) / CGFloat(last) }
            let color = Color(hex: Palette.accent), filled = x(index) - inset + track
            ZStack {
                Capsule().fill(Ink.fill).frame(width: w + track, height: track).position(x: inset + w / 2, y: mid)
                // The glossy streak of the app's progress bars.
                Capsule().fill(color)
                    .overlay(alignment: .top) { Capsule().fill(.white.opacity(0.35)).frame(height: small ? 3 : 5).padding(.horizontal, track / 2).padding(.top, small ? 2 : 4) }
                    .frame(width: filled, height: track).position(x: (inset + x(index)) / 2, y: mid)
                ForEach(labels.indices, id: \.self) { i in
                    Circle().fill(i <= index ? .white.opacity(0.9) : Ink.tertiary.opacity(0.6)).frame(width: small ? 4 : 8, height: small ? 4 : 8).position(x: x(i), y: mid)
                    if let l = labels[i] {
                        Text(l).font(.ui(small ? .caption : .footnote, i == index ? .black : .bold))
                            .foregroundStyle(i == index ? Ink.label : Ink.tertiary).fixedSize()
                            .position(x: x(i), y: small ? 46 : 68)
                    }
                }
                // A round key like the app's buttons: a face over its darker edge, sinking onto it while held.
                Circle().fill(Palette.edge(Palette.accent))
                    .overlay {
                        Circle().fill(color).overlay { Circle().fill(.white).frame(width: small ? 10 : 18, height: small ? 10 : 18) }
                            .offset(y: held ? -1 : small ? -2 : -4)
                    }
                    .frame(width: knob, height: knob)
                    // Moved as one piece: letting go restarts the face's own move without the bounce, baring the edge beneath it.
                    .geometryGroup()
                    .position(x: x(index), y: small ? mid + 1 : 26)
            }
            .contentShape(.rect)
            .gesture(DragGesture(minimumDistance: 0).updating($held) { _, h, _ in h = true }.onChanged { g in
                index = min(max(Int(((g.location.x - inset) / w * CGFloat(last)).rounded()), 0), labels.count - 1)
            })
            .animation(.spring(response: 0.28, dampingFraction: 0.7), value: index)
            .animation(.snappy(duration: 0.12), value: held)
        }
        .frame(height: small ? 56 : 82)
        .sensoryFeedback(.selection, trigger: index)
        .accessibilityElement()
        .accessibilityLabel(name)
        .accessibilityValue(value)
        .accessibilityAdjustableAction { dir in
            index = min(max(index + (dir == .increment ? 1 : -1), 0), labels.count - 1)
        }
    }
}

/// How tall a ruler tick is; major ticks carry a label.
private enum Tick {
    case minor, mid, major(String)
    var label: String? { switch self { case .major(let s): s; default: nil } }
    var height: CGFloat { switch self { case .minor: 12; case .mid: 20; case .major: 30 } }
}

/// Evenly spaced ticks scrolled under a fixed needle.
/// The scroll offset is the value: tick k sits under the needle when the offset is k × spacing, whatever the width.
private struct Ruler: View {
    @Binding var index: Int
    let count: Int
    let name: String
    let value: String
    let tick: (Int) -> Tick
    @State private var position: ScrollPosition
    private static let spacing: CGFloat = 16

    init(index: Binding<Int>, count: Int, name: String, value: String, tick: @escaping (Int) -> Tick) {
        _index = index; self.count = count; self.name = name; self.value = value; self.tick = tick
        _position = State(initialValue: ScrollPosition(x: CGFloat(index.wrappedValue) * Self.spacing))
    }

    var body: some View {
        GeometryReader { geo in
            let pad = (geo.size.width - Self.spacing) / 2
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 0) {
                    Color.clear.frame(width: pad)
                    ForEach(0..<count, id: \.self) { k in
                        let t = tick(k)
                        VStack(spacing: 8) {
                            Text(t.label ?? "").font(.ui(.footnote, .heavy)).foregroundStyle(Ink.secondary).fixedSize()
                            Capsule().fill(t.label != nil ? Color(hex: Palette.accent) : Ink.cardEdge)
                                .frame(width: 5, height: t.height)
                        }
                        .frame(width: Self.spacing, height: 68, alignment: .bottom)
                    }
                    Color.clear.frame(width: pad)
                }
            }
            .scrollPosition($position)
            .scrollTargetBehavior(Snap(step: Self.spacing))
            .onScrollGeometryChange(for: Int.self, of: { Int(($0.contentOffset.x / Self.spacing).rounded()) }) { _, k in
                index = min(max(k, 0), count - 1)
            }
            .overlay(alignment: .bottom) { Capsule().fill(Palette.streak).overlay { Capsule().strokeBorder(Ink.card, lineWidth: 2) }.frame(width: 12, height: 36) }
            .mask(LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.25),
                                         .init(color: .black, location: 0.75), .init(color: .clear, location: 1)],
                                 startPoint: .leading, endPoint: .trailing))
        }
        .frame(height: 68)
        .sensoryFeedback(.selection, trigger: index)
        .accessibilityElement()
        .accessibilityLabel(name)
        .accessibilityValue(value)
        .accessibilityAdjustableAction { dir in
            let k = min(max(index + (dir == .increment ? 1 : -1), 0), count - 1)
            position.scrollTo(x: CGFloat(k) * Self.spacing)
        }
    }

    /// Lands every fling on a tick.
    private struct Snap: ScrollTargetBehavior {
        let step: CGFloat
        func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
            target.rect.origin.x = (target.rect.origin.x / step).rounded() * step
        }
    }
}

/// A raised − or + beside a value; the whole key takes the tap, not just the thin glyph.
private struct StepButton: View {
    let name: String
    let icon: String
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Glyph(icon, size: 24)
                .foregroundStyle(Palette.accentInk)
                .frame(width: 56, height: 56)
                .contentShape(.rect)
        }
        .accessibilityLabel(name)
        .buttonStyle(SoftStyle(radius: 18))
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
    }
}
