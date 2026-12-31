import SwiftUI

/// A setting chosen by its picture, each with its name and a line on what it is.
struct PicturePicker<Picture: View>: View {
    let title: String
    let icon: Icon
    @Binding var selection: String
    let options: [(value: String, name: String, note: String)]
    @ViewBuilder let picture: (String) -> Picture
    @Environment(\.horizontalSizeClass) private var size

    init(_ title: String, icon: Icon, selection: Binding<String>, options: [(String, String, String)], @ViewBuilder picture: @escaping (String) -> Picture) {
        self.title = title; self.icon = icon; _selection = selection; self.options = options; self.picture = picture
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, icon: icon)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: min(options.count, size == .regular ? 3 : 2)), spacing: 16) {
                ForEach(options, id: \.value) { option in
                    let on = selection == option.value, tile = RoundedRectangle(cornerRadius: 18, style: .continuous)
                    Button { selection = option.value } label: {
                        VStack(spacing: 6) {
                            picture(option.value).frame(maxWidth: .infinity).padding(.vertical, 10)
                                .scaleEffect(on ? 1 : 0.88).animation(.bouncy(duration: 0.4, extraBounce: 0.15), value: on)
                                .background { tile.fill(Ink.paper) }
                                .clipShape(tile)
                                .overlay { tile.strokeBorder(on ? Color(hex: Palette.accent) : Ink.separator, lineWidth: on ? 2.5 : 1) }
                            Text(option.name).font(.ui(.subheadline, on ? .heavy : .bold)).foregroundStyle(on ? Ink.label : Ink.secondary)
                            Text(option.note).font(.ui(.caption, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
                        }
                        .animation(.smooth(duration: 0.2), value: on)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.press)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(title): \(option.name). \(option.note)")
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
        .padding(.vertical, 12)
        .sensoryFeedback(.selection, trigger: selection)
    }
}

/// The themes as small pictures of Home, each in its own colours; System is half and half.
/// The picture is the device in hand: a phone, or an iPad held upright or sideways (`wide`).
struct ThemePicker: View {
    @Binding var theme: String
    let wide: Bool
    @Environment(\.horizontalSizeClass) private var size

    var body: some View {
        let frame: MiniHome.Frame = size != .regular ? .phone : wide ? .padWide : .padTall
        VStack(alignment: .leading, spacing: 12) {
            Label("Theme", icon: .theme)
            HStack(spacing: 0) {
                ForEach(["system", "light", "dark"], id: \.self) { t in
                    let on = theme == t, screen = RoundedRectangle(cornerRadius: 16, style: .continuous)
                    Button { theme = t } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                if t != "dark" { MiniHome(frame: frame).environment(\.colorScheme, .light) }
                                if t != "light" {
                                    MiniHome(frame: frame).environment(\.colorScheme, .dark)
                                        .mask(alignment: .trailing) { Rectangle().frame(width: t == "system" ? frame.shown.width / 2 : nil) }
                                }
                            }
                            .clipShape(screen)
                            .overlay { screen.strokeBorder(Ink.separator, lineWidth: 1) }
                            .padding(5)
                            .overlay { RoundedRectangle(cornerRadius: 21, style: .continuous).strokeBorder(Color(hex: Palette.accent), lineWidth: 2.5).opacity(on ? 1 : 0) }
                            Circle().strokeBorder(on ? Color(hex: Palette.accent) : Ink.tertiary, lineWidth: on ? 6 : 2).frame(width: 20, height: 20)
                            Text(t.capitalized).font(.ui(.subheadline, on ? .heavy : .bold)).foregroundStyle(on ? Ink.label : Ink.secondary)
                                .lineLimit(1).minimumScaleFactor(0.7)
                        }
                        .frame(maxWidth: .infinity)
                        .animation(.smooth(duration: 0.2), value: on)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.press)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(t.capitalized) theme")
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
        .padding(.vertical, 4)
        .sensoryFeedback(.selection, trigger: theme)
    }
}

/// Home in miniature, from the app's own colours, Baobao and icons, so a change to those shows here too.
private struct MiniHome: View {
    enum Frame {
        case phone, padTall, padWide
        /// The size it is laid out at, then shrunk by `scale`: an iPad has more on it.
        var size: CGSize {
            switch self {
            case .phone: CGSize(width: 90, height: 180)
            case .padTall: CGSize(width: 152, height: 218)
            case .padWide: CGSize(width: 250, height: 174)
            }
        }
        var scale: CGFloat { self == .phone ? 1 : self == .padTall ? 0.69 : 0.8 }
        var shown: CGSize { CGSize(width: size.width * scale, height: size.height * scale) }
    }
    let frame: Frame

    var body: some View {
        Group {
            if frame == .phone {
                VStack(spacing: 6) {
                    home
                    Spacer(minLength: 0)
                    HStack(spacing: 0) {
                        ForEach(AppTab.allCases, id: \.self) { IconView(icon: $0.drawing, size: 11).frame(maxWidth: .infinity) }
                    }
                    .padding(.vertical, 4)
                    .background { Capsule().fill(Ink.card).strokeBorder(Ink.cardEdge, lineWidth: 1) }
                }
                .padding(.horizontal, 7).padding(.top, 12).padding(.bottom, 7)
            } else {
                HStack(spacing: 0) {
                    sidebar
                    VStack(spacing: 6) {
                        home
                        if frame == .padTall {
                            ForEach([Palette.grass, Palette.sky, Palette.tangerine], id: \.self) { color in
                                card {
                                    HStack(spacing: 5) {
                                        RoundedRectangle(cornerRadius: 3, style: .continuous).fill(Color(hex: color)).frame(width: 12, height: 12)
                                        line(26, Ink.label)
                                        Spacer(minLength: 0)
                                    }
                                }
                            }
                        }
                        Spacer(minLength: 0)
                    }
                        .padding(.horizontal, frame == .padWide ? 14 : 6).padding(.top, 10)
                }
            }
        }
        .frame(width: frame.size.width, height: frame.size.height, alignment: .top)
        .background(Ink.paper)
        // A picture: it doesn't grow with the text size.
        .dynamicTypeSize(.large)
        .scaleEffect(frame.scale)
        .frame(width: frame.shown.width, height: frame.shown.height)
    }

    private var sidebar: some View {
        let panel = RoundedRectangle(cornerRadius: 9, style: .continuous)
        return VStack(alignment: .leading, spacing: 1) {
            HStack(spacing: 3) { MascotMark().frame(width: 12, height: 12); line(22, Ink.label) }
            card { Capsule().fill(Ink.fill).overlay(alignment: .leading) { Capsule().fill(Palette.streak).frame(width: 18) }.frame(height: 4) }
                .padding(.vertical, 4)
            ForEach(AppTab.allCases, id: \.self) { row($0.drawing, on: $0 == .home) }
            Color.clear.frame(height: 4)
            ForEach([Icon.practice, .radicals, .bookmark, .chart, .trophy, .gear], id: \.self) { row($0) }
            Spacer(minLength: 0)
        }
        .padding(5)
        .frame(width: 54)
        .background { panel.fill(Ink.card).strokeBorder(Ink.cardEdge, lineWidth: 1) }
        .padding(4)
    }

    private func row(_ icon: Icon, on: Bool = false) -> some View {
        HStack(spacing: 4) { IconView(icon: icon, size: 8); line(20, Ink.secondary, 2.5) }
            .padding(.horizontal, 2).frame(maxWidth: .infinity, minHeight: 10, alignment: .leading)
            .background { if on { Capsule().fill(Ink.fill) } }
    }

    @ViewBuilder private var home: some View {
        HStack(spacing: 4) {
            MascotMark().frame(width: 24, height: 24)
            card { VStack(alignment: .leading, spacing: 3) { line(20, Ink.tertiary); line(34, Ink.label, 4) }.frame(maxWidth: .infinity, alignment: .leading) }
        }
        card {
            HStack(spacing: 5) {
                Text("学").font(.han(15)).foregroundStyle(Ink.label)
                VStack(alignment: .leading, spacing: 3) { line(14, Palette.accentInk); line(22, Ink.tertiary) }
                Spacer(minLength: 0)
                RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color(hex: Palette.accent)).frame(width: 12, height: 12)
            }
        }
        card {
            VStack(alignment: .leading, spacing: 5) {
                line(44, Ink.label, 4)
                line(30, Ink.tertiary)
                HStack(spacing: 6) {
                    Capsule().fill(Ink.fill).overlay(alignment: .leading) { Capsule().fill(Color(hex: Palette.grass)).frame(width: 16) }.frame(height: 4)
                    RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Ink.pillBG).frame(width: 28, height: 11)
                }
            }
        }
    }

    private func line(_ width: CGFloat, _ color: Color, _ height: CGFloat = 3) -> some View {
        Capsule().fill(color).frame(width: width, height: height)
    }

    /// The raised card, scaled down.
    private func card(@ViewBuilder _ content: () -> some View) -> some View {
        let shape = RoundedRectangle(cornerRadius: 7, style: .continuous)
        return content().padding(6)
            .background { shape.fill(Ink.card).strokeBorder(Ink.cardEdge, lineWidth: 1) }
            .background { shape.fill(Ink.cardEdge).offset(y: 1.5) }
    }
}

/// The home screen icon: the picked mascot's, its classic close-up first and then one for each season and festival.
struct AppIconPicker: View {
    let mascot: Mascot
    @State private var current = UIApplication.shared.alternateIconName

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("App icon", icon: .appIcon)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 8, alignment: .top)], spacing: 14) {
                ForEach(SeasonEvent.allCases, id: \.self) { event in
                    // The app's own icon is Baobao's classic; the others are alternates (`Mascot.appIcon`). "icon-…" is a small copy the picker can show.
                    let icon = mascot.appIcon(event.rawValue)
                    let on = current == icon, label = event == .none ? "Classic" : event.name
                    Button { choose(icon) } label: {
                        VStack(spacing: 6) {
                            Image("icon-\(mascot.rawValue)-\(event.rawValue)").resizable().frame(width: 60, height: 60)
                                .clipShape(.rect(cornerRadius: 14, style: .continuous))
                                .padding(4)
                                .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Ink.label, lineWidth: 2.5).opacity(on ? 1 : 0) }
                                .scaleEffect(on ? 1 : 0.92)
                            Text(label).font(.caption.weight(on ? .bold : .regular)).foregroundStyle(on ? Ink.label : Ink.secondary).multilineTextAlignment(.center)
                        }
                    }
                    .buttonStyle(.press)
                    .accessibilityLabel("\(mascot.name) \(label) icon")
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
        }
        .sensoryFeedback(.selection, trigger: current)
    }

    private func choose(_ name: String?) {
        guard name != current else { return }
        let before = current
        withAnimation(.bouncy(duration: 0.35)) { current = name }
        Task {
            // iOS shows its own "You have changed the icon" alert; on failure the ring goes back.
            do { try await UIApplication.shared.setAlternateIconName(name) }
            catch { withAnimation(.bouncy(duration: 0.35)) { current = before } }
        }
    }
}
