import SwiftUI

/// Talk with Baobao: questions about Chinese answered by the Gemini model chosen in Settings.
/// The tab opens on a box to ask Baobao, with the kept chats under it; each chat opens on its own page.
struct ChatView: View {
    @State private var ai = Gemini.shared
    @State private var chats = Gemini.savedChats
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
    /// A new chat opened from the box, with its question.
    @State private var asked: Route?

    /// A chat's page; a new chat's id is not among the kept ones until its first question is sent.
    struct Route: Hashable { let id: UUID; var question: String? = nil }

    /// A question with blanks: the words before and after, and one blank, or a list of two or more ("A, B và C").
    struct Template: Hashable {
        var lead: String
        var tail = ""
        var list = false
        /// How it reads in the card, the blanks drawn as lines.
        var shown: String { [lead, list ? "___ và ___" : "___", tail].filter { !$0.isEmpty }.joined(separator: " ") }
        /// The question once the blanks are filled.
        func question(_ fills: [String]) -> String {
            let f = fills.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
            let middle = f.count < 2 ? f.joined() : f.dropLast().joined(separator: ", ") + " và " + f.last!
            return [lead, middle, tail].filter { !$0.isEmpty }.joined(separator: " ")
        }
    }

    private static let starters = [
        Template(lead: "Giải thích từ"),
        Template(lead: "Phân biệt", list: true),
        Template(lead: "Cách dùng"),
        Template(lead: "Đặt câu với"),
        Template(lead: "", tail: "nói bằng tiếng Trung thế nào?"),
    ]

    var body: some View {
        Group {
            if ai.key == nil { setup } else { list }
        }
        .rootChrome(.chat)
        .appDestinations()
        .toolbar {
            if ai.key != nil {
                // The model, the key and today's free requests, one tap from the chats.
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink { AISettingsView() } label: { IconView(icon: .gear, size: 26) }.accessibilityLabel("AI Settings")
                }
            }
        }
        .navigationDestination(for: Route.self) { ChatThread(id: $0.id, first: $0.question, chats: $chats, askingIn: $askingIn, typed: typed) }
        .navigationDestination(item: $asked) { ChatThread(id: $0.id, first: $0.question, chats: $chats, askingIn: $askingIn, typed: typed) }
    }

    private var setup: some View {
        VStack(spacing: 16) {
            LiveBaobao(.searching, size: 110)
            Text("Chat with Baobao").font(.ui(.title2, .heavy))
            Text("Add a free Gemini API key in Settings, then ask Baobao anything about Chinese.")
                .font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary).multilineTextAlignment(.center)
            NavigationLink { AISettingsView() } label: {
                Label { Text("Set Up Gemini") } icon: { IconView(icon: .key, size: 24) }
            }
            .buttonStyle(.inkPillFull)
        }
        .padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Laid out as Saved is: a grouped List of raised rows, swiped left to delete.
    private var list: some View {
        List {
            Group {
                Section {
                    ForEach(chats.sorted { $0.updated > $1.updated }) { chat in
                        row(chat)
                            .swipeActions {
                                // Not role: .destructive, which would take the row away before the alert is answered.
                                Button { confirmDelete(chat) } label: { Glyph.image("trash", size: 24, white: true) }.tint(.red).accessibilityLabel("Delete")
                            }
                            .contextMenu {
                                Button(role: .destructive) { confirmDelete(chat) } label: { Label("Delete", menuGlyph: "trash") }
                            }
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 24) {
                        // A List's first section header sits 10 points lower than a ScrollView's top: pulled up to line up with the other tabs.
                        PageHeader(eyebrow: "Ask anything about Chinese", title: "Chat", pose: .ai).padding(.top, -10)
                        if !chats.isEmpty { SectionTitle(text: "Recent", trailing: "\(chats.count)") }
                    }
                    .textCase(nil).padding(.horizontal, -16).padding(.bottom, 4)
                } footer: {
                    if !chats.isEmpty { Text("Swipe left on a chat to delete it.").font(.ui(.footnote)) }
                }
            }
            .listRowBackground(RaisedRow())
            .listRowSeparator(.hidden)
        }
        .listRowSpacing(8)
        .listStyle(.insetGrouped)
        .listSectionSpacing(24)
        .modifier(ReadableList())
        .scrollContentBackground(.hidden)
        .contentMargins(.top, 0, for: .scrollContent)
        .background(Ink.paper)
        .scrollDismissesKeyboard(.interactively)
        // A tap anywhere off the box lets it go, and the starters with it.
        .simultaneousGesture(TapGesture().onEnded { boxFocused = false; blank = nil })
        .safeAreaInset(edge: .bottom) { ask }
        // As Saved: a List under the automatic title mode keeps room for a large title above the header.
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The starters in one glass card over the box: a tap puts one in the box, to be finished and sent.
    private var starters: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Try asking").font(.ui(.subheadline, .heavy)).foregroundStyle(Ink.secondary)
                Spacer()
                Button { withAnimation(.smooth) { startersClosed = true } } label: { Glyph("clear", size: 22) }
                    .buttonStyle(.press).accessibilityLabel("Close")
            }
            .padding(.bottom, 4)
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
        .padding(.horizontal, 16).padding(.vertical, 12)
        .glassEffect(.regular, in: .rect(cornerRadius: 22, style: .continuous))
        .readable()
    }

    /// The box under the page that starts a new chat, as a chat's own box sits under its messages.
    private var ask: some View {
        VStack(spacing: 10) {
            // Shown while the box is tapped and still empty, until closed; typing puts them away.
            if boxFocused && draft.isEmpty && template == nil && !startersClosed { starters.transition(.opacity.combined(with: .move(edge: .bottom))) }
            box
        }
        .animation(.smooth, value: boxFocused && draft.isEmpty && template == nil && !startersClosed)
        .padding(.top, 4)
    }

    private var box: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Group {
                if let template { filling(template) } else {
                    HStack(alignment: .center, spacing: 8) {
                        TextField("Ask Baobao…", text: $draft, axis: .vertical)
                            .font(.ui(.body, .semibold)).lineLimit(1...5)
                            .focused($boxFocused)
                        // Typed text clears from here; an empty box opens the templates, when they are not showing.
                        if !draft.isEmpty {
                            Button { draft = ""; boxFocused = true } label: { Glyph("clear", size: 20) }
                                .buttonStyle(.press).accessibilityLabel("Clear")
                        } else if !(boxFocused && !startersClosed) {
                            Button { withAnimation(.smooth) { startersClosed = false }; boxFocused = true } label: { Glyph("sparkle", size: 20).foregroundStyle(Palette.accentInk) }
                                .buttonStyle(.press).accessibilityLabel("Show templates")
                        }
                    }
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 11)
            .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 22, style: .continuous))
            let question = template.map { $0.question(fills) } ?? draft
            let ready = !question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && (template == nil || fills.allSatisfy { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) && askingIn == nil
            Button { start(question); template = nil } label: {
                Glyph("arrow", size: 20).foregroundStyle(.white).rotationEffect(.degrees(-90)).frame(width: 44, height: 44)
            }
            .buttonStyle(Chunky(face: ready ? Color(hex: Palette.sky) : Ink.fill, edge: ready ? Palette.edge(Palette.sky) : Ink.cardEdge, shape: Circle(), depth: 3))
            .disabled(!ready)
            .accessibilityLabel("Send")
        }
        .padding(.vertical, 8)
        .readable()
    }

    /// The template's words with a small field for each blank, wrapping as a sentence does.
    private func filling(_ t: Template) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Flow(spacing: 6, lineSpacing: 8) {
                if !t.lead.isEmpty { Text(t.lead) }
                ForEach(fills.indices, id: \.self) { i in
                    if i > 0 { Text(i == fills.count - 1 ? "và" : ",").padding(.leading, i == fills.count - 1 ? 0 : -4) }
                    TextField("…", text: $fills[i])
                        .focused($blank, equals: i)
                        .fixedSize()
                        .frame(minWidth: 36)
                        .padding(.horizontal, 8).padding(.vertical, 2)
                        .background(Color(hex: Palette.sky).opacity(0.18), in: .rect(cornerRadius: 8, style: .continuous))
                        .foregroundStyle(Palette.accentInk)
                        .submitLabel(i == fills.count - 1 ? .done : .next)
                        .onSubmit { blank = i + 1 < fills.count ? i + 1 : nil }
                }
                if t.list {
                    Button { fills.append(""); Task { blank = fills.count - 1 } } label: { Glyph("plus", size: 16).foregroundStyle(Palette.accentInk) }
                        .buttonStyle(.press).accessibilityLabel("Add a word")
                }
                if !t.tail.isEmpty { Text(t.tail) }
            }
            .font(.ui(.body, .semibold))
            .frame(maxWidth: .infinity, alignment: .leading)
            // Back to free text.
            Button { template = nil; Task { boxFocused = true } } label: { Glyph("clear", size: 20) }
                .buttonStyle(.press).accessibilityLabel("Clear template")
        }
    }

    private func use(_ t: Template) {
        fills = Array(repeating: "", count: t.list ? 2 : 1)
        template = t
        Task { blank = 0 }
    }

    private func start(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, askingIn == nil else { return }
        draft = ""
        asked = Route(id: UUID(), question: question)
    }

    private func confirmDelete(_ chat: Gemini.Chat) {
        confirmDestructive("Delete this chat?", message: "Its messages are deleted from this device.", action: "Delete Chat") {
            withAnimation(.smooth) {
                chats.removeAll { $0.id == chat.id }
                Gemini.savedChats = chats
            }
        }
    }

    private func row(_ chat: Gemini.Chat) -> some View {
        NavigationLink(value: Route(id: chat.id)) {
            HStack(spacing: 14) {
                IconView(icon: .ai, size: 34).frame(width: 40, height: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text(chat.title).font(.ui(.headline, .heavy)).lineLimit(1)
                    Text("\(chat.updated.formatted(date: .abbreviated, time: .shortened)) · \(chat.messages.count) messages")
                        .font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary).lineLimit(1)
                }
                Spacer(minLength: 8)
                if askingIn == chat.id { Loading(size: 22) }
                Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary)
            }
            .padding(.top, 8).padding(.bottom, 12)
            .contentShape(.rect)
        }
        .navigationLinkIndicatorVisibility(.hidden)
        .foregroundStyle(Ink.label)
    }
}

/// One chat. Each question goes with the 5 messages before it, so Baobao follows the talk without resending all of it.
private struct ChatThread: View {
    let id: UUID
    /// A new chat's question from the tab's box, sent once the page opens.
    let first: String?
    @Binding var chats: [Gemini.Chat]
    @Binding var askingIn: UUID?
    let typed: Typing
    @State private var ai = Gemini.shared
    @State private var draft = ""
    @State private var error: String?
    @State private var word: Word?
    @FocusState private var typing: Bool
    @Environment(\.dismiss) private var dismiss

    private var messages: [Gemini.Message] { chats.first { $0.id == id }?.messages ?? [] }
    private var asking: Bool { askingIn != nil }

    var body: some View {
        talk
            .task { if let first, messages.isEmpty { send(first) } }
            .toolbar {
                if !messages.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            confirmDestructive("Delete this chat?", message: "Its messages are deleted from this device.", action: "Delete Chat") {
                                chats.removeAll { $0.id == id }
                                Gemini.savedChats = chats
                                dismiss()
                            }
                        } label: { IconView(icon: .trash, size: 26) }.accessibilityLabel("Delete Chat")
                    }
                }
            }
            .sheet(item: $word) { WordSheet(word: $0) }
            // Course words in the examples are links: they open the word's sheet.
            .environment(\.openURL, OpenURLAction { url in
                let wordId = String(url.absoluteString.dropFirst("baobao-word:".count))
                guard url.scheme == "baobao-word", let w = Catalog.wordIndex[wordId]?.word else { return .systemAction }
                word = w
                return .handled
            })
    }

    private var talk: some View {
        ScrollViewReader { scroll in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 14) {
                    bubble(.init(fromUser: false, text: "Chào bạn! Mình là Baobao 🥟 Bạn muốn hỏi gì về tiếng Trung nào?"))
                    ForEach(messages) { bubble($0).id($0.id) }
                    if askingIn == id {
                        if typed.shown.isEmpty { HStack(alignment: .top, spacing: 8) { avatar; Loading(size: 28).padding(10) }.id("asking") }
                        else { bubble(.init(fromUser: false, text: typed.shown)).id("typing") }
                    }
                    if let error {
                        Text(error).font(.ui(.footnote, .semibold)).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
                    }
                    if let limit = ai.limit(ai.model) {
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
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) { composer }
            .onChange(of: messages.count) { withAnimation(.smooth) { scroll.scrollTo("end", anchor: .bottom) } }
            .onChange(of: asking) { withAnimation(.smooth) { scroll.scrollTo("end", anchor: .bottom) } }
            .onChange(of: typed.shown) { scroll.scrollTo("end", anchor: .bottom) }
            .onAppear { scroll.scrollTo("end", anchor: .bottom) }
        }
    }

    private var composer: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Ask Baobao…", text: $draft, axis: .vertical)
                .font(.ui(.body, .semibold)).lineLimit(1...5)
                .focused($typing)
                .padding(.horizontal, 16).padding(.vertical, 11)
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 22, style: .continuous))
            let ready = !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !asking
            Button { send(draft) } label: {
                Glyph("arrow", size: 20).foregroundStyle(.white).rotationEffect(.degrees(-90)).frame(width: 44, height: 44)
            }
            .buttonStyle(Chunky(face: ready ? Color(hex: Palette.sky) : Ink.fill, edge: ready ? Palette.edge(Palette.sky) : Ink.cardEdge, shape: Circle(), depth: 3))
            .disabled(!ready)
            .accessibilityLabel("Send")
        }
        .padding(.vertical, 8)
        .readable()
    }

    private var avatar: some View {
        LiveBaobao(mood: .happy, size: 40).frame(width: 36, height: 36).accessibilityHidden(true)
    }

    /// The learner, across from Baobao.
    private var me: some View {
        IconView(icon: .me, size: 34).frame(width: 36, height: 36).accessibilityHidden(true)
    }

    private func bubble(_ m: Gemini.Message) -> some View {
        let text = (try? AttributedString(markdown: m.text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace))) ?? AttributedString(m.text)
        return HStack(alignment: .top, spacing: 6) {
            if m.fromUser { Spacer(minLength: 0) } else { avatar }
            VStack(alignment: .leading, spacing: 10) {
                Text(text).font(.ui(.body, .medium)).textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                ForEach(m.examples ?? [], id: \.self) { example($0) }
            }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .modifier(GlassCard(radius: 18, tint: m.fromUser ? Palette.sky : nil))
                .padding(.bottom, GlassCard.depth)
            if m.fromUser { me } else { Spacer(minLength: 0) }
        }
    }

    /// An example as the word sheet shows one: the sentence, its pinyin and meaning, and a speaker.
    private func example(_ e: Gemini.ChatExample) -> some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                Text(linked(e.tokens)).font(.han(22))
                Text(e.pinyin).font(.pinyin(.subheadline, .bold)).foregroundStyle(Palette.accentInk)
                Text(e.vi).font(.ui(.subheadline, .semibold)).foregroundStyle(Ink.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            SpeakButton(text: e.hanzi, size: 36, plain: true)
        }
        .padding(.horizontal, 12).padding(.vertical, 10)
        .background(Ink.fill, in: .rect(cornerRadius: 14, style: .continuous))
    }

    /// The sentence with its course words as links, underlined so they show they can be tapped.
    private func linked(_ tokens: [String]) -> AttributedString {
        tokens.reduce(into: AttributedString()) { out, token in
            var piece = AttributedString(token)
            if let w = Dialogue.byHanzi[token], let url = URL(string: "baobao-word:\(w.id)") {
                piece.link = url
                piece.foregroundColor = Ink.label
                piece.underlineStyle = .single
                piece.underlineColor = UIColor(Color(hex: Palette.accent))
            }
            out += piece
        }
    }

    private func send(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !asking else { return }
        let earlier = messages
        // A new chat is kept from its first question on.
        if !chats.contains(where: { $0.id == id }) { chats.append(Gemini.Chat(id: id)) }
        add(.init(fromUser: true, text: question))
        draft = ""; error = nil; askingIn = id
        let t = typed
        t.received = ""; t.shown = ""
        Task {
            // Gemini sends a short answer in a burst: it is shown a few letters at a time, as if typed.
            let typer = Task {
                while !Task.isCancelled {
                    // About 80 letters a second, faster when far behind so a long answer doesn't drag.
                    if t.shown.count < t.received.count {
                        t.shown = String(t.received.prefix(t.shown.count + max(2, (t.received.count - t.shown.count) / 30)))
                    }
                    try? await Task.sleep(for: .milliseconds(25))
                }
            }
            do {
                let reply = try await ai.reply(to: question, after: earlier) { t.received = $0 }
                t.received = reply.text
                // Let the typing catch up before the whole message, with its examples, takes its place.
                let by = Date.now.addingTimeInterval(4)
                while t.shown.count < t.received.count, Date.now < by { try? await Task.sleep(for: .milliseconds(25)) }
                add(reply)
            }
            catch { self.error = error.localizedDescription }
            typer.cancel()
            t.received = ""; t.shown = ""
            askingIn = nil
        }
    }

    /// Adds to this chat in the kept list, which stays even if the page is closed before Baobao answers.
    private func add(_ m: Gemini.Message) {
        guard let i = chats.firstIndex(where: { $0.id == id }) else { return }
        chats[i].messages.append(m)
        chats[i].updated = .now
        Gemini.savedChats = chats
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
        for (i, p) in rows(bounds.width, subviews).places.enumerated() {
            subviews[i].place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }

    /// Each view's place, each row's views centred on the row's height.
    private func rows(_ width: CGFloat, _ subviews: Subviews) -> (places: [CGPoint], size: CGSize) {
        var places: [CGPoint] = [], row: [(Int, CGSize)] = []
        var x: CGFloat = 0, y: CGFloat = 0, widest: CGFloat = 0
        func close() {
            let h = row.map(\.1.height).max() ?? 0
            for (i, s) in row { places[i].y = y + (h - s.height) / 2 }
            y += h + lineSpacing; row = []
        }
        for v in subviews {
            let s = v.sizeThatFits(.unspecified)
            if x > 0, x + s.width > width { widest = max(widest, x - spacing); close(); x = 0 }
            places.append(CGPoint(x: x, y: 0)); row.append((places.count - 1, s))
            x += s.width + spacing
        }
        widest = max(widest, x - spacing)
        if !row.isEmpty { close() }
        return (places, CGSize(width: max(widest, 0), height: max(y - lineSpacing, 0)))
    }
}
