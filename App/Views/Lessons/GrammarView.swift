import SwiftUI

/// A lesson's grammar: a card a point. Only read: nothing here is learned, counted or kept.
struct LessonGrammar: View {
    let lesson: Lesson
    let book: Book
    let showPinyin: Bool
    let showMeaning: Bool
    let page: ScrollViewProxy
    @Binding var open: Word?
    @State private var asking: Asked?
    /// Kept here, not in the sheet, so an answer still coming shows when the sheet is opened again.
    @State private var askingIn: UUID?
    @State private var typed = Typing()
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao

    /// The point asked about, and its chat: the one kept from before, or a new one.
    private struct Asked: Identifiable {
        let id: UUID
        let point: GrammarPoint
        let about: String
    }

    var body: some View {
        let points = Catalog.grammar[lesson.id] ?? []
        VStack(alignment: .leading, spacing: 16) {
            if points.isEmpty {
                Text("The grammar of this lesson is coming soon.").font(.ui(.callout, .semibold)).foregroundStyle(Ink.secondary)
                    .padding(18).frame(maxWidth: .infinity, alignment: .leading).glassCard()
            } else {
                Text(counted(points.count, "grammar point")).font(.display(20, .black)).foregroundStyle(Ink.label).accessibilityAddTraits(.isHeader)
                ForEach(Array(points.enumerated()), id: \.offset) { i, point in
                    GrammarCard(number: i + 1, point: point, ask: { ask(point) }, backToTop: { page.scrollTo(point.titleVi, anchor: .top) })
                        .id(point.titleVi)
                }
            }
        }
        .environment(\.showsPinyin, showPinyin)
        .environment(\.showsMeaning, showMeaning)
        // Course words in the examples are links: they open the word's sheet.
        .environment(\.openURL, OpenURLAction { url in
            guard url.scheme == "baobao-word", let word = Catalog.wordIndex[String(url.absoluteString.dropFirst("baobao-word:".count))]?.word else { return .systemAction }
            open = word
            return .handled
        })
        .sheet(item: $asking) { asked in
            NavigationStack {
                Group {
                    if Gemini.shared.ready {
                        ChatThread(id: asked.id, about: asked.about, starters: Self.questions(asked.point), askingIn: $askingIn, typed: typed)
                    } else { ChatSetup() }
                }
                .navigationTitle("Ask \(mascot.name)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarLeading) { CloseButton() } }
            }
            .presentationDragIndicator(.visible)
        }
    }

    private func ask(_ point: GrammarPoint) {
        let about = "\(book.name) · Lesson \(lesson.number) · \(lesson.title): \(point.titleVi) (\(point.title))\n\(point.whole)"
        asking = Asked(id: Gemini.savedChats.first { $0.messages.first?.about == about }?.id ?? UUID(), point: point, about: about)
    }

    private static func questions(_ point: GrammarPoint) -> [AskRow.Question] {
        [.init(icon: .book, name: "In depth", text: "Giải thích kỹ hơn: \(point.titleVi)"),
         .init(icon: .brush, name: "Examples", text: "Cho thêm ví dụ: \(point.titleVi)"),
         .init(icon: .cards, name: "Mistakes", text: "Lỗi người Việt hay mắc: \(point.titleVi)"),
         .init(icon: .target, name: "Practice", text: "Cho bài tập luyện: \(point.titleVi)")]
    }
}

/// A point by its title, so a lesson can be looked over; opened, the point in short, then the rest in depth.
private struct GrammarCard: View {
    let number: Int
    let point: GrammarPoint
    let ask: () -> Void
    let backToTop: () -> Void
    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top, spacing: 4) {
                // No bounce: closing a tall card, it would cut into the title.
                Button { withAnimation(.smooth(duration: 0.4)) { expanded.toggle() } } label: { header }
                    .buttonStyle(.press)
                    .accessibilityLabel("\(point.titleVi), \(point.title)")
                    .accessibilityValue(expanded ? "Expanded" : "Collapsed")
                    .accessibilityAddTraits(.isHeader)
                Button(action: ask) { IconView(icon: .ai, size: 28).frame(width: 44, height: 44).contentShape(.rect) }
                    .buttonStyle(.press)
                    .padding(.top, -6).padding(.trailing, -8)
                    .accessibilityLabel("Ask AI about \(point.titleVi)")
            }
            if expanded { content.transition(.opacity.combined(with: .offset(y: reduce ? 0 : -24))) }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        // Closing, what fades out stays inside the card.
        .clipShape(.rect(cornerRadius: 26, style: .continuous))
        .glassCard(radius: 26)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)").font(.display(17, .black)).monospacedDigit().foregroundStyle(.white)
                .frame(width: 32, height: 32).background(Color(hex: Palette.sky), in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(point.titleVi).font(.display(20, .black, relativeTo: .title3))
                Text(point.title).font(.han(17, relativeTo: .callout)).foregroundStyle(Ink.secondary)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            Glyph("chevron", size: 16).foregroundStyle(Ink.tertiary).rotationEffect(.degrees(expanded ? 90 : 0)).frame(height: 32)
        }
        .contentShape(.rect)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 16) {
            AnswerParts(parts: Gemini.chatParts(point.body))
            ForEach(Array(point.sections.enumerated()), id: \.offset) { _, section in
                Ink.separator.frame(height: 2)
                VStack(alignment: .leading, spacing: 10) {
                    Text(section.title).font(.ui(.headline, .heavy)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                    AnswerParts(parts: Gemini.chatParts(section.body))
                }
            }
            // A card is long: read to its end, it closes from there, back at its title.
            Ink.separator.frame(height: 2)
            Button { withAnimation(.smooth(duration: 0.4)) { expanded = false; backToTop() } } label: {
                HStack(spacing: 8) {
                    Glyph("chevron", size: 14).rotationEffect(.degrees(-90))
                    Text("Collapse").font(.ui(.subheadline, .heavy))
                }
                .foregroundStyle(Ink.secondary)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.press)
            .accessibilityLabel("Collapse \(point.titleVi)")
            .padding(.vertical, -12)
        }
    }
}
