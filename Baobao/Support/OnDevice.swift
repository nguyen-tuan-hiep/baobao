import Foundation
import FoundationModels

/// Apple Intelligence's model on this device: the same three answers as Gemini (a word explained, a lesson's
/// dialogue, a chat reply), free, offline and private, on devices that have it. Same instructions as Gemini's; the
/// shape and counts come from @Generable types instead of a JSON schema.
@MainActor enum OnDevice {
    static let name = "Apple Intelligence"

    static var available: Bool { SystemLanguageModel.default.isAvailable }
    /// Why it can't be used here, for Settings; nil when it can.
    static var unavailableReason: String? {
        switch SystemLanguageModel.default.availability {
        case .available: nil
        case .unavailable(.deviceNotEligible): "This device doesn't support Apple Intelligence."
        case .unavailable(.appleIntelligenceNotEnabled): "Turn on Apple Intelligence in the Settings app to use it."
        case .unavailable(.modelNotReady): "Apple Intelligence is still downloading. Try again later."
        case .unavailable: "Apple Intelligence isn't available right now."
        }
    }
    /// Whether the model writes Vietnamese, the language every answer is in.
    static var speaksVietnamese: Bool { SystemLanguageModel.default.supportsLocale(Locale(identifier: "vi")) }

    // MARK: Shapes

    @Generable struct Sentence {
        @Guide(description: "The sentence in simplified Chinese") var hanzi: String
        @Guide(description: "The sentence in pinyin with tone marks") var pinyin: String
        @Guide(description: "Vietnamese translation") var vi: String
    }
    @Generable struct Other {
        @Guide(description: "Simplified Chinese") var hanzi: String
        @Guide(description: "Pinyin with tone marks") var pinyin: String
        @Guide(description: "Short Vietnamese meaning") var vi: String
        @Guide(description: "How it differs, in Vietnamese") var difference: String
    }
    @Generable struct Explained {
        var meaning: String
        var hanviet: String
        @Guide(.count(2)) var examples: [Sentence]
        @Guide(.maximumCount(3)) var similar: [Other]
        @Guide(.maximumCount(3)) var lookalike: [Other]
        var tip: String
    }
    @Generable struct Said {
        var speaker: String
        @Guide(description: "The line split into words and Chinese punctuation, in order") var tokens: [String]
        var pinyin: String
        var vi: String
    }
    @Generable struct Dialogue {
        var title: String
        @Guide(.count(6...10)) var lines: [Said]
    }
    @Generable struct Example {
        @Guide(description: "The sentence split into words and Chinese punctuation, in order") var tokens: [String]
        var pinyin: String
        var vi: String
    }
    @Generable struct ChatPassage {
        @Guide(description: "The entire connected passage split into words and Chinese punctuation, in order") var tokens: [String]
        @Guide(description: "Pinyin for the whole passage with tone marks") var pinyin: String
        @Guide(description: "Natural Vietnamese translation of the whole passage") var vi: String
    }
    @Generable struct Reply {
        var answer: String
        @Guide(description: "The one connected text requested by the learner; nil unless they ask for a paragraph, passage or story")
        var passage: ChatPassage?
        @Guide(.maximumCount(3)) var examples: [Example]
    }

    // MARK: Answers

    static func explain(_ prompt: String, partial: @escaping (Gemini.Answer) -> Void) async throws -> Gemini.Answer {
        func answer(_ e: Explained.PartiallyGenerated) -> Gemini.Answer {
            Gemini.Answer(meaning: e.meaning ?? "", hanviet: e.hanviet ?? "",
                          examples: (e.examples ?? []).map { .init(hanzi: $0.hanzi ?? "", pinyin: $0.pinyin ?? "", vi: $0.vi ?? "") },
                          tip: e.tip ?? "", similar: (e.similar ?? []).map(compare), lookalike: (e.lookalike ?? []).map(compare))
        }
        func compare(_ o: Other.PartiallyGenerated) -> Gemini.Compare {
            .init(hanzi: o.hanzi ?? "", pinyin: o.pinyin ?? "", vi: o.vi ?? "", difference: o.difference ?? "")
        }
        let e = try await stream(prompt, instructions: Gemini.instructions, as: Explained.self) { partial(answer($0)) }
        return answer(e.asPartiallyGenerated())
    }

    static func passage(_ prompt: String, partial: @escaping (Gemini.Passage) -> Void) async throws -> Gemini.Passage {
        func passage(_ d: Dialogue.PartiallyGenerated) -> Gemini.Passage {
            Gemini.Passage(title: d.title ?? "", lines: (d.lines ?? []).compactMap { l in
                // A line still being written shows once its speaker is known.
                l.speaker.map { Gemini.Line(speaker: $0, tokens: l.tokens ?? [], pinyin: l.pinyin ?? "", vi: l.vi ?? "") }
            })
        }
        let d = try await stream(prompt, instructions: Gemini.passageInstructions, as: Dialogue.self) { partial(passage($0)) }
        return passage(d.asPartiallyGenerated())
    }

    /// The talk so far goes in the prompt: the model's context is small (about 4,000 tokens), so only the last few.
    static func reply(to question: String, after earlier: [Gemini.Message], partial: @escaping (String) -> Void) async throws -> Gemini.Message {
        let talk = earlier.suffix(4).map { ($0.fromUser ? "Learner: " : "Baobao: ") + $0.context }.joined(separator: "\n")
        let prompt = (talk.isEmpty ? "" : "The talk so far:\n\(talk)\n\n") + "Learner: \(question)"
        let r = try await stream(prompt, instructions: Gemini.chatInstructions, as: Reply.self) { if let a = $0.answer { partial(a) } }
        return Gemini.Message(fromUser: false, text: r.answer.trimmingCharacters(in: .whitespacesAndNewlines),
                              passage: r.passage.map { Gemini.ChatPassage(tokens: $0.tokens, pinyin: $0.pinyin, vi: $0.vi) },
                              examples: r.examples.map { Gemini.ChatExample(tokens: $0.tokens, pinyin: $0.pinyin, vi: $0.vi) })
    }

    /// One answer in `T`'s shape, each snapshot to `partial` as it is written.
    private static func stream<T: Generable>(_ prompt: String, instructions: String, as type: T.Type,
                                             partial: (T.PartiallyGenerated) -> Void) async throws -> T {
        let session = LanguageModelSession(instructions: instructions)
        let stream = session.streamResponse(to: prompt, generating: type)
        for try await snapshot in stream { partial(snapshot.content) }
        return try await stream.collect().content
    }
}
