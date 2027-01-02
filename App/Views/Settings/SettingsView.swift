import SwiftData
import SwiftUI
import UserNotifications

/// The pages Settings is split into, one per topic.
enum SettingsPage: Hashable {
    case goals, repetition, appearance, sound, ai, sync, data

    var title: String {
        switch self {
        case .goals: "Goal & Reminders"
        case .repetition: "Spaced Repetition"
        case .appearance: "Appearance"
        case .sound: "Sound & Voice"
        case .ai: "AI"
        case .sync: "Sync"
        case .data: "Backup & Data"
        }
    }
    var eyebrow: String { self == .repetition ? "Settings · FSRS-6" : "Settings" }
    var icon: Icon {
        switch self {
        case .goals: .target
        case .repetition: .brain
        case .appearance: .theme
        case .sound: .sound
        case .ai: .ai
        case .sync: .cloud
        case .data: .backup
        }
    }
    var pose: Pose {
        switch self {
        case .goals: .goal
        case .repetition: .cards
        case .appearance: .paint
        case .sound: .headphones
        case .ai: .robot
        case .sync: .sync
        case .data: .backup
        }
    }
}

/// Settings: a list of its pages, or one of them (`page`). One view for both, as they share the sheets and alerts.
struct SettingsView: View {
    var page: SettingsPage?
    /// The window is wider than tall: the theme's pictures turn with it.
    @State private var wide = false
    @AppStorage(Settings.dailyGoal) private var goal = 15
    @AppStorage(Settings.speechRate) private var rate = Settings.defaultRate
    @AppStorage(Settings.theme) private var theme = "system"
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    @AppStorage(Settings.event) private var event = SeasonEvent.none
    @AppStorage(Settings.retention) private var retention = Settings.defaultRetention
    @AppStorage(Settings.maxInterval) private var maxInterval = Settings.defaultMaxInterval
    @AppStorage(Settings.learnAhead) private var learnAhead = Settings.defaultLearnAhead
    @AppStorage(Settings.newPerDay) private var newPerDay = Settings.defaultNewPerDay
    @AppStorage(Settings.reminders) private var reminders = true
    @AppStorage(Settings.reminderTime) private var reminderTime = -1
    @AppStorage(Settings.soundEffects) private var soundEffects = true
    /// What in the iOS Settings app keeps reminders from showing, if anything: only the user can change it, there.
    @State private var blocked: String?
    @State private var pickingTime = false
    /// Whether it's time to optimize; empty until the reviews are counted.
    @State private var optimizing = ""
    @State private var dial: Dial?
    @Environment(\.scenePhase) private var phase
    @Environment(\.horizontalSizeClass) private var size
    @Environment(\.modelContext) private var context
    @State private var exportFile: BackupFile?
    @State private var importing = false
    @State private var message: String?
    /// Bytes the AI's answers and the stroke orders take up.
    @State private var kept = (ai: 0, strokes: 0)

    private func measure() { kept = (Gemini.keptSize, StrokeStore.size) }

    /// A row that deletes something kept on this device, with the space it takes.
    private func eraser(_ name: String, _ bytes: Int, icon: Icon, ask: @escaping () -> Void) -> some View {
        Button(role: .destructive, action: ask) {
            HStack {
                Label { Text(name) } icon: { IconView(icon: icon) }
                Spacer()
                Text(bytes == 0 ? "None" : bytes.formatted(.byteCount(style: .file))).foregroundStyle(Ink.secondary)
            }
        }
        .foregroundStyle(bytes == 0 ? AnyShapeStyle(Ink.secondary) : AnyShapeStyle(.red))
        .disabled(bytes == 0)
    }

    private func checkNotifications() async {
        // Focus can't be read here, so it isn't named.
        let s = await UNUserNotificationCenter.current().notificationSettings()
        blocked = s.authorizationStatus == .denied ? "Notifications are off for Baobao in iOS Settings, so no reminders arrive."
            : s.authorizationStatus != .authorized ? nil
            : s.scheduledDeliverySetting == .enabled ? "iOS keeps Baobao's reminders for the Scheduled Summary, so they don't arrive on time."
            : s.alertSetting == .disabled ? "Alerts are off for Baobao in iOS Settings, so reminders arrive without a banner."
            : s.lockScreenSetting == .disabled ? "Baobao's reminders are kept off the Lock Screen in iOS Settings." : nil
    }

    /// A row of the AI choice: its name, and a filled mark on the one in use.
    private func engine(_ name: String, on: Bool, pick: @escaping () -> Void) -> some View {
        Button(action: pick) {
            HStack { Label(name, icon: .ai).foregroundStyle(Ink.label); Spacer(); PickMark(on: on) }
                .contentShape(.rect)
        }
        .accessibilityAddTraits(on ? .isSelected : [])
        .sensoryFeedback(.selection, trigger: on)
    }

    /// The pages, in groups, each with what it is set to now.
    @ViewBuilder private var index: some View {
        Section {
            link(.goals, "\(goal) min")
            link(.repetition, Self.percent(retention))
        } header: { Text("Learning") } footer: { if reminders, let blocked { Text(blocked) } }
        Section("App") {
            link(.appearance, theme.capitalized)
            link(.sound, Self.speed(rate))
            link(.ai, Gemini.shared.onDevice ? "Apple" : "Gemini")
        }
        Section {
            link(.sync, Sync.status.error != nil ? "Error" : Sync.status.key != nil ? "On" : "Off")
            link(.data, "")
        } header: { Text("Your progress") } footer: {
            Text("Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")")
        }
    }

    private func link(_ page: SettingsPage, _ value: String) -> some View {
        NavigationLink(value: page) {
            LabeledContent {
                HStack(spacing: 8) { Text(value); Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary) }
            } label: { Label(page.title, icon: page.icon) }
                .contentShape(.rect)
        }
    }

    @ViewBuilder private func sections(_ page: SettingsPage) -> some View {
        let when = reminderTime < 0 ? "A notification when words are due for review."
            : "One notification at \(clock(reminderTime)) on days with words to review."
        let defaults = retention == Settings.defaultRetention && maxInterval == Settings.defaultMaxInterval && learnAhead == Settings.defaultLearnAhead
            && newPerDay == Settings.defaultNewPerDay
        switch page {
        case .goals:
            Section {
                dialRow("Daily goal", .target, "\(goal) min", .goal)
            }

            Section {
                Toggle(isOn: $reminders) { Label("Review reminders", icon: .bell) }
                    .onChange(of: reminders) { _, on in if on { Task { await Reminders.requestPermission(); await checkNotifications() } } }
                if reminders {
                    Button { pickingTime = true } label: {
                        LabeledContent { Text(reminderTime < 0 ? "When due" : clock(reminderTime)) } label: { Label("Remind at", icon: .clock) }
                            .contentShape(.rect)
                    }
                    .tint(Ink.label)
                }
                if reminders && blocked != nil {
                    Button("Open Notification Settings", icon: .gear) {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
            } footer: { Group {
                Text(reminders ? blocked ?? when : when)
            }.font(.ui(.footnote)) }
        case .repetition:
            Section {
                dialRow("Desired retention", .brain, Self.percent(retention), .retention)
                dialRow("New words a day", .cards, "\(newPerDay)", .newPerDay)
                dialRow("Maximum interval", .calendar, Self.years(maxInterval), .maxInterval)
                dialRow("Learn ahead", .forward, Self.minutes(learnAhead), .learnAhead)
                NavigationLink { OptimizeView().eventSky().innerPage() } label: {
                    LabeledContent { HStack(spacing: 8) { Text(optimizing); Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary) } } label: { Label("Optimize", icon: .sliders) }
                }
                .task { optimizing = await Optimizer.material(context.container).ready ? "Ready" : FSRS.weights == .standard ? "Not yet" : "Yours" }
                Button("Restore Defaults", icon: .reset) {
                    retention = Settings.defaultRetention; maxInterval = Settings.defaultMaxInterval; learnAhead = Settings.defaultLearnAhead
                    newPerDay = Settings.defaultNewPerDay
                }
                .disabled(defaults)
            } footer: { Group {
                Text(retentionNote + " Changes apply to future answers; cards already scheduled keep their dates.")
            }.font(.ui(.footnote)) }
        case .sound:
            Section {
                dialRow("Speed", .speed, Self.speed(rate), .speed)
                Button("Test Voice", icon: .speaker) { Speech.shared.say("你好，欢迎学习中文。") }
            } header: { Text("Voice") } footer: { Group {
                Text("Uses the Chinese voice on this device. Better voices can be downloaded in Settings › Accessibility › Spoken Content.")
            }.font(.ui(.footnote)) }
            Section {
                Toggle(isOn: $soundEffects) { Label("Sound effects", icon: .note) }
            } header: { Text("Effects") } footer: { Group {
                Text("Short sounds when you learn words, answer a card, finish a lesson, reach your daily goal or tap an event's scene on Home. The voice that reads words aloud stays on.")
            }.font(.ui(.footnote)) }
        case .ai:
            Section {
                // One or the other answers: a choice of two, not two switches.
                engine("Gemini", on: !Gemini.shared.onDevice) { Gemini.shared.onDevice = false }
                // Not offered where the device can never run it; greyed where it can't yet (off, downloading): the footer says why.
                if OnDevice.supported {
                    engine("Apple Intelligence", on: Gemini.shared.onDevice) { Gemini.shared.onDevice = true }
                        .disabled(!OnDevice.available && !Gemini.shared.onDevice)
                }
                // Key and model are Google's: only Gemini needs them.
                if !Gemini.shared.onDevice {
                    NavigationLink { AISettingsView().eventSky().innerPage() } label: {
                        LabeledContent {
                            HStack(spacing: 8) {
                                Text(Gemini.shared.key == nil ? "No key" : "\(Gemini.shared.usage(days: 1).values.reduce(0) { $0 + $1.requests }) today")
                                Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
                            }
                        } label: { Label("Gemini Key & Model", icon: .key) }
                    }
                }
            } footer: { Group {
                if !OnDevice.supported { Text("Explanations and example sentences for words, with your own free Gemini key.") }
                else if let why = OnDevice.unavailableReason { Text("\(why) Gemini answers instead, with your own free key.") }
                else if !OnDevice.speaksVietnamese { Text("Apple Intelligence on this device doesn't write Vietnamese yet, so its answers may fail or read poorly. Gemini is the better choice here.") }
                else { Text("Apple Intelligence is free, offline and private, but a smaller model than Gemini, so check Hán Việt readings against the course. Gemini needs your own free key.") }
            }.font(.ui(.footnote)) }
        case .appearance:
            Section { ThemePicker(theme: $theme, wide: wide).padding(.vertical, 8) }
            Section {
                PicturePicker("Mascot", icon: .mascot, selection: Binding { mascot.rawValue } set: { mascot = Mascot(rawValue: $0) ?? .baobao },
                              options: Mascot.allCases.map { ($0.rawValue, $0.name, "\($0.about.han) · \($0.about.note)") }) {
                    MascotMark(only: Mascot(rawValue: $0)).frame(width: 84, height: 84)
                }
            } footer: { Text("Who keeps you company on every page. Widgets and the Lock Screen follow.") }
            Section {
                PicturePicker("Event", icon: .event, selection: Binding { event.rawValue } set: { event = SeasonEvent(rawValue: $0) ?? .none },
                              options: SeasonEvent.allCases.map { ($0.rawValue, $0.name, $0.note) }) { value in
                    if let event = SeasonEvent(rawValue: value), event != .none {
                        EventPicture(event: event, mascot: mascot).frame(height: 84)
                    } else {
                        MascotMark(mood: .happy, pose: MascotPose(armR: 1.9)).frame(width: 84, height: 84)
                    }
                }
            } footer: { Text("An event puts a scene to tap on Home and something falling over the whole app.") }
            Section { AppIconPicker(mascot: mascot).padding(.vertical, 12) }
        case .sync:
            SyncSection()
        case .data:
            Section {
                Button("Export Backup", icon: .upload) {
                    do { exportFile = BackupFile(data: try Backup.export(context)) } catch { message = error.localizedDescription }
                }
                Button("Restore from Backup", icon: .download) { importing = true }
                Button(role: .destructive) {
                    confirmDestructive("Erase all progress?", message: "Learned words, review history, study time and achievements are deleted. This cannot be undone. Export a backup first to keep a copy. Sync is turned off; your other devices keep their progress.", action: "Erase All Progress") {
                        do { try Backup.erase(context); message = "All progress erased." } catch { message = error.localizedDescription }
                    }
                } label: {
                    Label { Text("Erase All Progress") } icon: { IconView(icon: .trash) }
                }
                .foregroundStyle(.red)
            } footer: { Group {
                Text("A JSON file in the same format as the web app, so you can move progress between them.")
            }.font(.ui(.footnote)) }
            Section {
                eraser("Delete AI Data", kept.ai, icon: .aiErase) {
                    confirmDestructive("Delete all AI data?", message: "Every chat, word explanation and lesson dialogue is deleted from this device. This cannot be undone. Your learning progress and Gemini key stay.", action: "Delete AI Data") {
                        do { try Gemini.shared.eraseKept() } catch { message = error.localizedDescription }
                        measure()
                    }
                }
                eraser("Clear Stroke Cache", kept.strokes, icon: .strokeErase) {
                    confirmDestructive("Clear the stroke cache?", message: "Stroke orders are downloaded again when you open a word, which needs the internet.", action: "Clear Cache") {
                        do { try StrokeStore.clear() } catch { message = error.localizedDescription }
                        measure()
                    }
                }
            } header: { Text("On this device") } footer: { Text("AI answers are kept only here: they are not synced and not in a backup.").font(.ui(.footnote)) }
            .onAppear(perform: measure)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                PageHeader(eyebrow: page?.eyebrow ?? "Make it yours", title: page?.title ?? "Settings", pose: page?.pose ?? .settings).padding(.bottom, 10)
                FormStack { if let page { sections(page) } else { index } }
                .font(.ui(.body, .bold))
            }
            .page()
        }
        .tint(Ink.label)
        .toggleStyle(SwitchToggleStyle(tint: Palette.switchOn))
        // On the page, not the reminders section: FormStack redraws sections, and a section's own task may not run.
        .task(id: phase) { await checkNotifications() }
        .contentMargins(.bottom, 90, for: .scrollContent)
        .onGeometryChange(for: Bool.self) { $0.size.width + $0.safeAreaInsets.leading > $0.size.height + $0.safeAreaInsets.top + $0.safeAreaInsets.bottom } action: { wide = $0 }
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let page, size != .regular {
                ToolbarItem(placement: .principal) { IconView(icon: page.icon, size: 30) }.sharedBackgroundVisibility(.hidden)
            }
        }
        .sheet(item: $dial) { dialSheet($0) }
        .sheet(isPresented: $pickingTime) { ReminderTimeSheet(time: $reminderTime).presentationDetents([.height(500)]) }
        .fileExporter(isPresented: Binding { exportFile != nil } set: { if !$0 { exportFile = nil } }, document: exportFile,
                      contentType: .json, defaultFilename: "hanyu-backup-\(Date.now.dayKey).json") { result in
            if case .failure(let e) = result { message = e.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                let b = try Backup.parse(try Data(contentsOf: url))
                confirmDestructive("Replace all progress?", message: "The backup has \(b.wordCount) words and \(b.reviewCount) reviews. Your current progress on this device will be replaced.", action: "Replace with Backup") {
                    do { try Backup.restore(b, in: context); message = "Restored \(b.wordCount) words." } catch { message = error.localizedDescription }
                }
            } catch { message = error.localizedDescription }
        }
        .alert(message ?? "", isPresented: Binding { message != nil } set: { if !$0 { message = nil } }) { Button("OK") {} }
    }

    private enum Dial: Identifiable {
        case goal, retention, newPerDay, maxInterval, learnAhead, speed
        var id: Self { self }
    }

    /// A row that shows a numeric setting and opens its ruler.
    private func dialRow(_ title: String, _ icon: Icon, _ value: String, _ d: Dial) -> some View {
        Button { dial = d } label: {
            LabeledContent { Text(value) } label: { Label(title, icon: icon) }.contentShape(.rect)
        }
    }

    @ViewBuilder private func dialSheet(_ d: Dial) -> some View {
        switch d {
        case .goal:
            ValueSheet("Daily goal", icon: .target, selection: $goal, values: [5, 10, 15, 20, 30, 45, 60], text: { "\($0) min" }) { "\($0)" }
        case .retention:
            ValueSheet("Desired retention", icon: .brain, selection: $retention, values: [0.8, 0.85, 0.9, 0.95, 0.97, 0.99], text: Self.percent,
                       note: { _ in retentionNote }) { Self.percent($0) }
        case .newPerDay:
            ValueSheet("New words a day", icon: .cards, selection: $newPerDay, values: [5, 10, 15, 20, 30], text: { "\($0)" }, stepper: true) { "\($0)" }
        case .maxInterval:
            ValueSheet("Maximum interval", icon: .calendar, selection: $maxInterval, values: [365, 1095, 1825, 2920, 3650], text: Self.years) { "\($0 / 365)y" }
        case .learnAhead:
            ValueSheet("Learn ahead", icon: .forward, selection: $learnAhead, values: [0, 10, 20, 30, 60], text: Self.minutes) { $0 == 0 ? "Off" : "\($0)m" }
        case .speed:
            // AVSpeech's normal pace is a rate of 0.5, so 0.2…0.6 reads as 0.4×…1.2×; every other stop is labelled.
            ValueSheet("Speed", icon: .speed, selection: $rate, values: (4...12).map { Double($0) / 20 }, text: Self.speed) {
                Int(($0 * 20).rounded()) % 2 == 0 ? Self.speed($0) : nil
            }
        }
    }

    private static func percent(_ r: Double) -> String { "\(Int((r * 100).rounded()))%" }
    private static func years(_ days: Int) -> String { days / 365 == 1 ? "1 year" : "\(days / 365) years" }
    private static func minutes(_ m: Int) -> String { m == 0 ? "Off" : "\(m) min" }
    private static func speed(_ rate: Double) -> String { (rate / 0.5).formatted(.number.precision(.fractionLength(1))) + "×" }

    private var retentionNote: String {
        retention >= 0.97 ? "Very high retention can increase the review workload sharply."
            : retention < 0.85 ? "Fewer reviews, but you are more likely to forget cards between sessions."
            : "Higher retention means shorter intervals and more reviews."
    }
}
