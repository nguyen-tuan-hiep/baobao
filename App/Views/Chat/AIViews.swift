import SwiftUI

/// Settings › AI › Gemini: the key, the model, and what has been used. Apple Intelligence is a row of its own in Settings.
struct AISettingsView: View {
    @Bindable private var ai = Gemini.shared
    @State private var entering = false
    @State private var typed = ""
    @State private var editingLimits = false
    @State private var perDay = ""
    @State private var perMinute = ""
    /// A key was just saved, and its models are still being tested.
    @State private var proving = false
    @State private var readyCard = false
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        // Only models that answered, and only those the picker offers: tests of other models aren't use.
        let today = ai.usage(days: 1).filter { $0.value.requests > 0 && Gemini.suits($0.key) }
        let month = ai.usage(days: 30).filter { $0.value.requests > 0 && Gemini.suits($0.key) }
        Form {
            Group {
                Section {
                    if let key = ai.key {
                        LabeledContent { Text("…" + key.suffix(4)).font(.body.monospaced()) } label: { Label("Key", icon: .key) }
                        Button(role: .destructive) {
                            confirmDestructive("Remove the Gemini key?", message: "Gemini stops answering until you add a key again. Chats and explanations you already have stay.", action: "Remove Key") {
                                proving = false; ai.key = nil; ai.models = []
                            }
                        } label: {
                            Label { Text("Remove Key") } icon: { IconView(icon: .trash) }
                        }
                        .foregroundStyle(.red)
                    } else {
                        Button("Add Key", icon: .plus) { typed = ""; entering = true }
                    }
                    Link(destination: URL(string: "https://aistudio.google.com/apikey")!) { Label("Get a Free Key", icon: .forward) }
                } header: {
                    PageHeader(eyebrow: "Gemini", title: "AI", pose: .key)
                        .textCase(nil).listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 10, trailing: 0))
                } footer: { Group {
                    Text("Explains words with example sentences in the How to Write sheet. The key stays in this device's Keychain; it isn't synced or backed up.")
                }.font(.ui(.footnote)) }

                if ai.key != nil {
                    Section {
                        if ai.checking {
                            HStack(spacing: 12) { Loading(size: 24); Text("Testing each model…").font(.ui(.body, .semibold)).foregroundStyle(Ink.secondary) }
                        } else if ai.models.isEmpty {
                            Button("Load Models", icon: .sync) { Task { await ai.loadModels() } }
                        } else {
                            Picker(selection: $ai.model) {
                                ForEach(ai.models) { Text($0.displayName ?? $0.id).tag($0.id) }
                            } label: { Label("Model", icon: .sliders) }
                        }
                    } header: { Text("Model") } footer: { Group {
                        if let error = ai.lastError { Text(error).foregroundStyle(.red) }
                        else { Text("Only models that answered a test request from this key are listed: one request each, once a week. Lighter models (Flash-Lite) usually allow the most free requests a day.\(ai.model.isEmpty ? "" : " Now: \(ai.model).")") }
                    }.font(.ui(.footnote)) }
                    .task { if ai.models.isEmpty || ai.stale { await ai.loadModels() } }

                    if !ai.model.isEmpty {
                        let used = today[ai.model]?.requests ?? 0, limit = ai.limit(ai.model)
                        Section {
                            meter("Today", used, limit?.perDay)
                            meter("Last minute", ai.lastMinute, limit?.perMinute)
                            Button(limit == nil ? "Set Limits" : "Edit Limits", icon: .sliders) {
                                perDay = limit.map { String($0.perDay) } ?? ""; perMinute = limit.map { String($0.perMinute) } ?? ""
                                editingLimits = true
                            }
                        } header: { Text("Free limit · \(ai.model)") } footer: { Group {
                            if let limit {
                                Text("\(max(0, limit.perDay - used)) requests left today; the count starts again at \(Gemini.resetTime). Google doesn't tell apps the limits, so they're set here: check them in AI Studio.")
                            } else {
                                Text("Google doesn't tell apps the limits. Copy this model's from AI Studio › Rate limit.")
                            }
                        }.font(.ui(.footnote)) }
                    }
                }

                Section {
                    if today.isEmpty { Text("No requests yet.").foregroundStyle(Ink.secondary) }
                    ForEach(today.keys.sorted(), id: \.self) { usageRow($0, today[$0]!) }
                } header: { Text("Today") } footer: { Group {
                    Text("Google's day, which resets at \(Gemini.resetTime). Free limits are per model and per day; AI Studio shows yours.")
                }.font(.ui(.footnote)) }

                Section {
                    if month.isEmpty { Text("No requests yet.").foregroundStyle(Ink.secondary) }
                    ForEach(month.keys.sorted(), id: \.self) { usageRow($0, month[$0]!) }
                    Link(destination: URL(string: "https://aistudio.google.com/rate-limit")!) { Label("Limits in AI Studio", icon: .chart) }
                } header: { Text("Last 30 days") } footer: { Group {
                    Text("Counted on this device from Gemini's own token counts, and kept for 31 days.")
                }.font(.ui(.footnote)) }
            }
            .font(.ui(.body, .bold))
            .listRowBackground(Ink.group)
        }
        .tint(Ink.label)
        .scrollContentBackground(.hidden)
        .background(Ink.paper)
        .contentMargins(.top, 0, for: .scrollContent)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        // Only once a model has answered: a mistyped key saves too.
        .onChange(of: ai.models.isEmpty) { _, empty in if !empty && proving { proving = false; readyCard = true } }
        .background {
            TopWindow(shown: readyCard) {
                Color.clear.floatingCard(isPresented: $readyCard) { GeminiReadyCard { readyCard = false } }.preferredColorScheme(scheme)
            }
        }
        #if DEBUG
        // Screenshot hook, as Shell's: `-keyCard YES`.
        .task { if UserDefaults.standard.bool(forKey: "keyCard") { try? await Task.sleep(for: .seconds(1)); readyCard = true } }
        #endif
        .alert("Gemini API Key", isPresented: $entering) {
            SecureField("AIza…", text: $typed).autocorrectionDisabled().textInputAutocapitalization(.never)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                let key = typed.trimmingCharacters(in: .whitespacesAndNewlines)
                if !key.isEmpty { ai.models = []; proving = true; ai.key = key; Task { await ai.loadModels() } }
            }
        } message: { Text("From Google AI Studio › Get API key.") }
        .alert("Free Limit", isPresented: $editingLimits) {
            TextField("Requests a day", text: $perDay).keyboardType(.numberPad)
            TextField("Requests a minute", text: $perMinute).keyboardType(.numberPad)
            Button("Cancel", role: .cancel) {}
            Button("Use Default") { ai.setLimit(nil, for: ai.model) }
            Button("Save") {
                if let d = Int(perDay), let m = Int(perMinute), d > 0, m > 0 { ai.setLimit(.init(perDay: d, perMinute: m), for: ai.model) }
            }
        } message: { Text("As AI Studio › Rate limit shows them for \(ai.model): RPD and RPM.") }
    }

    /// Used against the limit, with a bar that turns red when it's reached.
    private func meter(_ label: String, _ used: Int, _ limit: Int?) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            LabeledContent(label) { Text(limit.map { "\(used) / \($0)" } ?? "\(used)") }
            if let limit {
                ProgressBar(value: min(1, Double(used) / Double(max(limit, 1))),
                            fill: AnyShapeStyle(Color(hex: used >= limit ? Palette.cherry : Palette.accent)), height: 10)
            }
        }
        .padding(.vertical, 4)
    }

    private func usageRow(_ model: String, _ u: Gemini.Usage) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack {
                Text(model)
                Spacer()
                Text("\(u.requests) request\(u.requests == 1 ? "" : "s")").foregroundStyle(Ink.secondary)
            }
            Text("\(u.input.formatted()) in · \(u.output.formatted()) out" + (u.thoughts > 0 ? " · \(u.thoughts.formatted()) thinking" : "")
                 + (u.errors > 0 ? " · \(u.errors) failed" : ""))
                .font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Shown once a new key works.
private struct GeminiReadyCard: View {
    let close: () -> Void
    private var ai: Gemini { .shared }
    var body: some View {
        VStack(spacing: 10) {
            LiveMascot(.cheer, size: 130)
                .overlay { Burst(reach: 150) }
                .overlay(alignment: .bottomTrailing) {
                    CheckTick(size: 20).foregroundStyle(.white).frame(width: 40, height: 40)
                        .background(Color(hex: Palette.grass), in: .circle)
                }
                .padding(.bottom, 4)
            Text("Gemini is ready").font(.display(28, .black, relativeTo: .title)).foregroundStyle(Ink.label)
            Text("Your key works, and \(ai.models.first { $0.id == ai.model }?.displayName ?? "a model") is picked for you.")
                .font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            Button("Nice", action: close).buttonStyle(.inkPillFull).padding(.top, 10)
        }
        .onAppear { Sfx.play(.goal); UINotificationFeedbackGenerator().notificationOccurred(.success) }
    }
}

/// The word sheet's AI part: the word explained in the chat's blocks, kept once asked.
struct WordAI: View {
    let word: Word
    /// Asks at once when nothing is kept: opened on purpose (Review's AI key), not just scrolled past.
    var auto = false
    @State private var answer: Gemini.Answer?
    @State private var asking = false
    @State private var error: String?
    private var ai: Gemini { .shared }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                HStack(spacing: 6) { IconView(icon: .ai, size: 24); Text("Ask AI").font(.ui(.headline, .heavy)) }.accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
                Spacer()
                if answer != nil && !asking && ai.ready {
                    // No taller than the heading, which keeps its gaps when the key shows.
                    AITools(inset: 0) { AILink("Ask Again", icon: .sync) { ask() } }.padding(.vertical, -8).offset(y: -2)
                }
            }
            VStack(alignment: .leading, spacing: 14) {
                if asking && answer == nil { Loading(size: 40).frame(maxWidth: .infinity) }
                if let answer { content(answer) }
                else if !ai.ready {
                    Text("Add a free Gemini key in Settings › AI to get an explanation, example sentences and a memory tip for this word.")
                        .font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).fixedSize(horizontal: false, vertical: true)
                } else if !asking {
                    Button { ask() } label: { Label { Text("Explain This Word") } icon: { IconView(icon: .aiGlyph, size: 24) } }.buttonStyle(.inkPillFull)
                }
                if let error { Text(error).font(.ui(.footnote, .semibold)).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true) }
                if !ai.usesOnDevice, ai.key != nil, let limit = ai.limit(ai.model) {
                    let used = ai.usage(days: 1)[ai.model]?.requests ?? 0
                    Text("\(used) / \(limit.perDay) free requests today").font(.ui(.caption, .semibold)).foregroundStyle(used >= limit.perDay ? .red : Ink.secondary)
                }
            }
            // Words written so far stay put as more come: cross-fading, they flickered.
            .contentTransition(.identity)
            // What fades out as the card changes height stays inside it.
            .padding(18).frame(maxWidth: .infinity, alignment: .leading).clipShape(.rect(cornerRadius: 28, style: .continuous)).glassCard()
        }
        .wordPopup()
        .task(id: word.id) {
            answer = Gemini.kept(word.id); error = nil
            if auto && answer == nil && ai.ready { ask() }
        }
    }

    private func ask() {
        Task {
            let old = answer
            withAnimation(.smooth) { asking = true; error = nil; answer = nil }
            do {
                // The card grows as the words come.
                let done = try await ai.explain(word, level: Catalog.wordIndex[word.id]?.book.name) { part in
                    withAnimation(.smooth(duration: 0.3)) { answer = part }
                }
                withAnimation(.smooth) { answer = done; asking = false }
            } catch { withAnimation(.smooth) { answer = old; self.error = error.localizedDescription; asking = false } }
        }
    }

    private func heading(_ title: String) -> some View {
        Text(title).font(.ui(.footnote, .heavy)).foregroundStyle(Ink.secondary).textCase(.uppercase).padding(.top, 4)
            .accessibilityAddTraits(.isHeader)
    }

    /// Words set beside this one, each with what tells them apart.
    private func compare(_ title: String, _ items: [Gemini.Compare]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            heading(title)
            ForEach(items, id: \.self) { c in
                VStack(alignment: .leading, spacing: 4) {
                    // The words on one baseline, the speaker centred on them.
                    HStack(spacing: 8) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(c.hanzi).font(.han(22))
                            Text(c.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Palette.accentInk)
                            Text(c.vi).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(2)
                        }
                        Spacer(minLength: 0)
                        SpeakButton(text: c.hanzi, size: 34, plain: true)
                    }
                    Text(c.difference).font(.ui(.subheadline, .semibold)).fixedSize(horizontal: false, vertical: true)
                }
                .padding(12).frame(maxWidth: .infinity, alignment: .leading)
                .background(Ink.fill, in: .rect(cornerRadius: 14, style: .continuous))
            }
        }
    }

    @ViewBuilder private func content(_ a: Gemini.Answer) -> some View {
        if let text = a.text { AnswerParts(parts: Gemini.chatParts(text, writing: asking)) } else { fixed(a) }
        Text([a.model, a.date?.formatted(date: .abbreviated, time: .omitted)].compactMap { $0 }.joined(separator: " · "))
            .font(.ui(.caption, .semibold)).foregroundStyle(Ink.secondary)
    }

    /// Apple Intelligence's answer, or one kept from before Gemini wrote in blocks.
    @ViewBuilder private func fixed(_ a: Gemini.Answer) -> some View {
        Text(a.meaning).font(.ui(.body, .semibold)).fixedSize(horizontal: false, vertical: true)
        if !a.hanviet.isEmpty {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("Hán Việt").font(.ui(.footnote, .bold)).foregroundStyle(Ink.secondary)
                Text(a.hanviet).font(.ui(.body, .heavy))
            }
        }
        ForEach(a.examples, id: \.self) { e in
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(e.hanzi).font(.han(22))
                    Text(e.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Palette.accentInk)
                    Text(e.vi).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                SpeakButton(text: e.hanzi, size: 40, plain: true)
            }
        }
        if let similar = a.similar, !similar.isEmpty { compare("Similar Words", similar) }
        if let lookalike = a.lookalike, !lookalike.isEmpty { compare("Look-Alikes", lookalike) }
        if !a.tip.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                heading("Memory Trick")
                Text("💡 " + a.tip).font(.ui(.callout, .semibold)).fixedSize(horizontal: false, vertical: true)
            }
        }
        if !asking && !ai.usesOnDevice && ai.ready {
            Text("Ask again for a fuller answer, with more examples and exercises.").font(.ui(.caption, .semibold)).foregroundStyle(Ink.secondary)
        }
    }
}

/// A key beside the speaker on Review's card back: the word's AI explanation in its own sheet. Only with a key set.
struct AIButton: View {
    let word: Word
    var size: CGFloat = 40
    @State private var open = false
    var body: some View {
        if Gemini.shared.ready {
            Button { open = true } label: { IconView(icon: .aiGlyph, size: size * 0.6).frame(width: size, height: size) }
                .buttonStyle(Chunky(face: Color(hex: Palette.grape), edge: Palette.edge(Palette.grape),
                                    shape: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous), depth: 3))
                .accessibilityLabel("Explain with AI")
                .sheet(isPresented: $open) { AISheet(word: word) }
        }
    }
}

private struct AISheet: View {
    let word: Word
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 14) {
                        Text(word.hanzi).font(.han(48)).lineLimit(1).minimumScaleFactor(0.5)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(word.pinyin).font(.pinyin(.title3, .heavy)).foregroundStyle(Palette.accentInk)
                            Text(word.meaning).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    WordAI(word: word, auto: true)
                }
                .foregroundStyle(Ink.label)
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
            .background(Ink.paper.opacity(0.7))
            .navigationTitle("AI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { CloseButton() } }
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }
}

/// A lesson's reading: a short dialogue Gemini writes from its words. Words in the course open their sheet; the
/// lesson's own stand out.
struct LessonPassage: View {
    let lesson: Lesson
    let book: Book
    @Binding var open: Word?
    @State private var passage: Gemini.Passage?
    @State private var asking = false
    @State private var error: String?
    @State private var showVi = false
    private var ai: Gemini { .shared }

    var body: some View {
        if ai.ready {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Read").font(.ui(.title3, .heavy)).accessibilityAddTraits(.isHeader)
                    Spacer()
                    if passage != nil && !asking {
                        AITools {
                            AILink(showVi ? "Hide Vietnamese" : "Show Vietnamese", icon: showVi ? .translate : .translateOff) { withAnimation(.smooth) { showVi.toggle() } }
                            AILink("New", icon: .sync) { ask() }
                        }
                    }
                }
                VStack(alignment: .leading, spacing: 14) {
                    if asking && passage == nil { Loading(size: 40).frame(maxWidth: .infinity) }
                    if let passage {
                        Dialogue(passage: passage, highlight: Set(lesson.words.map(\.hanzi)), names: lesson.properNouns, showVi: showVi) { open = $0 }
                    }
                    else if !asking {
                        Text("A short dialogue with this lesson's words, written by AI. Tap a word to see it.")
                            .font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).fixedSize(horizontal: false, vertical: true)
                        Button { ask() } label: { Label { Text("Write a Dialogue") } icon: { IconView(icon: .aiGlyph, size: 24) } }.buttonStyle(.inkPillFull)
                    }
                    if let error { Text(error).font(.ui(.footnote, .semibold)).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true) }
                }
                // Words written so far stay put as more come: cross-fading, they flickered.
                .contentTransition(.identity)
                // What fades out as the card changes height stays inside it.
                .padding(18).frame(maxWidth: .infinity, alignment: .leading).clipShape(.rect(cornerRadius: 28, style: .continuous)).glassCard()
            }
            .padding(.top, 8)
            .task(id: lesson.id) { passage = Gemini.kept("lesson " + lesson.id); error = nil }
            .onChange(of: ai.erased) { passage = nil }
        }
    }

    private func ask() {
        Task {
            let old = passage
            withAnimation(.smooth) { asking = true; error = nil; passage = nil }
            do {
                // The card grows with each line; within one its bubble keeps up with the words, which ran out of it otherwise.
                let done = try await ai.passage(lesson, book: book.name) { part in
                    withAnimation(part.lines.count == passage?.lines.count ? nil : .smooth(duration: 0.3)) { passage = part }
                }
                withAnimation(.smooth) { passage = done; asking = false }
            } catch { withAnimation(.smooth) { passage = old; self.error = error.localizedDescription; asking = false } }
        }
    }
}

/// An AI dialogue as a chat. Course words are links that open their sheet; the highlighted ones stand out.
struct Dialogue: View {
    let passage: Gemini.Passage
    let highlight: Set<String>
    var names: [Word] = []
    var showVi = false
    let open: (Word) -> Void
    @AppStorage(Settings.showPinyin) private var showPinyin = true

    /// Every course word by its hanzi, to find them in the text.
    static let byHanzi = Dictionary(Catalog.wordIndex.values.map { ($0.word.hanzi, $0.word) }, uniquingKeysWith: { a, _ in a })

    var body: some View {
        let p = passage
        // A chat: each speaker keeps one colour and one side, in the order they first speak.
        let speakers = p.lines.map(\.speaker).reduce(into: [String]()) { if !$0.contains($1) { $0.append($1) } }
        VStack(alignment: .leading, spacing: 14) {
            VStack(spacing: 2) {
                Text(p.title).font(.han(28)).fontWeight(.bold)
                Text("AI dialogue · tap a word").font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
            }
            .frame(maxWidth: .infinity).padding(.bottom, 4)
            ForEach(Array(p.lines.enumerated()), id: \.offset) { _, line in
                let who = (speakers.firstIndex(of: line.speaker) ?? 0) % Self.speakerColors.count
                bubble(line, tint: Self.speakerColors[who], ink: Palette.tone(who + 1), right: who % 2 == 1)
            }
            Text([p.model, p.date?.formatted(date: .abbreviated, time: .omitted)].compactMap { $0 }.joined(separator: " · "))
                .font(.ui(.caption2, .semibold)).foregroundStyle(Ink.secondary).frame(maxWidth: .infinity)
        }
        // Words in the text are links: open the sheet instead of a browser.
        .environment(\.openURL, OpenURLAction { url in
            let id = String(url.absoluteString.dropFirst("baobao-word:".count))
            guard url.scheme == "baobao-word", let word = Catalog.wordIndex[id]?.word ?? names.first(where: { $0.id == id }) else { return .discarded }
            open(word)
            return .handled
        })
    }

    private func bubble(_ line: Gemini.Line, tint: UInt32, ink: Color, right: Bool) -> some View {
        let color = Color(hex: tint)
        let card = HStack(alignment: .top, spacing: 6) {
            VStack(alignment: .leading, spacing: 4) {
                Text(text(line, ink: ink)).font(.han(22)).tint(ink)
                if showPinyin { Text(line.pinyin).font(.pinyin(.footnote, .bold)).foregroundStyle(Ink.secondary) }
                if showVi {
                    Rectangle().fill(color.opacity(0.4)).frame(height: 1).padding(.vertical, 2)
                    Text(line.vi).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            SpeakButton(text: line.hanzi, size: 32, plain: true).padding(.top, -2).padding(.trailing, -6)
        }
        .padding(.leading, 14).padding(.trailing, 10).padding(.vertical, 10)
        // Tinted like Review's Again / Hard / Good / Easy keys.
        .modifier(GlassCard(radius: 18, tint: tint))
        return HStack(spacing: 0) {
            if right { Spacer(minLength: 28) }
            // The name sits over the avatar, centred on it, running on over the bubble when it is longer.
            VStack(alignment: right ? .trailing : .leading, spacing: 4) {
                Text(line.speaker).font(.han(13)).fontWeight(.bold).foregroundStyle(ink)
                    .lineLimit(1).frame(minWidth: 38)
                HStack(alignment: .top, spacing: 8) {
                    if right { card; avatar(line.speaker, tint) } else { avatar(line.speaker, tint); card }
                }
            }
            if !right { Spacer(minLength: 28) }
        }
    }

    /// The speaker's first character on a raised coin, like the stops on the lesson path.
    private func avatar(_ name: String, _ tint: UInt32) -> some View {
        Text(String(name.prefix(1))).font(.han(18)).fontWeight(.bold).foregroundStyle(.white)
            .frame(width: 38, height: 38)
            .modifier(Raised(face: Color(hex: tint), edge: Palette.edge(tint), shape: Circle(), depth: 4, pressed: false))
            .accessibilityHidden(true)
    }

    /// Review's answer colours, red, orange, green, blue, one per speaker.
    private static let speakerColors: [UInt32] = [Palette.cherry, Palette.tangerine, Palette.grass, Palette.sky]

    /// The line with its course words as links; the highlighted ones in the speaker's colour.
    private func text(_ line: Gemini.Line, ink: Color) -> AttributedString {
        let mine = highlight
        let names = Dictionary(names.map { ($0.hanzi, $0) }, uniquingKeysWith: { a, _ in a })
        var out = AttributedString()
        // A stray line break in a token would open a gap in the line.
        for token in line.tokens.map({ $0.trimmingCharacters(in: .newlines) }) {
            var piece = AttributedString(token)
            if let word = Self.byHanzi[token] ?? names[token], let url = URL(string: "baobao-word:\(word.id)") {
                piece.link = url
                piece.foregroundColor = mine.contains(token) ? ink : Ink.label
                if mine.contains(token) { piece.underlineStyle = .single }
            }
            out += piece
        }
        return out
    }
}

/// An icon button with its title read aloud, for the AI cards' headers.
/// Icon keys on one glass capsule, like the toolbar's.
private struct AITools<Content: View>: View {
    var inset: CGFloat = 4
    @ViewBuilder let content: Content
    var body: some View {
        HStack(spacing: 2) { content }
            .padding(inset)
            .glassEffect(.regular.interactive(), in: .capsule)
    }
}

/// An icon key; a switch shows its state by its icon, as the toolbar's eye does.
private struct AILink: View {
    let title: String
    let icon: Icon
    let action: () -> Void
    init(_ title: String, icon: Icon, action: @escaping () -> Void) { self.title = title; self.icon = icon; self.action = action }
    var body: some View {
        Button(action: action) {
            IconView(icon: icon, size: 24).frame(width: 48, height: 40)
                .contentShape(.rect)
        }
        .buttonStyle(.press)
        .accessibilityLabel(title)
        .sensoryFeedback(.selection, trigger: icon)
    }
}

