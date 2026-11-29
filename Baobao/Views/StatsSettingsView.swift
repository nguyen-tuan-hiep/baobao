import CoreImage.CIFilterBuiltins
import SwiftUI
import SwiftData
import Charts
import UserNotifications

struct StatsView: View {
    @AppStorage(Settings.version) private var versionRaw = HSKVersion.v3.rawValue
    @AppStorage(Settings.dailyGoal) private var goal = 15
    @Query private var days: [StudyDay]
    @Query private var cards: [Card]
    @State private var range = 30

    var body: some View {
        let version = HSKVersion(rawValue: versionRaw) ?? .v3
        let mine = cards.filter { $0.wordId.hasPrefix(version.prefix) }
        let learned = Set(mine.map(\.wordId))
        let books = Catalog.books(version)
        let cal = Calendar.current
        let byKey = Dictionary(days.map { ($0.key, $0.seconds) }, uniquingKeysWith: +)
        let noon = Date.now.studyNoon
        let minutesOn = { (offset: Int) in (byKey[cal.date(byAdding: .day, value: -offset, to: noon)!.dayKey] ?? 0) / 60 }
        let series = (0..<range).reversed().map { i in (cal.startOfDay(for: cal.date(byAdding: .day, value: -i, to: noon)!), minutesOn(i)) }
        let total = days.reduce(0) { $0 + $1.seconds } / 60
        let thisWeek = (0..<7).reduce(0) { $0 + minutesOn($1) }, lastWeek = (7..<14).reduce(0) { $0 + minutesOn($1) }
        let lessons = books.flatMap(\.lessons)
        let lessonsDone = lessons.filter { $0.words.allSatisfy { learned.contains($0.id) } }.count
        let today = Progress.minutes(days)
        let forecast = (0..<7).map { i -> (Date, Int) in
            let day = cal.date(byAdding: .day, value: i, to: noon)!
            let end = day.dayEnd, start = end.addingTimeInterval(-86_400)
            return (cal.startOfDay(for: day), mine.filter { (i == 0 || $0.due >= start) && $0.due < end }.count)
        }

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                PageHeader(eyebrow: "Your progress", title: "Stats")

                WordCloud(count: mine.count, words: mine.compactMap { Catalog.wordIndex[$0.wordId]?.word })

                VStack(alignment: .leading, spacing: 12) {
                    Text("Total study time").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    Text("\(Text(total >= 60 ? (Double(total) / 60).formatted(.number.precision(.fractionLength(1))) : "\(total)").font(.display(40, .black)))\(Text(total >= 60 ? " hours" : " min").font(.display(20, .bold)))")
                    Label("\(thisWeek - lastWeek >= 0 ? "+" : "")\(thisWeek - lastWeek) min vs last week", systemImage: thisWeek >= lastWeek ? "arrowtriangle.up.fill" : "arrowtriangle.down.fill")
                        .font(.caption.weight(.semibold)).foregroundStyle(thisWeek >= lastWeek ? Palette.good : Palette.tone(1))
                    Segmented(options: [(7, "7 days"), (30, "30 days"), (90, "90 days")], selection: $range).padding(.top, 4)
                    StudyChart(series: series, goal: goal)
                        .animation(.smooth, value: range)
                }
                .padding(20)
                .glassCard(radius: 32)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    tile("Lessons", "\(lessonsDone)", "/\(lessons.count)", Double(lessonsDone) / Double(max(1, lessons.count))) { Glyph("lessons", size: 26) }
                    tile("Today", "\(today)", "/\(goal) min", Double(today) / Double(goal)) { Glyph("today", size: 26) }
                    tile("Streak", "\(Progress.streak(days))", " days", nil) { StreakFlame(lit: today > 0, size: 26) }
                    tile("Words", "\(mine.count)", " learned", nil) { Glyph("words", size: 26) }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Coming up").font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                    Chart(forecast, id: \.0) { d, n in
                        BarMark(x: .value("Day", d, unit: .day), y: .value("Cards", n), width: .ratio(0.55))
                            .foregroundStyle(Glow.deep(Palette.lilac)).clipShape(Capsule())
                            .annotation(position: .top) { if n > 0 { Text("\(n)").font(.caption2.weight(.bold)).foregroundStyle(Ink.secondary) } }
                    }
                    .chartYAxis(.hidden)
                    .chartXAxis { AxisMarks(values: .stride(by: .day)) { AxisValueLabel(format: .dateTime.weekday(.narrow)) } }
                    .frame(height: 120)
                }
                .padding(20)
                .glassCard(radius: 32)

                SectionTitle(text: "Progress by level")
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                    ForEach(books) { LevelTile(book: $0, learned: learned) }
                }
            }
            .foregroundStyle(Ink.label)
            .page()
        }
        .syncRefreshable()
        .background(Ink.paper)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func tile(_ title: String, _ value: String, _ unit: String, _ bar: Double?, @ViewBuilder icon: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary)
                Spacer()
                icon().frame(width: 42, height: 42).background(Ink.fill, in: .circle)
            }
            Text("\(Text(value).font(.display(28, .black)))\(Text(unit).font(.footnote.weight(.semibold)).foregroundStyle(Ink.secondary))").monospacedDigit()
            if let bar { ProgressBar(value: bar, height: 5) } else { Spacer(minLength: 5) }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard(radius: 26)
        .accessibilityElement(children: .combine)
    }
}

/// Minutes per day with the goal line. Holds its own scrub selection, so dragging along it redraws only the chart.
private struct StudyChart: View {
    let series: [(Date, Int)]
    let goal: Int
    @State private var picked: Date?

    var body: some View {
        let cal = Calendar.current
        Chart {
            ForEach(series, id: \.0) { d, m in
                BarMark(x: .value("Day", d, unit: .day), y: .value("Minutes", m), width: .ratio(0.5))
                    .foregroundStyle(Ink.label.opacity(picked == nil || cal.isDate(d, inSameDayAs: picked!) ? 1 : 0.3))
                    .clipShape(Capsule())
            }
            RuleMark(y: .value("Goal", goal)).lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 4])).foregroundStyle(Palette.streak)
            if let picked, let hit = series.first(where: { cal.isDate($0.0, inSameDayAs: picked) }) {
                RuleMark(x: .value("Day", hit.0, unit: .day)).foregroundStyle(.clear)
                    .annotation(position: .top, overflowResolution: .init(x: .fit, y: .disabled)) {
                        Text("\(hit.1) min · \(hit.0.formatted(.dateTime.month(.abbreviated).day()))").font(.caption.weight(.bold))
                            .padding(.horizontal, 10).padding(.vertical, 5).foregroundStyle(Ink.pillFG).background(Ink.pillBG, in: .capsule)
                    }
            }
        }
        .chartXSelection(value: $picked)
        .chartYAxis(.hidden)
        .frame(height: 170)
    }
}

/// Native grouped settings, one section per topic, as in the system Settings app.
struct SettingsView: View {
    @AppStorage(Settings.version) private var version = HSKVersion.v3.rawValue
    @AppStorage(Settings.dailyGoal) private var goal = 15
    @AppStorage(Settings.speechRate) private var rate = Settings.defaultRate
    @AppStorage(Settings.theme) private var theme = "system"
    @AppStorage(Settings.retention) private var retention = Settings.defaultRetention
    @AppStorage(Settings.maxInterval) private var maxInterval = Settings.defaultMaxInterval
    @AppStorage(Settings.learnAhead) private var learnAhead = Settings.defaultLearnAhead
    @AppStorage(Settings.newPerDay) private var newPerDay = Settings.defaultNewPerDay
    @AppStorage(Settings.reminders) private var reminders = true
    @AppStorage(Settings.reminderTime) private var reminderTime = -1
    @AppStorage(Settings.soundEffects) private var soundEffects = true
    /// Notifications turned off for Baobao in the iOS Settings app, where only the user can turn them back on.
    @State private var notificationsDenied = false
    @Environment(\.scenePhase) private var phase
    @Environment(\.modelContext) private var context
    @State private var exportFile: BackupFile?
    @State private var importing = false
    @State private var pending: Backup.Contents?
    @State private var erasing = false
    @State private var message: String?

    private func checkNotifications() async {
        notificationsDenied = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .denied
    }

    var body: some View {
        let defaults = retention == Settings.defaultRetention && maxInterval == Settings.defaultMaxInterval && learnAhead == Settings.defaultLearnAhead
            && newPerDay == Settings.defaultNewPerDay
        Form {
            Section {
                Stepper(value: $goal, in: 5...120, step: 5) {
                    Label { HStack { Text("Daily goal"); Spacer(); Text("\(goal) min").foregroundStyle(.secondary) } } icon: { Image(systemName: "target") }
                }
                Picker(selection: $version) {
                    ForEach(HSKVersion.allCases) { Text("\($0.label) · \($0.levels)").tag($0.rawValue) }
                } label: { Label("Course", systemImage: "books.vertical") }
            } footer: { Text("Progress is saved per version.") }

            Section {
                Toggle(isOn: $reminders) { Label("Review reminders", systemImage: "bell.badge") }
                    .onChange(of: reminders) { _, on in if on { Task { await Reminders.requestPermission(); await checkNotifications() } } }
                if reminders {
                    Picker(selection: $reminderTime) {
                        Text("When words are due").tag(-1)
                        ForEach(Array(stride(from: 6 * 60, to: 24 * 60, by: 30)), id: \.self) { Text(String(format: "%02d:%02d", $0 / 60, $0 % 60)).tag($0) }
                    } label: { Label("Remind at", systemImage: "clock") }
                }
                if reminders && notificationsDenied {
                    Button("Allow Notifications in Settings", systemImage: "gear") {
                        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { UIApplication.shared.open(url) }
                    }
                }
            } footer: {
                Text(reminders && notificationsDenied ? "Notifications are off for Baobao in iOS Settings, so no reminders arrive."
                     : reminderTime < 0 ? "A notification when words are due for review."
                     : String(format: "One notification at %02d:%02d on days with words to review.", reminderTime / 60, reminderTime % 60))
            }
            .task(id: phase) { await checkNotifications() }

            Section {
                Picker(selection: $retention) {
                    ForEach([0.8, 0.85, 0.9, 0.95, 0.99], id: \.self) { Text("\(Int(($0 * 100).rounded()))%").tag($0) }
                } label: { Label("Desired retention", systemImage: "brain.head.profile") }
                Picker(selection: $newPerDay) {
                    ForEach([5, 10, 15, 20, 30], id: \.self) { Text("\($0)").tag($0) }
                } label: { Label("New words a day", systemImage: "square.stack.3d.up") }
                Picker(selection: $maxInterval) {
                    ForEach([(365, "1 year"), (1095, "3 years"), (1825, "5 years"), (2920, "8 years"), (3650, "10 years")], id: \.0) { Text($0.1).tag($0.0) }
                } label: { Label("Maximum interval", systemImage: "calendar") }
                Picker(selection: $learnAhead) {
                    ForEach([(0, "Off"), (10, "10 min"), (20, "20 min"), (30, "30 min"), (60, "60 min")], id: \.0) { Text($0.1).tag($0.0) }
                } label: { Label("Learn ahead", systemImage: "forward") }
                Button("Restore Defaults", systemImage: "arrow.counterclockwise") {
                    retention = Settings.defaultRetention; maxInterval = Settings.defaultMaxInterval; learnAhead = Settings.defaultLearnAhead
                    newPerDay = Settings.defaultNewPerDay
                }
                .disabled(defaults)
            } header: { Text("Spaced repetition · FSRS-6") } footer: {
                Text(retentionNote + " Changes apply to future answers; cards already scheduled keep their dates.")
            }

            Section {
                // AVSpeech's normal pace is a rate of 0.5, so the multiplier is rate / 0.5.
                LabeledContent { Text((rate / 0.5).formatted(.number.precision(.fractionLength(1))) + "×") } label: { Label("Speed", systemImage: "speedometer") }
                Slider(value: $rate, in: 0.2...0.6, step: 0.05) {
                    Text("Speed")
                } minimumValueLabel: { Image(systemName: "tortoise.fill") } maximumValueLabel: { Image(systemName: "hare.fill") }
                Button("Test Voice", systemImage: "speaker.wave.2.fill") { Speech.shared.say("你好，欢迎学习中文。") }
            } header: { Text("Speech") } footer: {
                Text("Uses the Chinese voice on this iPhone. Better voices can be downloaded in Settings › Accessibility › Spoken Content.")
            }

            Section {
                Toggle(isOn: $soundEffects) { Label("Sound effects", systemImage: "speaker.wave.2") }
            } footer: {
                Text("Short sounds when you learn words, answer a card, finish a lesson or reach your daily goal. The voice that reads words aloud stays on.")
            }

            Section("Appearance") {
                Picker(selection: $theme) {
                    Text("System").tag("system"); Text("Light").tag("light"); Text("Dark").tag("dark")
                } label: { Label("Theme", systemImage: "circle.lefthalf.filled") }
                AppIconPicker()
            }

            SyncSection()

            Section {
                Button("Export Backup", systemImage: "square.and.arrow.up") {
                    do { exportFile = BackupFile(data: try Backup.export(context)) } catch { message = error.localizedDescription }
                }
                Button("Restore from Backup", systemImage: "square.and.arrow.down") { importing = true }
                .confirmationDialog("Replace all progress?", isPresented: Binding { pending != nil } set: { if !$0 { pending = nil } }, titleVisibility: .visible) {
            Button("Replace with Backup", role: .destructive) {
                guard let b = pending else { return }
                do { try Backup.restore(b, in: context); message = "Restored \(b.wordCount) words." } catch { message = error.localizedDescription }
            }
        } message: { Text("The backup has \(pending?.wordCount ?? 0) words and \(pending?.reviews.count ?? 0) reviews. Your current progress on this iPhone will be replaced.") }
                Button(role: .destructive) { erasing = true } label: {
                    Label { Text("Erase All Progress") } icon: { Image(systemName: "trash").foregroundStyle(.red) }
                }
                .foregroundStyle(.red)
                .confirmationDialog("Erase all progress?", isPresented: $erasing, titleVisibility: .visible) {
            Button("Erase All Progress", role: .destructive) {
                do { try Backup.erase(context); message = "All progress erased." } catch { message = error.localizedDescription }
            }
        } message: { Text("Learned words, review history and study time are deleted. This cannot be undone. Export a backup first to keep a copy. Sync is turned off; your other devices keep their progress.") }

            } header: { Text("Data") } footer: {
                Text("A JSON file in the same format as the web app, so you can move progress between them. Version \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0").")
            }

        }
        .tint(Ink.label)
        .contentMargins(.bottom, 90, for: .scrollContent)
        .scrollContentBackground(.hidden)
        .background(Ink.paper)
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .sensoryFeedback(.selection, trigger: goal)
        .fileExporter(isPresented: Binding { exportFile != nil } set: { if !$0 { exportFile = nil } }, document: exportFile,
                      contentType: .json, defaultFilename: "hanyu-backup-\(Date.now.dayKey).json") { result in
            if case .failure(let e) = result { message = e.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                let url = try result.get()
                let ok = url.startAccessingSecurityScopedResource()
                defer { if ok { url.stopAccessingSecurityScopedResource() } }
                pending = try Backup.parse(try Data(contentsOf: url))
            } catch { message = error.localizedDescription }
        }
        .alert(message ?? "", isPresented: Binding { message != nil } set: { if !$0 { message = nil } }) { Button("OK") {} }
    }

    private var retentionNote: String {
        retention > 0.97 ? "Very high retention can increase the review workload sharply."
            : retention < 0.85 ? "Fewer reviews, but you are more likely to forget cards between sessions."
            : "Higher retention means shorter intervals and more reviews."
    }
}


/// Sync with the web app and other devices: one private Sync Key, no account.
private struct SyncSection: View {
    @State private var entering = false
    @State private var typed = ""
    @State private var showQR = false
    private var status: Sync.Status { Sync.status }

    var body: some View {
        Section {
            if let key = status.key {
                LabeledContent {
                    Text(key).font(.footnote.monospaced()).textSelection(.enabled).multilineTextAlignment(.trailing)
                } label: { Label("Sync Key", systemImage: "key") }
                Button("Copy Key", systemImage: "doc.on.doc") { UIPasteboard.general.string = key }
                if let web = Sync.web {
                    Button("Show QR Code for the Web", systemImage: "qrcode") { showQR = true }
                        .sheet(isPresented: $showQR) { PairingCode(link: "\(web.absoluteString)#sync=\(key)") }
                }
                Button { Task { await Sync.run() } } label: {
                    LabeledContent {
                        if status.syncing { ProgressView() }
                        else if let last = status.lastSync { Text(last, format: .relative(presentation: .named)) }
                    } label: { Label("Sync Now", systemImage: "arrow.triangle.2.circlepath") }
                }
                .disabled(status.syncing)
                Button(role: .destructive) { Sync.setKey(nil) } label: {
                    Label { Text("Turn Off Sync") } icon: { Image(systemName: "icloud.slash").foregroundStyle(.red) }
                }
                .foregroundStyle(.red)
            } else {
                Button("Turn On Sync", systemImage: "arrow.triangle.2.circlepath") { Sync.setKey(Sync.newKey()) }
                Button("Use a Key I Already Have", systemImage: "key") { typed = ""; entering = true }
            }
        } header: { Text("Sync") } footer: {
            if let error = status.error { Text(error).foregroundStyle(.red) }
            else if status.key != nil { Text("Enter this key in the web app (Settings › Sync) or on another iPhone or iPad. Anyone with the key can see and change your progress, so keep it private.") }
            else { Text("Keep progress the same on the web and your other devices. No account: your devices share a private Sync Key.") }
        }
        .alert("Sync Key", isPresented: $entering) {
            TextField("XXXX-XXXX-…", text: $typed).keyboardType(.asciiCapable).textInputAutocapitalization(.characters).autocorrectionDisabled().font(.body.monospaced())
            Button("Cancel", role: .cancel) {}
            Button("Connect") { if let k = Sync.normalize(typed) { Sync.setKey(k) } else { Sync.status.error = "A Sync Key has 32 letters and digits." } }
        } message: { Text("The key from Settings › Sync on your other device.") }
    }
}

/// The pairing link as a QR code: scanned with the camera, it opens the web app already connected.
private struct PairingCode: View {
    let link: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let image = Self.qr(link) {
                    Image(uiImage: image).interpolation(.none).resizable().scaledToFit().frame(maxWidth: 260)
                        .padding(16).background(.white, in: .rect(cornerRadius: 20, style: .continuous))
                }
                Text("Scan with the camera on the device that has the web app open, or open the link there.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
            .padding(24)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Close", systemImage: "xmark") { dismiss() } } }
        }
        .presentationDetents([.medium])
    }

    private static func qr(_ text: String) -> UIImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8); f.correctionLevel = "M"
        guard let out = f.outputImage, let cg = CIContext().createCGImage(out, from: out.extent) else { return nil }
        return UIImage(cgImage: cg)
    }
}

/// The home screen icon: Baobao, or one of seven other pictures of Chinese.
private struct AppIconPicker: View {
    /// `name` is the alternate icon's asset (nil for the main one); `art` a small copy the picker can show.
    private static let icons: [(name: String?, art: String, label: String)] = [
        (nil, "icon-classic", "Classic"), ("AppIcon-Brush", "icon-brush", "Brush"), ("AppIcon-Panda", "icon-panda", "Panda"),
        ("AppIcon-Steamer", "icon-steamer", "Steamer"), ("AppIcon-Lantern", "icon-lantern", "Lantern"), ("AppIcon-Tea", "icon-tea", "Tea"),
        ("AppIcon-Fan", "icon-fan", "Fan"), ("AppIcon-Hello", "icon-hello", "Hello"),
    ]
    @State private var current = UIApplication.shared.alternateIconName

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("App icon", systemImage: "app.badge")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(Self.icons, id: \.art) { icon in
                        let on = current == icon.name
                        Button { choose(icon.name) } label: {
                            VStack(spacing: 6) {
                                Image(icon.art).resizable().frame(width: 60, height: 60)
                                    .clipShape(.rect(cornerRadius: 14, style: .continuous))
                                    .padding(4)
                                    .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Ink.label, lineWidth: 2.5).opacity(on ? 1 : 0) }
                                    .scaleEffect(on ? 1 : 0.92)
                                Text(icon.label).font(.caption.weight(on ? .bold : .regular)).foregroundStyle(on ? Ink.label : Ink.secondary)
                            }
                        }
                        .buttonStyle(.press)
                        .accessibilityLabel("\(icon.label) icon")
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                .padding(.vertical, 2)
            }
            .scrollClipDisabled()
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
