import SwiftUI
import SwiftData

// MARK: - Navigation

enum AppTab: String, CaseIterable, Hashable {
    case home, review, lessons, pronunciation, radicals
    var title: String { ["Home", "Review", "Lessons", "Pronunciation", "Radicals"][AppTab.allCases.firstIndex(of: self)!] }
    var icon: String { ["house", "rectangle.on.rectangle", "graduationcap", "speaker.wave.2", "square.grid.2x2"][AppTab.allCases.firstIndex(of: self)!] }
}

/// Pages reached from the slide-out menu; they open on top of the current tab.
enum MenuPage: Hashable { case stats, settings }

extension EnvironmentValues {
    @Entry var menu = MenuControl()
    @Entry var selectTab: (AppTab) -> Void = { _ in }
    /// A pushed page that acts as a tab's front page (menu button, edge swipe opens the menu) reports +1 on appear, -1 on disappear.
    @Entry var frontPage: (Int) -> Void = { _ in }
    /// Plays Baobao's party for a lesson the learner has just finished.
    @Entry var celebrate: (Lesson) -> Void = { _ in }
}

/// The phone header of the web app: menu button on the left, Baobao in the middle. Titles live in the page.
struct RootChrome: ViewModifier {
    @Environment(\.menu) private var menu
    @State private var searching = false
    func body(content: Content) -> some View {
        content
            .sheet(isPresented: $searching) { SearchView() }
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Menu", systemImage: "line.3.horizontal") { menu.open() }
                }
                ToolbarItem(placement: .principal) {
                    BaobaoMark(live: true).frame(width: 36, height: 36)
                }
                .sharedBackgroundVisibility(.hidden)
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Search", systemImage: "magnifyingglass") { searching = true }
                }
            }
    }
}

/// Every page any tab can push, so links work the same from wherever they are.
struct AppDestinations: ViewModifier {
    func body(content: Content) -> some View {
        content
            .navigationDestination(for: Book.self) { BookView(book: $0) }
            .navigationDestination(for: Lesson.self) { LessonDetailView(lesson: $0) }
            .navigationDestination(for: Radical.self) { RadicalDetailView(radical: $0) }
            .navigationDestination(for: MenuPage.self) { page in
                switch page {
                case .stats: StatsView()
                case .settings: SettingsView()
                }
            }
    }
}

extension View {
    func rootChrome() -> some View { modifier(RootChrome()) }
    func appDestinations() -> some View { modifier(AppDestinations()) }
    /// A tab's scrolling page: paper behind it, room above the floating dock.
    func page() -> some View {
        self.padding(.horizontal, 16).padding(.bottom, 24).frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Cards and rows shrink and fade a little as they scroll toward the screen's edges; still under Reduce Motion.
private struct SoftScroll: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    func body(content: Content) -> some View {
        if reduceMotion { content }
        else {
            content.scrollTransition { view, phase in
                view.opacity(phase.isIdentity ? 1 : 0.45).scaleEffect(phase.isIdentity ? 1 : 0.94)
            }
        }
    }
}
extension View { func softScroll() -> some View { modifier(SoftScroll()) } }

// MARK: - Progress pieces

struct ProgressBar: View {
    var value: Double
    var fill: AnyShapeStyle = AnyShapeStyle(Palette.streakGradient)
    var track: Color = Ink.fill
    var height: CGFloat = 8
    var body: some View {
        Capsule().fill(track)
            .overlay(alignment: .leading) {
                GeometryReader { g in Capsule().fill(fill).frame(width: max(height, g.size.width * min(1, max(0, value)))) }
            }
            .frame(height: height)
            .animation(.smooth, value: value)
            .accessibilityElement()
            .accessibilityValue("\(Int(min(1, value) * 100)) percent")
    }
}

struct StreakFlame: View {
    var lit: Bool
    var body: some View {
        Image(systemName: "flame.fill")
            .foregroundStyle(lit ? AnyShapeStyle(LinearGradient(colors: [Palette.streakCore, Palette.streak], startPoint: .bottom, endPoint: .top)) : AnyShapeStyle(Ink.dayOff))
            .accessibilityHidden(true)
    }
}

/// Today's streak and minutes against the daily goal (the web TodayCard).
struct TodayCard: View {
    @Query private var days: [StudyDay]
    @AppStorage(Settings.dailyGoal) private var goal = 15
    var body: some View {
        let minutes = Progress.minutes(days), streak = Progress.streak(days)
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) { StreakFlame(lit: minutes > 0).font(.title3); Text("\(streak)-day streak").font(.display(17, .heavy, relativeTo: .headline)) }
            Text("\(Text("\(minutes)").font(.display(28, .bold)).monospacedDigit())\(Text(" / \(goal) min today").font(.subheadline.weight(.semibold)).foregroundStyle(Ink.secondary))")
            ProgressBar(value: Double(minutes) / Double(goal)).padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
        .accessibilityElement(children: .combine)
    }
}

/// This week as seven dots: done (orange tick), today (orange ring), missed (faint dot), still to come (outline).
struct WeekStreak: View {
    @Query private var days: [StudyDay]
    var body: some View {
        let cal = Calendar.current
        // Noon of each day, so each dot's key is that day's, and the week turns over with the study day.
        let week = cal.dateInterval(of: .weekOfYear, for: Date.now.studyNoon)!.start.addingTimeInterval(12 * 3600)
        let studied = Set(days.filter { $0.seconds >= 60 }.map(\.key))
        let todayKey = Date.now.dayKey
        HStack(spacing: 12) {
            HStack(spacing: 3) {
                StreakFlame(lit: studied.contains(todayKey)).font(.system(size: 18))
                Text("\(Progress.streak(days))").font(.display(22, .heavy)).monospacedDigit()
            }
            HStack(spacing: 2) {
                ForEach(0..<7, id: \.self) { i in
                    let d = cal.date(byAdding: .day, value: i, to: week)!
                    let key = d.dayKey, done = studied.contains(key), today = key == todayKey, future = d > .now && !today
                    VStack(spacing: 3) {
                        ZStack {
                            if today {
                                Circle().fill(Palette.streak.opacity(0.15)); Circle().strokeBorder(Palette.streak, lineWidth: 2.5)
                                StreakFlame(lit: done).font(.system(size: 11))
                            } else if done {
                                Circle().fill(Palette.streak); Image(systemName: "checkmark").font(.system(size: 11, weight: .black)).foregroundStyle(Palette.ink)
                            } else if future {
                                Circle().strokeBorder(Ink.dayRing, lineWidth: 1.5)
                            } else {
                                Circle().fill(Ink.dayOff)
                            }
                        }
                        .frame(width: 26, height: 26)
                        Text(d.formatted(.dateTime.weekday(.narrow))).font(.system(size: 10, weight: today ? .bold : .regular)).foregroundStyle(today ? Ink.label : Ink.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement()
                    .accessibilityLabel("\(d.formatted(.dateTime.weekday(.wide))): \(done ? "studied" : future ? "not yet" : "missed")\(today ? ", today" : "")")
                }
            }
        }
        .padding(.vertical, 10).padding(.leading, 16).padding(.trailing, 10)
        .glassCard()
    }
}

/// An HSK level as a glow tile: name, lessons done, a bar, words learned. "Up next" marks the level in progress.
struct LevelTile: View {
    let book: Book
    let learned: Set<String>
    var isNext = false
    var body: some View {
        let words = book.lessons.flatMap(\.words)
        let done = words.filter { learned.contains($0.id) }.count
        // The painting's own shape sets the size (full column width), so the scene is never cropped away.
        Color.clear.aspectRatio(1.6, contentMode: .fit)
        .overlay(alignment: .topLeading) {
            // Kept to two short lines at the top left: Baobao and the scene fill the rest of every painting.
            VStack(alignment: .leading, spacing: 2) {
                Text("HSK \(book.level)").font(.display(22, .heavy, relativeTo: .title3))
                Text("\(done)/\(words.count) words").font(.footnote.weight(.semibold)).monospacedDigit().foregroundStyle(Ink.secondary)
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(Ink.label)
            .padding(14)
        }
        .artTile("level-\(min(max(book.level, 1), 6))")
        .overlay(alignment: .topTrailing) {
            if isNext {
                Text("Up next").font(.caption2.weight(.bold)).padding(.horizontal, 9).padding(.vertical, 3)
                    .foregroundStyle(Ink.pillFG).background(Ink.pillBG, in: .capsule).offset(x: -14, y: -9)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// HSK 2.0 / 3.0 as two big buttons: the chosen one in ink with a tick.
struct VersionPicker: View {
    @AppStorage(Settings.version) private var version = HSKVersion.v3.rawValue
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ForEach(HSKVersion.allCases) { v in
                    let on = v.rawValue == version
                    Button { withAnimation(.smooth) { version = v.rawValue } } label: {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(v.label).font(.headline)
                            Text(v.levels).font(.caption).foregroundStyle(on ? Ink.pillFG.opacity(0.7) : Ink.secondary)
                        }
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, minHeight: 62, alignment: .leading)
                        .overlay(alignment: .topTrailing) { if on { Image(systemName: "checkmark").font(.footnote.weight(.bold)).padding(14) } }
                        .foregroundStyle(on ? Ink.pillFG : Ink.label)
                        .background { if on { RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Ink.pillBG).shadow(color: .black.opacity(0.2), radius: 10, y: 6) } }
                        .glassCard(radius: 22)
                    }
                    .buttonStyle(.press)
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            Text("Progress is saved per version.").font(.caption).foregroundStyle(Ink.secondary).padding(.leading, 4)
        }
        .sensoryFeedback(.selection, trigger: version)
    }
}

// MARK: - Small controls

struct SpeakButton: View {
    let text: String
    var size: CGFloat = 40
    var body: some View {
        Button { Speech.shared.say(text); tapped += 1 } label: {
            Image(systemName: "speaker.wave.2.fill").font(.system(size: size * 0.4, weight: .semibold))
                .frame(width: size, height: size).background(Ink.fill, in: .circle).foregroundStyle(Ink.label)
        }
        .buttonStyle(.press)
        .accessibilityLabel("Play \(text)")
        .sensoryFeedback(.impact(weight: .light), trigger: tapped)
    }
    @State private var tapped = 0
}

struct SectionTitle: View {
    let text: String
    var trailing: String? = nil
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(text).font(.display(22, .heavy)).accessibilityAddTraits(.isHeader)
            Spacer()
            if let trailing { Text(trailing).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary) }
        }
        .foregroundStyle(Ink.label)
        .padding(.top, 8)
    }
}

// MARK: - Floating card

/// A card floating over dimmed paper, inset from the screen's edges: it rises and grows into place, and drops away
/// faster than it came. Tapping outside closes it.
private struct FloatingCard<Card: View>: ViewModifier {
    @Binding var isPresented: Bool
    let card: () -> Card

    func body(content: Content) -> some View {
        content.overlay {
            // Always here, so each layer below gets its own transition.
            ZStack(alignment: .bottom) {
                if isPresented {
                    Color.black.opacity(0.28).ignoresSafeArea()
                        .onTapGesture { isPresented = false }
                        .transition(.opacity)
                        .accessibilityHidden(true)
                    card()
                        .padding(.horizontal, 24).padding(.top, 28).padding(.bottom, 30)
                        .frame(maxWidth: .infinity)
                        .background(Ink.card, in: .rect(cornerRadius: 46, style: .continuous))
                        .shadow(color: .black.opacity(0.18), radius: 30, y: 10)
                        .padding(8)
                        .transition(.asymmetric(insertion: .move(edge: .bottom).combined(with: .scale(scale: 0.92, anchor: .bottom)),
                                                removal: .move(edge: .bottom)))
                        .accessibilityAddTraits(.isModal)
                }
            }
            .ignoresSafeArea(edges: .bottom)
            .animation(isPresented ? .spring(duration: 0.4, bounce: 0.18) : .easeIn(duration: 0.2), value: isPresented)
        }
    }
}

extension View {
    func floatingCard<Card: View>(isPresented: Binding<Bool>, @ViewBuilder card: @escaping () -> Card) -> some View {
        modifier(FloatingCard(isPresented: isPresented, card: card))
    }
}

/// Shown once when today's study time reaches the daily goal.
struct GoalCard: View {
    let close: () -> Void
    @AppStorage(Settings.dailyGoal) private var goal = 15
    var body: some View {
        VStack(spacing: 10) {
            StreakFlame(lit: true).font(.system(size: 56)).padding(.bottom, 4)
            Text("Daily goal reached").font(.display(28, .black, relativeTo: .title)).foregroundStyle(Ink.label)
            Text("\(goal) minutes of Chinese today. Your streak is safe.")
                .font(.callout).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            Button("Nice", action: close).buttonStyle(.inkPillFull).padding(.top, 10)
        }
    }
}
