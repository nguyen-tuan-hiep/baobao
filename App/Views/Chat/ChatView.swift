import NaturalLanguage
import SwiftUI

/// Talk with Baobao: questions about Chinese answered by the Gemini model chosen in Settings.
/// The tab opens on a box to ask Baobao, with the kept chats under it; each chat opens on its own page.
struct ChatView: View {
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    @State private var ai = Gemini.shared
    private var chats: [Gemini.Chat] {
        get { Gemini.savedChats }
        nonmutating set { Gemini.savedChats = newValue }
    }
    /// The chat waiting for Baobao's answer; kept here so the answer lands even after its page is closed.
    @State private var askingIn: UUID?
    @State private var typed = Typing()
    @State private var draft = ""
    @FocusState private var boxFocused: Bool
    @State private var startersClosed = false
    /// The template being filled in the box, instead of free text, and what is in its blanks.
    @State private var template: Template?
    @State private var fills: [String] = []
    @FocusState private var blank: Int?
    @Environment(\.horizontalSizeClass) private var size
    /// A new chat opened from the box, with its question.
    @State private var asked: Route?
    /// Picking chats to delete several, or all, at once.
    @State private var selecting = false
    @State private var picked: Set<UUID> = []

    /// A chat's page; a new chat's id is not among the kept ones until its first question is sent.
    struct Route: Hashable { let id: UUID; var question: String? = nil; var kind = Gemini.ChatKind.free }

    /// A question with blanks: the words before and after, and one blank, or a list of two or more ("A, B và C").
    struct Template: Hashable {
        /// How the answer is shaped: told by the button, never guessed from the words typed.
        var kind: Gemini.ChatKind
        var lead: String
        var tail = ""
        var list = false
        /// The blank is a sentence, asked in quotes: “…” nói bằng tiếng Trung thế nào?
        var quote = false
        /// How it reads in the card, the blanks drawn as lines.
        var shown: String { [lead, list ? "___ và ___" : "___", tail].filter { !$0.isEmpty }.joined(separator: " ") }
        /// The question once the blanks are filled.
        func question(_ fills: [String]) -> String {
            let f = fills.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            var middle = f.count < 2 ? f.joined() : f.dropLast().joined(separator: ", ") + " và " + f.last!
            if quote, !middle.isEmpty { middle = "“\(middle)”" }
            return [lead, middle, tail].filter { !$0.isEmpty }.joined(separator: " ")
        }
    }

    private static let starters = [
        Template(kind: .explain, lead: "Giải thích từ"),
        Template(kind: .compare, lead: "Phân biệt", list: true),
        Template(kind: .usage, lead: "Cách dùng"),
        Template(kind: .sentences, lead: "Đặt câu với"),
        Template(kind: .translate, lead: "", tail: "nói bằng tiếng Trung thế nào?", quote: true),
    ]

    /// Whole questions to tap, in place of the chats while there are none: one for each way Baobao answers.
    private static let examples: [AskRow.Question] = [
        .init(icon: .book, name: "Meaning", text: "Giải thích từ 缘分", kind: .explain),
        .init(icon: .cards, name: "Compare", text: "Phân biệt 想 và 要", kind: .compare),
        .init(icon: .target, name: "Usage", text: "Cách dùng 把", kind: .usage),
        .init(icon: .brush, name: "Examples", text: "Đặt câu với 已经", kind: .sentences),
        .init(icon: .translate, name: "Translate", text: "“Hôm nay trời đẹp quá” nói bằng tiếng Trung thế nào?", kind: .translate),
        .init(icon: .lessons, name: "Dialogue", text: "Viết một đoạn hội thoại gọi món ở nhà hàng", kind: .free),
    ]

    var body: some View {
        Group {
            if !ai.ready { ChatSetup() } else { list }
        }
        .rootChrome(.chat)
        .appDestinations()
        .toolbar {
            if ai.ready {
                // The model, the key and today's free requests, one tap from the chats.
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { AISettingsView().eventSky().innerPage() } label: { IconView(icon: .gear, size: 26) }.accessibilityLabel("AI Settings")
                }
            }
        }
        .navigationDestination(item: $asked) { ChatThread(id: $0.id, first: $0.question, kind: $0.kind, askingIn: $askingIn, typed: typed).innerPage() }
    }

    /// Laid out as Saved is: raised rows in a ScrollView, held to delete. Not a List: beside the iPad sidebar
    /// a List took the sidebar's width only at the end of its slide, and jumped.
    private var list: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 16) {
                    PageHeader(eyebrow: "Ask anything about Chinese", title: "Chat", pose: .ai)
                    if chats.isEmpty { Text("Try asking").font(.display(22, .heavy)).foregroundStyle(Ink.label).padding(.top, 8).accessibilityAddTraits(.isHeader) } else { recentTitle }
                }
                .padding(.bottom, 8)
                // A tap off the box lets it go, and the starters with it. Only here: on the rows it took their taps.
                .contentShape(.rect)
                .onTapGesture { boxFocused = false; blank = nil }
                if chats.isEmpty { ForEach(Self.examples, id: \.text) { q in AskRow(question: q) { start(q.text, as: q.kind) } } }
                ForEach(chats.sorted { $0.updated > $1.updated }) { chat in
                    row(chat)
                        .padding(.horizontal, 16).padding(.vertical, 6)
                        .background(RaisedRow(picked: selecting && picked.contains(chat.id)))
                        // Lifted in its own shape: in the system's, its corners showed until the lift ended.
                        .contentShape(.contextMenuPreview, RaisedRow.shape)
                        .contextMenu {
                            Button(role: .destructive) { confirmDelete(chat) } label: { Label("Delete", menuGlyph: "trash", color: Palette.cherry) }
                        }
                }
                if !chats.isEmpty && !selecting {
                    Text("Hold a chat to delete it, or tap Select to delete several.").font(.ui(.footnote)).foregroundStyle(Ink.secondary)
                        .padding(.horizontal, 16).padding(.top, 4)
                }
            }
            .page()
        }
        .background(Ink.paper)
        // By hand, as in a chat: the system's own way took the keyboard off in a single frame.
        .scrollDismissesKeyboard(.never)
        .onScrollPhaseChange { _, now in
            if now == .interacting, boxFocused || blank != nil { withAnimation(.smooth(duration: 0.3)) { boxFocused = false; blank = nil } }
        }
        // Over the list, not an inset: the starters opening and closing then never relay the list out under the glass.
        .contentMargins(.bottom, 120, for: .scrollContent)
        .sensoryFeedback(.selection, trigger: picked)
        .eventSky()
        .overlay(alignment: .bottom) {
            if selecting {
                SelectActions(total: chats.count, picked: picked.count, toggleAll: toggleAll, delete: confirmDeletePicked)
                    // Both fade where they stand: sliding down, the bar crossed the box fading in under it.
                    .transition(.opacity)
            } else { ask.transition(.opacity) }
        }
        // Outside the overlay, so the box's place on screen moves on the same curve as what is inside it.
        // The keyboard's own curve: the starters mostly open and close with it, and on another curve the glass
        // shrank against the keyboard's slide.
        .animation(.interpolatingSpring(mass: 3, stiffness: 1000, damping: 500), value: showsStarters)
        .animation(.smooth(duration: 0.35), value: draft.isEmpty)
        // As Saved: no title in the bar; the page draws its own header.
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The starters, grown out of the box's own glass: a tap puts one in the box, to be finished and sent.
    private var starters: some View {
        // No title, little space between: the starters cover as few chats as they can.
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Self.starters, id: \.self) { t in
                // The template takes the box's place, the cursor in its first blank.
                Button { use(t) } label: {
                    Text(t.shown).font(.ui(.callout, .bold)).foregroundStyle(Palette.accentInk)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8).contentShape(.rect)
                }
                .buttonStyle(.press)
            }
        }
        .padding(.bottom, 2)
    }

    /// While the box is tapped and still empty, until closed; typing puts them away.
    /// Nothing is being asked: the box may take the tab bar's place while it's away.
    private var idle: Bool { size == .compact && !boxFocused && draft.isEmpty && template == nil }

    private var showsStarters: Bool { boxFocused && draft.isEmpty && template == nil && !startersClosed }

    /// The box under the page that starts a new chat, as a chat's own box sits under its messages: the starters,
    /// the field and Send in one glass, which grows up to hold the starters and shrinks back when they close.
    private var ask: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Always there, only folded: the glass then resizes as one shape instead of jumping when a view leaves it.
            starters.padding(.horizontal, 6).padding(.top, 6)
                .fixedSize(horizontal: false, vertical: true)
                .frame(height: showsStarters ? nil : 0, alignment: .top)
                .opacity(showsStarters ? 1 : 0)
                .clipped()
                .allowsHitTesting(showsStarters)
                .accessibilityHidden(!showsStarters)
            // The field stays while a template is in, only hidden: clearing the template then hands the keyboard
            // straight to it, instead of letting it go and taking it back.
            ZStack(alignment: .topLeading) {
                TextField("Ask \(mascot.name)…", text: $draft, axis: .vertical)
                    .font(.ui(.body, .semibold)).lineLimit(1...5)
                    .focused($boxFocused)
                    .frame(minHeight: 24)
                    // Full size even when hidden: a field of no height can't take the keyboard.
                    .opacity(template == nil ? 1 : 0).allowsHitTesting(template == nil)
                    .accessibilityHidden(template != nil)
                if let template { filling(template) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(6)
        }
        .withBar(idle: idle) { controls }
        .askGlass()
        // A tap on the glass around the field types in it, or in the template's first empty blank.
        .onTapGesture {
            if template != nil { blank = fills.firstIndex { $0.isEmpty } ?? 0 } else { boxFocused = true }
        }
        .drawnIn(idle)
        .padding(.top, 4).padding(.bottom, 8)
        .padding(.horizontal, size == .compact ? 5 : 0)
        .readable()
        .background { StaysPut() }
    }

    /// Two fixed places, so nothing is added or taken away and all moves in one animation: Send on the right,
    /// and one button that is ✕ in Send's place while the starters show on an empty box, then slides left to clear
    /// typed text as Send comes in; on an empty box with the starters closed it is ✨.
    private var controls: some View {
        let question = template.map { $0.question(fills) } ?? draft
        let ready = !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && (template == nil || fills.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) && askingIn == nil
        let filled = template != nil || !draft.isEmpty
        return ZStack(alignment: .trailing) {
            SendButton(ready: ready) { start(question, as: template?.kind ?? .free); template = nil }
                .opacity(showsStarters ? 0 : 1).scaleEffect(showsStarters ? 0.5 : 1)
                .allowsHitTesting(!showsStarters).accessibilityHidden(showsStarters)
            Button {
                // Next turn of the run loop, out of the tap's own transaction: changed inside it, the tapped button
                // was moved apart from the rest and drifted up or down before settling.
                Task {
                    if showsStarters { startersClosed = true }
                    else if template != nil {
                        // The keyboard moves to the field first; the template goes once it has: taken away while its
                        // blank still held the keyboard, the keyboard went down and came back.
                        boxFocused = true
                        Task { template = nil }
                    }
                    else if filled { draft = ""; boxFocused = true }
                    else { startersClosed = false; boxFocused = true }
                }
            } label: {
                // Both drawn, one faded: a glyph swapped in would be placed apart from the slide.
                ZStack {
                    Glyph("clear", size: 22).opacity(showsStarters || filled ? 1 : 0)
                    Glyph("sparkle", size: 20).foregroundStyle(Palette.accentInk).opacity(showsStarters || filled ? 0 : 1)
                }
                .frame(width: 36, height: 36).contentShape(.rect)
            }
            // Plain: .press's hover effect is drawn apart from the view and lags behind the glass as it resizes.
            .buttonStyle(.plain)
            .offset(x: showsStarters ? 0 : -40)
            .accessibilityLabel(showsStarters ? "Close templates" : template != nil ? "Clear template" : filled ? "Clear" : "Show templates")
        }
        .frame(width: 76, alignment: .trailing)
    }

    /// The template's words with a small field for each blank, wrapping as a sentence does.
    private func filling(_ t: Template) -> some View {
        Flow(spacing: 6, lineSpacing: 8) {
            if !t.lead.isEmpty { Text(t.lead) }
            ForEach(fills.indices, id: \.self) { i in
                if i > 0 { Text(i == fills.count - 1 ? "và" : ",").padding(.leading, i == fills.count - 1 ? 0 : -4) }
                // The hidden text sizes the field: a word keeps it short, a sentence wraps it to the box's width.
                Text(fill(i).wrappedValue.isEmpty ? "…" : fill(i).wrappedValue).opacity(0).padding(.trailing, 4)
                    .frame(minWidth: 36, alignment: .leading)
                    .overlay(alignment: .topLeading) {
                        TextField("…", text: fill(i), axis: .vertical).focused($blank, equals: i)
                    }
                    .padding(.horizontal, 8).padding(.vertical, 2)
                    .background(Color(hex: Palette.sky).opacity(0.18), in: .rect(cornerRadius: 8, style: .continuous))
                    .foregroundStyle(Palette.accentInk)
                    .submitLabel(i == fills.count - 1 ? .done : .next)
                    // A field that wraps takes Return as a new line: it moves to the next blank instead.
                    .onChange(of: fill(i).wrappedValue) { _, new in
                        guard new.contains("\n") else { return }
                        fill(i).wrappedValue = new.replacingOccurrences(of: "\n", with: "")
                        blank = i + 1 < fills.count ? i + 1 : nil
                    }
            }
            if t.list {
                Button { fills.append(""); Task { blank = fills.count - 1 } } label: { Glyph("plus", size: 16).foregroundStyle(Palette.accentInk) }
                    .buttonStyle(.press).accessibilityLabel("Add a word")
                // Takes back a blank added by mistake; two always stay.
                if fills.count > 2 {
                    Button { fills.removeLast(); blank = nil } label: { Glyph("minus", size: 16).foregroundStyle(Palette.accentInk) }
                        .buttonStyle(.press).accessibilityLabel("Remove the last word")
                }
            }
            if !t.tail.isEmpty { Text(t.tail) }
        }
        .font(.ui(.body, .semibold))
    }

    /// Blank `i`, read safely: a blank's row is drawn once more after − takes it away.
    private func fill(_ i: Int) -> Binding<String> {
        Binding { i < fills.count ? fills[i] : "" } set: { if i < fills.count { fills[i] = $0 } }
    }

    private func use(_ t: Template) {
        fills = Array(repeating: "", count: t.list ? 2 : 1)
        template = t
        Task { blank = 0 }
    }

    private func start(_ text: String, as kind: Gemini.ChatKind = .free) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, askingIn == nil else { return }
        draft = ""
        // Let go of the box first: iOS gives it the keyboard back on return while its focus reads false, and then
        // tapping it or ✨ shows no templates.
        boxFocused = false; blank = nil
        asked = Route(id: UUID(), question: question, kind: kind)
    }

    /// "Recent", with the controls to pick chats and delete them.
    private var recentTitle: some View {
        HStack(alignment: .center) {
            Text("Recent").font(.display(22, .heavy)).foregroundStyle(Ink.label).accessibilityAddTraits(.isHeader)
            Spacer()
            SelectBar(selecting: $selecting, total: chats.count, picked: picked.count, toggleAll: toggleAll, delete: confirmDeletePicked)
        }
        .padding(.top, 8)
        .onChange(of: selecting) { picked = []; boxFocused = false; blank = nil }
    }

    private func toggleAll() {
        withAnimation(.smooth(duration: 0.2)) { picked = picked.count == chats.count ? [] : Set(chats.map(\.id)) }
    }

    private func confirmDeletePicked() {
        let n = picked.count
        confirmDestructive(n == 1 ? "Delete this chat?" : n == chats.count ? "Delete all chats?" : "Delete \(n) chats?",
                           message: "Their messages are deleted from this device.", action: n == 1 ? "Delete Chat" : "Delete \(n) Chats") {
            withAnimation(.smooth) {
                chats.removeAll { picked.contains($0.id) }
                picked = []
                selecting = false
            }
        }
    }

    private func confirmDelete(_ chat: Gemini.Chat) {
        confirmDestructive("Delete this chat?", message: "Its messages are deleted from this device.", action: "Delete Chat") {
            withAnimation(.smooth) {
                chats.removeAll { $0.id == chat.id }
            }
        }
    }

    private func row(_ chat: Gemini.Chat) -> some View {
        // A button, not a link: the box lets go of the keyboard first, or iOS hands it back on return with the
        // box's focus reading false, and the templates no longer open.
        Button {
            boxFocused = false; blank = nil
            if selecting {
                withAnimation(.smooth(duration: 0.2)) { picked.toggle(chat.id) }
            } else { asked = Route(id: chat.id) }
        } label: {
            HStack(spacing: 14) {
                IconView(icon: .ai, size: 34).frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(chat.title).font(.ui(.headline, .heavy)).lineLimit(2).multilineTextAlignment(.leading)
                    HStack(spacing: 4) {
                        Text("\(Calendar.current.isDateInToday(chat.updated) ? "Today at \(chat.updated.formatted(date: .omitted, time: .shortened))" : chat.updated.formatted(.dateTime.day().month(.abbreviated).hour().minute())) · \(chat.messages.count)")
                            .accessibilityLabel("\(chat.updated.formatted()), \(counted(chat.messages.count, "message"))")
                        Glyph("text.bubble", size: 15)
                    }
                    .font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
                }
                Spacer(minLength: 8)
                if askingIn == chat.id { Loading(size: 22) }
                // The pick circle takes the chevron's place, so the row doesn't move.
                Group {
                    if selecting { PickMark(on: picked.contains(chat.id)) } else { Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary) }
                }
                .frame(width: 26)
            }
            .padding(.top, 8).padding(.bottom, 12)
            .contentShape(.rect)
        }
        // The system's press dimmed the whole row for a moment on every pick.
        .buttonStyle(StillStyle())
        .foregroundStyle(Ink.label)
        .accessibilityAddTraits(selecting && picked.contains(chat.id) ? .isSelected : [])
    }
}

/// A whole question to tap.
struct AskRow: View {
    struct Question { let icon: Icon, name: String, text: String; var kind = Gemini.ChatKind.free }
    let question: Question
    let ask: () -> Void

    var body: some View {
        Button(action: ask) {
            HStack(spacing: 14) {
                IconView(icon: question.icon, size: 34).frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(question.name).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary)
                    Text(question.text).font(.ui(.headline, .heavy)).foregroundStyle(Ink.label).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 8)
                Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary).frame(width: 26)
            }
            .padding(.top, 8).padding(.bottom, 12)
            .padding(.horizontal, 16).padding(.vertical, 6)
            .background(RaisedRow())
            .contentShape(.rect)
        }
        .buttonStyle(.press)
    }
}

/// Shown in place of a chat until there is a model to ask.
struct ChatSetup: View {
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    var body: some View {
        VStack(spacing: 16) {
            LiveMascot(.searching, size: 110)
            Text("Chat with \(mascot.name)").font(.ui(.title2, .heavy))
            Text("Add a free Gemini API key in Settings, or turn on Apple Intelligence there, then ask \(mascot.name) anything about Chinese.")
                .font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            NavigationLink { AISettingsView().eventSky().innerPage() } label: {
                Label { Text("Set Up Gemini") } icon: { IconView(icon: .key, size: 24) }
            }
            .buttonStyle(.inkPillFull)
        }
        .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
        .eventSky()
    }
}

/// One chat. Each question goes with the 5 messages before it, so Baobao follows the talk without resending all of it.
struct ChatThread: View {
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    let id: UUID
    /// A new chat's question from the tab's box, sent once the page opens.
    var first: String? = nil
    var kind = Gemini.ChatKind.free
    /// The grammar point a lesson's chat is about, told to the AI with every question.
    var about: String? = nil
    /// Questions to tap until something is asked.
    var starters: [AskRow.Question] = []
    @Binding var askingIn: UUID?
    let typed: Typing
    @State private var ai = Gemini.shared
    @State private var draft = ""
    @State private var error: String?
    /// The answer being written, so Stop can end it.
    @State private var work: Task<Void, Never>?
    @FocusState private var typing: Bool
    /// Counted from here, a message that comes doesn't move the earlier ones about.
    @State private var opened = Date.now
    /// The end of the chat is in view.
    @State private var atEnd = true
    @State private var phase = ScrollPhase.idle
    @Environment(\.dismiss) private var dismiss
    @Environment(\.horizontalSizeClass) private var size

    private var chats: [Gemini.Chat] {
        get { Gemini.savedChats }
        nonmutating set { Gemini.savedChats = newValue }
    }
    private var messages: [Gemini.Message] { chats.first { $0.id == id }?.messages ?? [] }
    private var asking: Bool { askingIn != nil }

    var body: some View {
        talk
            .task { if let first, messages.isEmpty { send(first, as: kind) } }
            .toolbar {
                if !messages.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            confirmDestructive("Delete this chat?", message: "Its messages are deleted from this device.", action: "Delete Chat") {
                                // An answer still coming has no chat to go to: stop it, or no other can be asked meanwhile.
                                if askingIn == id { work?.cancel() }
                                chats.removeAll { $0.id == id }
                                dismiss()
                            }
                        } label: { IconView(icon: .trash, size: 26) }.accessibilityLabel("Delete Chat")
                    }
                }
            }
            .wordPopup()
    }

    private var talk: some View {
        ScrollViewReader { scroll in
            ScrollView {
                // The last ones not lazily: that guesses the height of what is out of sight, as tall as a long answer. A long chat
                // opened at its middle, and when the keyboard came up the page jumped to an end that wasn't there, all blank.
                VStack(alignment: .leading, spacing: 14) {
                    Bubble(m: .init(fromUser: false, text: "Chào bạn! Mình là \(mascot.name) \(mascot.about.emoji) Bạn muốn hỏi gì về tiếng Trung nào?"))
                    if messages.isEmpty { ForEach(starters, id: \.text) { q in AskRow(question: q) { send(q.text, as: q.kind) } } }
                    // A long chat would take a second or more to open.
                    let older = max(0, messages.filter { $0.date < opened }.count - 4)
                    if older > 0 {
                        LazyVStack(alignment: .leading, spacing: 14) { ForEach(messages.prefix(older)) { Bubble(m: $0).equatable().id($0.id) } }
                            // Its height is a guess: as the keyboard came up, a message reached out of it over the last ones.
                            .clipped()
                    }
                    ForEach(messages.dropFirst(older)) { m in
                        Bubble(m: m).equatable().id(m.id)
                            // A question springs up from the box; an answer just takes the place of its typing.
                            .transition(.asymmetric(insertion: m.fromUser ? .scale(scale: 0.7, anchor: .bottomTrailing).combined(with: .opacity) : .identity, removal: .identity))
                    }
                    if askingIn == id { TypingRow(typed: typed, scroll: scroll) }
                    if let error {
                        Text(error).font(.ui(.footnote, .semibold)).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                        if let question = messages.last, question.fromUser {
                            Button { send(question.text, again: true) } label: {
                                HStack(spacing: 6) { IconView(icon: .sync, size: 20); Text("Ask Again").font(.ui(.subheadline, .bold)) }
                                    .foregroundStyle(Ink.label).padding(.horizontal, 14).padding(.vertical, 9)
                            }
                            .buttonStyle(.plain)
                            .glassEffect(.regular.interactive(), in: .capsule)
                        }
                    }
                    if ai.usesOnDevice {
                        Text("Answered on this device · \(OnDevice.name)")
                            .font(.ui(.caption, .semibold)).foregroundStyle(Ink.secondary).frame(maxWidth: .infinity)
                    } else if let limit = ai.limit(ai.model) {
                        let used = ai.usage(days: 1)[ai.model]?.requests ?? 0
                        Text("\(used) / \(limit.perDay) free requests today · \(ai.model)")
                            .font(.ui(.caption, .semibold)).foregroundStyle(used >= limit.perDay ? .red : Ink.secondary)
                            .frame(maxWidth: .infinity)
                    }
                    Color.clear.frame(height: 1).id("end")
                }
                .padding(.horizontal, 4).padding(.top, 8).padding(.bottom, 16)
                .readable()
            }
            .defaultScrollAnchor(.bottom)
            // Any scroll puts the keyboard away, the box and the page riding down with it. By hand: the system's own way took
            // it off in a single frame, and the page jumped.
            .scrollDismissesKeyboard(.never)
            .onScrollPhaseChange { _, now in phase = now; if now == .interacting { letGo() } }
            // A short chat doesn't scroll: a swipe down puts the keyboard away there too.
            .gesture(swipeDown)
            .eventSky()
            // The box too: a swipe down on it puts the keyboard away, as on the messages.
            .safeAreaInset(edge: .bottom) { composer.gesture(swipeDown) }
            // The app's paper, as the chat list: without it dark mode showed the system's pure black.
            .background(Ink.paper)
            .onChange(of: messages.count) { withAnimation(.smooth) { scroll.scrollTo("end", anchor: .bottom) } }
            .onChange(of: asking) { withAnimation(.smooth) { scroll.scrollTo("end", anchor: .bottom) } }
            // At the end, it stays there as the page slides in and the keyboard comes up: the system's own anchor ended short of
            // it, under the box. Scrolled away from, it is let be.
            // (24: the page's margin below its end, and a little.)
            // Only this is asked of the page: its sizes change several times in the frame that opens it, which SwiftUI complains of.
            .onScrollGeometryChange(for: Bool.self, of: { $0.contentOffset.y + $0.contentInsets.top + $0.containerSize.height > $0.contentSize.height - 24 }) { _, end in
                // Out of view with nobody scrolling: the box, the keyboard or a taller page pushed it there.
                if !end, atEnd, phase == .idle {
                    // Once the frame is done: scrolled inside it, the page was measured over and over.
                    Task { withAnimation(typing ? .smooth(duration: 0.3) : nil) { scroll.scrollTo("end", anchor: .bottom) } }
                } else { atEnd = end }
            }
        }
    }

    /// As the Chat tab's box: the field and Send in one glass.
    /// A swipe down puts the keyboard away. In an animation, so the box rides down with the keyboard instead of snapping.
    private var swipeDown: DownPan {
        DownPan { letGo() }
    }

    private func letGo() { if typing { withAnimation(.smooth(duration: 0.3)) { typing = false } } }

    private var inTab: Bool { size == .compact && starters.isEmpty }

    /// As the Chat tab's. Not in a lesson's sheet (the one with starters), which has no tab bar; nor while Stop is needed.
    private var idle: Bool { inTab && !typing && draft.isEmpty && !asking }

    private var composer: some View {
        TextField("Ask \(mascot.name)…", text: $draft, axis: .vertical)
            .font(.ui(.body, .semibold)).lineLimit(1...5)
            .focused($typing)
            .padding(6)
            .withBar(idle: idle) {
                HStack(spacing: 4) {
                    if !draft.isEmpty {
                        Button { draft = ""; typing = true } label: { Glyph("clear", size: 22).frame(width: 36, height: 36).contentShape(.rect) }
                            .buttonStyle(.press).accessibilityLabel("Clear")
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                    // While Baobao answers, the send button stops the answer instead.
                    SendButton(ready: !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, stops: asking) {
                        if asking { work?.cancel() } else { send(draft) }
                    }
                }
            }
        .askGlass()
        // The glass too, which a long question sent shrinks.
        .animation(.snappy(duration: 0.22), value: draft.isEmpty)
        .drawnIn(idle, drop: 0)
        // Where the tab bar stood, as far from the screen's bottom as from its sides; over the keyboard, as in the tab.
        .padding(.top, 4).padding(.bottom, inTab ? (typing ? 8 : 21) - TabBarIcons.home : 8)
        .padding(.horizontal, inTab ? 5 : 0)
        .readable()
        .background { StaysPut() }
    }

    /// Asks `text`; `again` asks the last question once more, after an error, without adding it a second time.
    private func send(_ text: String, as asked: Gemini.ChatKind = .free, again: Bool = false) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !asking else { return }
        let earlier = again ? Array(messages.dropLast()) : messages
        let about = messages.lazy.compactMap(\.about).first ?? about
        // Asked again, it keeps the kind it was first asked with.
        let kind = again ? messages.last?.kind ?? .free : asked
        if !again {
            // A new chat is kept from its first question on.
            if !chats.contains(where: { $0.id == id }) { chats.append(Gemini.Chat(id: id)) }
            withAnimation(.spring(duration: 0.4, bounce: 0.3)) { add(.init(fromUser: true, text: question, kind: kind, about: earlier.isEmpty ? about : nil)) }
        }
        draft = ""; error = nil; askingIn = id
        let t = typed
        t.received = ""; t.shown = ""
        work = Task {
            // Gemini sends a short answer in a burst: it is shown a few letters at a time, as if typed.
            let typer = Task {
                while !Task.isCancelled {
                    // About 80 letters a second, faster when far behind so a long answer doesn't drag.
                    // Twenty steps a second: each one reads the whole answer again for its sentences and formatting.
                    if t.shown.count < t.received.count {
                        t.shown = String(t.received.prefix(t.shown.count + max(4, (t.received.count - t.shown.count) / 15)))
                    }
                    try? await Task.sleep(for: .milliseconds(50))
                }
            }
            do {
                let reply = try await ai.reply(to: question, kind: kind, after: earlier, about: about) { t.received = $0 }
                t.received = reply.text
                // Let the typing catch up before the whole message, with its examples, takes its place.
                let by = Date.now.addingTimeInterval(4)
                while t.shown.count < t.received.count, Date.now < by, !Task.isCancelled { try? await Task.sleep(for: .milliseconds(25)) }
                add(reply)
            }
            catch where Task.isCancelled {
                // Stopped: what was written so far stays, as a plain message.
                let kept = t.received.trimmingCharacters(in: .whitespacesAndNewlines)
                if !kept.isEmpty { add(.init(fromUser: false, text: kept)) }
            }
            catch { self.error = error.localizedDescription }
            typer.cancel()
            t.received = ""; t.shown = ""
            askingIn = nil
        }
    }

    /// Adds to this chat in the kept list, which stays even if the page is closed before Baobao answers. Deleted while he
    /// was answering, it isn't brought back.
    private func add(_ m: Gemini.Message) {
        guard let i = chats.firstIndex(where: { $0.id == id }) else { return }
        var chat = chats[i]
        chat.messages.append(m)
        chat.updated = .now
        chats[i] = chat
    }
}

/// One message. Equatable, so a message already shown isn't drawn again while the next one is typed.
struct Bubble: View, Equatable {
    let m: Gemini.Message
    var writing = false

    static var avatar: some View {
        LiveMascot(mood: .happy, size: 40).frame(width: 36, height: 36).accessibilityHidden(true)
    }

    /// What is said, under the picture of who says it, so the bubble has the page's whole width. The learner's is blue, on the right.
    static func said(byMe: Bool, @ViewBuilder _ content: () -> some View) -> some View {
        let face = byMe ? GlassCard.pastel(Palette.sky, 0.16, 0.2) : Ink.card
        let edge = byMe ? GlassCard.pastel(Palette.sky, 0.5, 0.5) : Ink.cardEdge
        let side: HorizontalAlignment = byMe ? .trailing : .leading
        let shape = SpeechBubble(up: side)
        return VStack(alignment: side, spacing: 12) {
            Group { if byMe { IconView(icon: .me, size: 34).frame(width: 36, height: 36).accessibilityHidden(true) } else { avatar } }
                // Its middle over the tail.
                .padding(byMe ? .trailing : .leading, 12)
            content()
                // One short word still has room for the tail.
                .frame(minWidth: 32)
                .padding(.horizontal, 14).padding(.vertical, 12)
                .background { shape.fill(face).overlay { shape.stroke(edge, style: StrokeStyle(lineWidth: 2, lineJoin: .round)) } }
                .background { shape.fill(edge).offset(y: GlassCard.depth) }
                .padding(.bottom, GlassCard.depth)
        }
        .frame(maxWidth: .infinity, alignment: byMe ? .trailing : .leading)
    }

    var body: some View {
        Self.said(byMe: m.fromUser) {
            let parts: [Gemini.ChatPart] = m.fromUser ? [.text(m.text)] : Gemini.chatParts(m.text, writing: writing)
            VStack(alignment: .leading, spacing: 0) {
                AnswerParts(parts: parts)
                VStack(alignment: .leading, spacing: 10) {
                ForEach(Array((m.sections ?? []).enumerated()), id: \.offset) { i, s in sectionCard(s, index: i) }
                ForEach(Array((m.examples ?? []).enumerated()), id: \.offset) { i, e in
                    // How to say it: the first way is the one to learn, the rest are other ways.
                    if m.kind == .translate && i == 1 { Text("Other ways").font(.ui(.caption, .heavy)).foregroundStyle(Ink.secondary).padding(.top, 2) }
                    AnswerParts.example(e)
                }
                }
                .padding(.top, m.sections?.isEmpty == false || m.examples?.isEmpty == false ? 12 : 0)
            }
            // An answer is as wide as the page from its first letter, or it would widen as it is typed.
            .frame(maxWidth: m.fromUser ? nil : .infinity, alignment: .leading)
        }
    }

    /// A sentence cut into the course's words, longest first, so they can be tapped; other characters one by one.
    /// A character inside a word the course doesn't have isn't one of the course's: 缘分 is not 缘 and 分 (phút).
    static func words(_ hanzi: String) -> [String] {
        let c = Array(hanzi), cutter = NLTokenizer(unit: .word)
        cutter.setLanguage(.simplifiedChinese); cutter.string = hanzi
        let whole = Dictionary(uniqueKeysWithValues: cutter.tokens(for: hanzi.startIndex..<hanzi.endIndex).map {
            (hanzi.distance(from: hanzi.startIndex, to: $0.lowerBound), hanzi.distance(from: $0.lowerBound, to: $0.upperBound))
        })
        var out: [String] = [], i = 0
        while i < c.count {
            let n = (1...min(4, c.count - i)).reversed().first { Dialogue.byHanzi[String(c[i..<i + $0])] != nil && ($0 > 1 || whole[i, default: 1] == 1) }
                ?? max(1, whole[i, default: 1])
            out.append(String(c[i..<i + n])); i += n
        }
        return out
    }

    /// A section's head: its Chinese in the Chinese font, a formula's Vietnamese in the app's.
    private static func head(_ head: String) -> AttributedString {
        let size: CGFloat = head.count > 12 ? 20 : head.count > 4 ? 24 : 30
        return head.reduce(into: AttributedString()) { out, c in
            var piece = AttributedString(String(c))
            piece.font = c.unicodeScalars.contains { $0.properties.isAlphabetic && !$0.properties.isIdeographic }
                ? .ui(.title3, .bold) : .han(size)
            out += piece
        }
    }

    /// A word or sentence pattern from a template's answer: its head large, the note, then its examples.
    /// Comparing words, each has a colour of its own (the tones' colours), so the cards are told apart at a glance.
    private func sectionCard(_ s: Gemini.ChatSection, index: Int) -> some View {
        let tint = m.kind == .compare ? Palette.tone(index % 4 + 1) : Palette.accentInk
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    // Not a link: the card is the word already, and a link drew it black and underlined instead of in its colour.
                    // Smaller the longer it is: a whole formula at full size filled the card.
                    Text(Self.head(s.head)).foregroundStyle(tint)
                    if let reading = s.reading { Text(reading).font(.pinyin(.subheadline, .bold)).foregroundStyle(tint) }
                }
                Spacer(minLength: 0)
                // A pattern isn't read aloud: only a word or phrase.
                if s.speakable { SpeakButton(text: s.head, size: 36, plain: true) }
            }
            Text(rich(s.note)).font(.ui(.subheadline, .semibold)).fixedSize(horizontal: false, vertical: true)
            ForEach(Array(s.examples.enumerated()), id: \.offset) { _, e in
                RowLine()
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(Self.linked(e.tokens)).font(.han(20))
                        Text(e.pinyin).font(.pinyin(.footnote, .bold)).foregroundStyle(Palette.accentInk)
                        Text(e.vi).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    SpeakButton(text: e.hanzi, size: 32, plain: true)
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(Ink.fill, in: .rect(cornerRadius: 14, style: .continuous))
        .overlay(alignment: .leading) {
            // Comparing: a bar in the word's colour down the card's edge.
            if m.kind == .compare { UnevenRoundedRectangle(topLeadingRadius: 14, bottomLeadingRadius: 14).fill(tint).frame(width: 4) }
        }
    }

    /// The sentence with its course words as links, underlined so they show they can be tapped.
    /// Underlined in short sentences; not in a reading, where nearly every word is one and the lines turned to stripes.
    static func linked(_ tokens: [String], underline: Bool = true) -> AttributedString {
        tokens.reduce(into: AttributedString()) { out, token in
            var piece = AttributedString(token)
            if let w = Dialogue.byHanzi[token], let url = URL(string: "baobao-word:\(w.id)") {
                piece.link = url
                piece.foregroundColor = Ink.label
                if underline { piece.underlineStyle = .single }
                piece.underlineColor = UIColor(Color(hex: Palette.accent))
            }
            out += piece
        }
    }

}

/// An answer's pieces from top to bottom, each kind drawn its own way: in a chat's bubble and in the word sheet.
struct AnswerParts: View {
    let parts: [Gemini.ChatPart]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(parts.enumerated()), id: \.offset) { i, part in
                Group { switch part {
                case .text(let t): prose(t)
                case .card(let e): Self.example(Gemini.ChatExample(tokens: Bubble.words(e.hanzi), pinyin: e.pinyin, vi: e.vi))
                case .reading(let sentences): ReadingCard(sentences: sentences)
                case .words(let w): WordCards(words: w)
                case .title(let t): Text(t).font(.display(19, .black, relativeTo: .headline)).foregroundStyle(Ink.label).padding(.top, 4).accessibilityAddTraits(.isHeader)
                case .list(let items): ItemList(items: items)
                case .table(let rows): AnswerTable(rows: rows)
                case .formula(let f): Formula(parts: f)
                case .checks(let c): Checks(checks: c)
                case .callout(let icon, let t): Callout(icon: icon, text: t)
                case .quiz(let q, let a): Quiz(question: q, answer: a)
                case .block(let kind, let cells): AnswerBlock(kind: kind, cells: cells)
                // A sentence or passage still being written: it shows once whole, with its pinyin and meaning.
                case .writing:
                    Loading(size: 24).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 8)
                } }
                .padding(.top, i == 0 ? 0 : Self.gap(parts[i - 1], part))
            }
        }
        // As the linked words, which are drawn in it: plain black beside them made one sentence two colours.
        .foregroundStyle(Ink.label)
    }

    /// What a sentence leads to follows it closely; the next sentence starts a new paragraph.
    private static func gap(_ before: Gemini.ChatPart, _ part: Gemini.ChatPart) -> CGFloat {
        switch (before, part) {
        case (_, .title): 22
        case (.title, _), (.block(.same, _), .block(.opposite, _)), (.text, _), (.card, .card), (.formula, .formula), (.formula, .card): 9
        default: 16
        }
    }

    private func prose(_ t: String) -> some View {
        Text(rich(t)).font(.ui(.body, .medium)).textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
    }

    /// An example as the word sheet shows one: the sentence, its pinyin and meaning, and a speaker.
    static func example(_ e: Gemini.ChatExample) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text(Bubble.linked(e.tokens)).font(.han(22)).foregroundStyle(Ink.label)
                Text(e.pinyin).font(.pinyin(.subheadline, .bold)).hidablePinyin().foregroundStyle(Palette.accentInk)
                // A sentence the model didn't mark has no translation.
                if !e.vi.isEmpty { Text(e.vi).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).hidableMeaning() }
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            SpeakButton(text: e.hanzi, size: 36, plain: true)
        }
        // Set in from the text by a bar, as a quotation.
        .padding(.leading, 13)
        .overlay(alignment: .leading) { Capsule().fill(GlassCard.pastel(Palette.sky, 0.5, 0.5)).frame(width: 3) }
    }
}

/// A passage to read, a sentence a row. Pinyin and the translation show or hide for all readings at once (kept), so
/// the learner reads the characters first; a sentence is heard on a tap, the whole text from the top button, the
/// sentence being heard lit up as it goes.
private struct ReadingCard: View {
    let sentences: [Gemini.ChatExample]
    @AppStorage("chat.reading.pinyin") private var pinyin = true
    @AppStorage("chat.reading.vi") private var vi = false
    @State private var heard: Int?
    private var speech: Speech { .shared }

    var body: some View {
        let all = sentences.map(\.hanzi)
        let speakers = sentences.reduce(into: [String]()) { if let s = $1.speaker, !$0.contains(s) { $0.append(s) } }
        let playingAll = speech.playing == all.joined() && all.count > 1
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                // The app's own show/hide icons, as in lessons (pinyin) and the word sheet (Vietnamese).
                toggle("Pinyin", $pinyin, on: .eye, off: .eyeOff)
                toggle("Dịch", $vi, on: .translate, off: .translateOff)
                Spacer(minLength: 0)
                Button {
                    if playingAll { speech.stop(); heard = nil }
                    else { speech.say(all) { i in heard = i } }
                } label: {
                    HStack(spacing: 6) {
                        // The play glyph; stopping, the square the speakers turn into.
                        ZStack {
                            Glyph("play", size: 14).swaps(!playingAll)
                            RoundedRectangle(cornerRadius: 3, style: .continuous).frame(width: 12, height: 12).swaps(playingAll)
                        }
                        Text(playingAll ? "Stop" : "Listen").font(.ui(.subheadline, .heavy))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).frame(height: 32)
                    .background(Capsule().fill(Color(hex: Palette.accent)))
                }
                .buttonStyle(.pressSmall)
            }
            .padding(.bottom, 6)
            // Its length, characters only: with pinyin and meaning between the lines, it can't be judged by eye.
            if all.count > 1 {
                Text("\(Gemini.hanCount(all.joined())) chữ Hán").font(.ui(.caption, .bold)).foregroundStyle(Ink.secondary)
                    .padding(.horizontal, 8).padding(.bottom, 4)
            }
            ForEach(Array(sentences.enumerated()), id: \.offset) { i, s in
                let lit = playingAll ? heard == i : speech.playing == s.hanzi
                // A dialogue: each speaker in a colour, the second across from the first.
                let who = s.speaker.flatMap { speakers.firstIndex(of: $0) }
                Button { lit ? speech.stop() : speech.say(s.hanzi) } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        if let who, let name = s.speaker { Text(name).font(.ui(.caption, .heavy)).foregroundStyle(Palette.tone(4 - who % 4)) }
                        Text(Bubble.linked(Bubble.words(s.hanzi), underline: false)).font(.han(21))
                        if pinyin { Text(s.pinyin).font(.pinyin(.footnote, .bold)).foregroundStyle(Palette.accentInk) }
                        if vi, !s.vi.isEmpty { Text(s.vi).font(.ui(.footnote, .semibold)).foregroundStyle(Ink.secondary) }
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: who == nil ? .infinity : nil, alignment: .leading)
                    .padding(.horizontal, who == nil ? 8 : 10).padding(.vertical, 7)
                    .background((who.map { Palette.tone(4 - $0 % 4) } ?? Color(hex: Palette.sky)).opacity(lit ? 0.18 : 0), in: .rect(cornerRadius: who == nil ? 10 : 14, style: .continuous))
                    .modifier(SpeakerCard(tint: who.map { [Palette.sky, Palette.grass, Palette.tangerine, Palette.cherry][$0 % 4] }))
                    .frame(maxWidth: .infinity, alignment: who.map { $0 % 2 == 1 } == true ? .trailing : .leading)
                    .padding(.bottom, who == nil ? 0 : 6)
                    .contentShape(.rect)
                }
                .buttonStyle(StillStyle())
                .accessibilityHint("Plays this sentence")
            }
        }
        .animation(.smooth(duration: 0.2), value: pinyin)
        .animation(.smooth(duration: 0.2), value: vi)
        .animation(.smooth(duration: 0.15), value: heard)
        .animation(.smooth(duration: 0.3), value: speech.playing)
        .onChange(of: speech.playing) { if speech.playing == nil { heard = nil } }
    }

    private func toggle(_ name: String, _ on: Binding<Bool>, on shown: Icon, off hidden: Icon) -> some View {
        Button { on.wrappedValue.toggle() } label: {
            HStack(spacing: 5) {
                IconView(icon: on.wrappedValue ? shown : hidden, size: 18)
                Text(name).font(.ui(.footnote, .heavy))
            }
                .foregroundStyle(on.wrappedValue ? Palette.accentInk : Ink.secondary)
                .padding(.horizontal, 10).frame(height: 28)
                .background(Capsule().fill(on.wrappedValue ? Color(hex: Palette.sky).opacity(0.18) : .clear))
                .overlay(Capsule().strokeBorder(on.wrappedValue ? .clear : Ink.separator, lineWidth: 1.5))
        }
        .buttonStyle(.pressSmall)
        .accessibilityAddTraits(on.wrappedValue ? .isSelected : [])
    }
}

/// A speaker's line on a raised card in their colour; a passage's sentences lie flat.
private struct SpeakerCard: ViewModifier {
    let tint: UInt32?
    func body(content: Content) -> some View { if let tint { content.glassCard(radius: 14, tint: tint) } else { content } }
}

/// Baobao's answer as it is typed: the only row drawn again with each letter.
private struct TypingRow: View {
    let typed: Typing
    let scroll: ScrollViewProxy

    var body: some View {
        Group {
            if typed.shown.isEmpty { Bubble.said(byMe: false) { Loading(size: 28) }.id("asking") }
            else { Bubble(m: .init(fromUser: false, text: typed.shown), writing: true).id("typing") }
        }
        .onChange(of: typed.shown) { scroll.scrollTo("end", anchor: .bottom) }
    }
}

/// Baobao's answer as it comes and the part of it shown, kept by the Chat tab: the thread's page may be built anew
/// while he answers, and its own state with it.
@Observable final class Typing {
    var received = ""
    var shown = ""
}

/// Lays its views out in rows, as words wrap in a sentence.
struct Flow: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        rows(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let r = rows(bounds.width, subviews)
        for (i, p) in r.places.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: ProposedViewSize(r.sizes[i]))
        }
    }

    /// Each view's place, each row's views centred on the row's height.
    private func rows(_ width: CGFloat, _ subviews: Subviews) -> (places: [CGPoint], sizes: [CGSize], size: CGSize) {
        var places: [CGPoint] = [], sizes: [CGSize] = [], row: [(Int, CGSize)] = []
        var x: CGFloat = 0, y: CGFloat = 0, widest: CGFloat = 0
        func close() {
            let h = row.map(\.1.height).max() ?? 0
            for (i, s) in row { places[i].y = y + (h - s.height) / 2 }
            y += h + lineSpacing; row = []
        }
        for v in subviews {
            var s = v.sizeThatFits(.unspecified)
            // Too wide for a row (a long sentence): it wraps to the row's width.
            if s.width > width { s = v.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
            sizes.append(s)
            if x > 0, x + s.width > width { widest = max(widest, x - spacing); close(); x = 0 }
            places.append(CGPoint(x: x, y: 0)); row.append((places.count - 1, s))
            x += s.width + spacing
        }
        widest = max(widest, x - spacing)
        if !row.isEmpty { close() }
        return (places, sizes, CGSize(width: max(widest, 0), height: max(y - lineSpacing, 0)))
    }
}

/// Send, a round button inside the ask box's glass: grey until there is a question to send.
/// While Baobao answers it stops the answer: a square, as media players stop.
private struct SendButton: View {
    let ready: Bool
    var stops = false
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            ZStack {
                Glyph("arrow", size: 18).foregroundStyle(ready ? .white : Ink.tertiary).rotationEffect(.degrees(-90)).swaps(!stops)
                RoundedRectangle(cornerRadius: 3, style: .continuous).fill(.white).frame(width: 13, height: 13).swaps(stops)
            }
                .frame(width: 36, height: 36)
                .background(Circle().fill(ready || stops ? Color(hex: Palette.sky) : Ink.fill))
                .contentShape(.circle)
        }
        .buttonStyle(.pressSmall)
        .animation(.smooth(duration: 0.2), value: ready)
        .animation(.smooth(duration: 0.3), value: stops)
        .disabled(!ready && !stops)
        .accessibilityLabel(stops ? "Stop" : "Send")
    }
}

private extension View {
    /// A row under the field: the model and its thinking, then the box's buttons.
    /// Small, only the field is left.
    func withBar(idle: Bool, @ViewBuilder _ buttons: () -> some View) -> some View { modifier(WithBar(idle: idle, buttons: buttons())) }

    /// Down in the room the tab bar left, and back. What it took above the bar stays empty, so the messages don't jump.
    func drawnIn(_ idle: Bool, drop: CGFloat = DrawnIn.drop) -> some View { modifier(DrawnIn(idle: idle, by: drop)) }

    /// The ask box's one glass, in the Chat tab and in each chat. Not interactive: a tap in the field would
    /// light the whole glass up just as the starters open it.
    func askGlass() -> some View {
        padding(.leading, 10).padding(.trailing, 6).padding(.vertical, 6)
            // The whole glass takes taps: its empty parts would otherwise pass them to the chat row behind.
            .contentShape(.rect(cornerRadius: 24, style: .continuous))
            .glassEffect(.regular, in: .rect(cornerRadius: 24, style: .continuous))
    }
}

/// Keeps the ask box in place as a chat slides in over the list, and back: a picture of it lies over both pages while they
/// move, in place of the two boxes, and goes down and up with the tab bar.
private struct StaysPut: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Holder { Holder() }
    func updateUIViewController(_ holder: Holder, context: Context) {}

    final class Holder: UIViewController {
        override func loadView() { view = UIView(); view.isUserInteractionEnabled = false }

        override func viewWillAppear(_ animated: Bool) {
            super.viewWillAppear(animated)
            guard let c = transitionCoordinator, c.isAnimated,
                  let from = c.viewController(forKey: .from), let to = c.viewController(forKey: .to) else { return }
            // Not before this: the page coming in isn't laid out yet.
            c.animate { _ in
                guard let old = Self.find(from), let new = Self.find(to), old !== new, let was = old.place, let goes = new.place,
                      // Of another size (a longer question): then each goes with its page.
                      abs(was.width - goes.width) < 1, abs(was.height - goes.height) < 1 else { return }
                let boxes = old.box + new.box
                TabBarSlide.shared.turning = true
                var still: [UIView] = []
                UIView.performWithoutAnimation {
                    still = old.box.compactMap(Self.picture)
                    still.forEach(c.containerView.addSubview)
                    boxes.forEach { $0.alpha = 0 }
                }
                still.forEach { $0.transform = CGAffineTransform(translationX: 0, y: goes.maxY - was.maxY) }
                self.done = { still.forEach { $0.removeFromSuperview() }; boxes.forEach { $0.alpha = 1 } }
            } completion: { _ in self.done?(); self.done = nil; TabBarSlide.shared.turning = false }
        }

        /// With the glass's corners and shadow, which the copy leaves out.
        private static func picture(_ v: UIView) -> UIView? {
            guard let copy = v.snapshotView(afterScreenUpdates: false) else { return nil }
            copy.layer.cornerRadius = 24
            copy.layer.cornerCurve = .continuous
            copy.clipsToBounds = true
            let glass = UIView(frame: v.frame)
            glass.layer.shadowPath = UIBezierPath(roundedRect: glass.bounds, cornerRadius: 24).cgPath
            (glass.layer.shadowOpacity, glass.layer.shadowRadius, glass.layer.shadowOffset) = (0.08, 16, CGSize(width: 0, height: 4))
            glass.addSubview(copy)
            return glass
        }

        private var done: (() -> Void)?
        private var place: CGRect? { box.map(\.frame).reduce(nil) { $0?.union($1) ?? $1 } }

        /// What SwiftUI drew the box with: the views beside this one that lie within it. None found, and the box slides along.
        private var box: [UIView] {
            guard let host = view.superview, let page = host.superview else { return [] }
            // Or as far below as DrawnIn lowers it.
            var room = host.frame.insetBy(dx: -1, dy: -1)
            room.size.height += DrawnIn.drop
            return page.subviews.filter { $0 !== host && room.contains($0.frame) }
        }

        private static func find(_ page: UIViewController) -> Holder? {
            page as? Holder ?? page.children.lazy.compactMap(find).first
        }
    }
}

// Each asks about the tab bar itself: asked in the page, all its messages were gone through at every turn of the finger.
private struct WithBar<Buttons: View>: ViewModifier {
    let idle: Bool, buttons: Buttons
    func body(content: Content) -> some View {
        let small = idle && TabBarSlide.shared.away
        VStack(alignment: .leading, spacing: 0) {
            content
            // Room for the buttons (76) and a gap. The row stays when there is no model to pick.
            HStack { AIChoice(); Spacer(minLength: 0) }.frame(minHeight: 36).padding(.trailing, 84).padding(.top, 2)
                .frame(height: small ? 0 : nil, alignment: .top)
                .opacity(small ? 0 : 1).allowsHitTesting(!small).accessibilityHidden(small)
        }
        // Pinned to the box's corner, outside the stack that folds the starters, so the buttons never ride its layout.
        .overlay(alignment: .bottomTrailing) { buttons.opacity(small ? 0 : 1).allowsHitTesting(!small).accessibilityHidden(small) }
    }
}

private struct DrawnIn: ViewModifier {
    static let drop: CGFloat = 63
    let idle: Bool, by: CGFloat
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Content) -> some View {
        let small = idle && TabBarSlide.shared.away
        content
            // The row of buttons it lost.
            .padding(.top, small ? 38 : 0)
            // The gap over the bar (8), half the open bar (31) and half the small box (24): in the bar's middle.
            .offset(y: small ? by : 0)
            .animation(reduce ? nil : .smooth(duration: 0.38), value: small)
    }
}

/// UIKit, so it can refuse to start unless the finger goes down: a SwiftUI drag, whatever its direction, took the swipe back.
private struct DownPan: UIGestureRecognizerRepresentable {
    let swiped: () -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }
    func handleUIGestureRecognizerAction(_ pan: UIPanGestureRecognizer, context: Context) {
        if pan.state == .ended && pan.translation(in: pan.view).y > 40 { swiped() }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
            guard let pan = g as? UIPanGestureRecognizer else { return false }
            let v = pan.velocity(in: pan.view)
            return v.y > abs(v.x)
        }
        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}
