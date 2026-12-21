import Foundation
import Observation

/// Gemini with the user's own key (the free tier is enough for one person): explains a word with example sentences.
/// Everything stays on this device and out of sync and backups: the key in the Keychain, answers in Caches, usage in
/// UserDefaults.
@MainActor @Observable final class Gemini {
    static let shared = Gemini()

    struct Model: Codable, Hashable, Identifiable {
        let name: String // "models/gemini-…"
        let displayName: String?
        let supportedGenerationMethods: [String]?
        var id: String { String(name.dropFirst("models/".count)) }
    }

    /// One day's use of one model, as Google's usageMetadata counts it.
    struct Usage: Codable, Equatable {
        var requests = 0, input = 0, output = 0, thoughts = 0, errors = 0
        var tokens: Int { input + output + thoughts }
        static func + (a: Usage, b: Usage) -> Usage {
            Usage(requests: a.requests + b.requests, input: a.input + b.input, output: a.output + b.output,
                  thoughts: a.thoughts + b.thoughts, errors: a.errors + b.errors)
        }
    }

    struct Example: Codable, Hashable { let hanzi: String; let pinyin: String; let vi: String }
    /// Another word set beside this one: how they differ in use, or in shape.
    struct Compare: Codable, Hashable { let hanzi: String; let pinyin: String; let vi: String; let difference: String }
    struct Answer: Codable, Equatable {
        let meaning: String
        let hanviet: String
        let examples: [Example]
        let tip: String
        /// Words close in meaning, and characters that look alike. Nil in answers kept from before they were asked for.
        var similar: [Compare]? = nil
        var lookalike: [Compare]? = nil
        var model: String? = nil
        var date: Date? = nil
    }

    enum Failure: LocalizedError {
        case noKey, noModel, http(Int, String), empty(String)
        /// The model can't be used with this key; it is taken off the list.
        case closed(String, next: String)
        /// A 429, with which of Google's request quotas ran out when it says so.
        case quota(Quota?)
        var errorDescription: String? {
            switch self {
            case .noKey: "Add a Gemini API key first."
            case .noModel: "Pick a model first."
            case .quota(let q?) where !q.daily:
                "Too many requests this minute\(q.limit.map { " (limit \($0))" } ?? ""). Try again in \(q.retry ?? "a minute")."
            case .quota(let q): "Today's free limit\(q?.limit.map { " (\($0) requests)" } ?? "") for this model is used up. It resets at \(Gemini.resetTime)."
            case .http(_, let message): message
            case .empty(let why): "Gemini gave no answer (\(why))."
            case .closed(let id, let next): "\(id) can't be used with this key, so it's left out of the list now. Ask again to use \(next)."
            }
        }
    }

    private static let base = URL(string: "https://generativelanguage.googleapis.com/v1beta/")!
    private static let keyService = "app.baobao.hanyu.gemini"
    private static let modelKey = "geminiModel", usageKey = "geminiUsage"
    private static var d: UserDefaults { .standard }

    var key: String? {
        // Another key may reach other models: test them again.
        didSet { Sync.store(key, Self.keyService); if key != oldValue { checked = [:]; Self.d.removeObject(forKey: Self.checkedKey) } }
    }
    var model: String { didSet { Self.d.set(model, forKey: Self.modelKey) } }
    /// Answer with Apple Intelligence on this device instead of Gemini, where it is available.
    var onDevice = UserDefaults.standard.bool(forKey: "aiOnDevice") { didSet { Self.d.set(onDevice, forKey: "aiOnDevice") } }
    /// Apple Intelligence answers now: chosen and available here.
    var usesOnDevice: Bool { onDevice && OnDevice.available }
    /// Something can answer: Apple Intelligence, or Gemini with a key.
    var ready: Bool { usesOnDevice || key != nil }
    /// The models that answered their test, kept so Settings shows them at once after a cold start, without asking Google again.
    var models: [Model] = (UserDefaults.standard.data(forKey: Gemini.modelsKey)).flatMap { try? JSONDecoder().decode([Model].self, from: $0) } ?? [] {
        didSet { Self.d.set(try? JSONEncoder().encode(models), forKey: Self.modelsKey) }
    }
    private static let modelsKey = "geminiModels"
    /// The models were last tested over a week ago: time to list and test them again.
    var stale: Bool { (Self.d.object(forKey: Self.checkedAtKey) as? Date ?? .distantPast) < Date.now.addingTimeInterval(-7 * 86_400) }
    /// "2026-12-20 gemini-…" → that day's use. Days are Google's: quotas reset at midnight Pacific time.
    private(set) var usage: [String: Usage]
    var lastError: String?

    /// A model's free quota. Google doesn't say it through the API (only AI Studio shows it), so the user can set it.
    struct Limit: Codable, Equatable { var perDay: Int; var perMinute: Int }
    private static let limitsKey = "geminiLimits"
    private var limits: [String: Limit] = (UserDefaults.standard.data(forKey: Gemini.limitsKey)).flatMap { try? JSONDecoder().decode([String: Limit].self, from: $0) } ?? [:]
    /// shortcut: Flash-Lite's 15 a minute and 500 a day are what guides report for the free tier, not Google; edit if AI Studio differs.
    /// What a 429 taught, else the free tier: Flash-Lite 500 a day; Gemma 4 14,400 a day, 30 a minute (AI Studio, Dec 2026).
    func limit(_ model: String) -> Limit? {
        limits[model] ?? (model.contains("flash-lite") ? Limit(perDay: 500, perMinute: 15)
            : model.hasPrefix("gemma") ? Limit(perDay: 14_400, perMinute: 30) : nil)
    }
    func setLimit(_ limit: Limit?, for model: String) {
        limits[model] = limit
        Self.d.set(try? JSONEncoder().encode(limits), forKey: Self.limitsKey)
    }
    private static let plainKey = "geminiPlainModels"
    private var plainModels = Set(UserDefaults.standard.stringArray(forKey: Gemini.plainKey) ?? [])
    /// Each model's answer to a test request: true if it answered, false if it can't be used with this key (retired,
    /// no free quota, or too slow). Checked again after a week.
    private static let checkedKey = "geminiCheckedModels", checkedAtKey = "geminiCheckedAt"
    private var checked = (UserDefaults.standard.dictionary(forKey: Gemini.checkedKey) as? [String: Bool]) ?? [:]
    /// Why each model that failed the test failed, for Settings to show.
    private static let failedKey = "geminiFailedModels"
    private(set) var failed = (UserDefaults.standard.dictionary(forKey: Gemini.failedKey) as? [String: String]) ?? [:]
    /// True while the test requests are out.
    private(set) var checking = false
    /// The models Google lists that write text, before the test.
    private var listed: [Model] = []

    /// The JSON object in a reply, without the ```json fence a plain-prompted model may put round it.
    nonisolated static func json(in text: String) -> String {
        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start < end else { return text }
        return String(text[start...end])
    }

    /// A JSON object cut off mid-stream, closed so what has come can be read: an open string, array or object is closed,
    /// and an array's last item, still being written, is left out until it is whole. Nil if it can't be read yet.
    nonisolated static func closed(_ text: String) -> String? {
        guard let start = text.firstIndex(of: "{") else { return nil }
        var out = String(text[start...])
        var stack: [(close: Character, at: String.Index)] = [], inString = false, escape = false
        for i in out.indices {
            let c = out[i]
            if inString {
                if escape { escape = false } else if c == "\\" { escape = true } else if c == "\"" { inString = false }
            } else if c == "\"" { inString = true }
            else if c == "{" { stack.append(("}", i)) } else if c == "[" { stack.append(("]", i)) }
            else if c == "}" || c == "]" { _ = stack.popLast() }
        }
        if let cut = stack.indices.dropFirst().first(where: { stack[$0].close == "}" && stack[$0 - 1].close == "]" }) {
            out = String(out[..<stack[cut].at])
            stack.removeSubrange(cut...)
        } else if inString {
            if escape { out.removeLast() }
            if let r = out.range(of: #"\\u[0-9a-fA-F]{0,3}$"#, options: .regularExpression) { out.removeSubrange(r) }
            out += "\""
        }
        out = out.trimmingCharacters(in: .whitespacesAndNewlines)
        if out.hasSuffix(",") { out.removeLast() }
        let close = String(stack.reversed().map(\.close))
        // `{"ans` closes to `{"ans"`: a key with no value yet.
        for tail in out.hasSuffix(":") ? ["null"] : ["", ":null"] where (try? JSONSerialization.jsonObject(with: Data((out + tail + close).utf8))) != nil {
            return out + tail + close
        }
        return nil
    }

    /// JSON with each object's keys in the order the answer is shown: Gemini writes the fields in the schema's order,
    /// so a streamed answer fills in from the top. Keys not ranked follow, sorted.
    nonisolated static func ordered(_ v: Any) -> String {
        let rank = ["type", "properties", "items", "required", "answer", "passage", "title", "meaning", "hanviet", "examples", "similar",
                    "lookalike", "tip", "lines", "speaker", "tokens", "hanzi", "pinyin", "vi", "difference"]
        switch v {
        case let d as [String: Any]:
            let keys = d.keys.sorted { (rank.firstIndex(of: $0) ?? rank.count, $0) < (rank.firstIndex(of: $1) ?? rank.count, $1) }
            return "{" + keys.map { ordered($0) + ":" + ordered(d[$0]!) }.joined(separator: ",") + "}"
        case let a as [Any]: return "[" + a.map(ordered).joined(separator: ",") + "]"
        default: return String(decoding: (try? JSONSerialization.data(withJSONObject: v, options: .fragmentsAllowed)) ?? Data(), as: UTF8.self)
        }
    }

    /// What can be read of a reply still coming: the fields not written yet take `blank`'s values.
    nonisolated static func partial<T: Decodable>(_ text: String, blank: [String: Any]) -> T? {
        guard let json = closed(text), var o = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any] else { return nil }
        for (k, v) in blank where o[k] == nil || o[k] is NSNull { o[k] = v }
        guard let data = try? JSONSerialization.data(withJSONObject: o) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    /// Requests sent in the last minute, for the per-minute limit. Not kept: a minute passes before a relaunch matters.
    private var sent: [Date] = []
    var lastMinute: Int { sent.filter { $0 > Date.now.addingTimeInterval(-60) }.count }

    private init() {
        key = Sync.stored(Self.keyService)
        model = Self.d.string(forKey: Self.modelKey) ?? ""
        usage = (Self.d.data(forKey: Self.usageKey)).flatMap { try? JSONDecoder().decode([String: Usage].self, from: $0) } ?? [:]
    }

    // MARK: Usage

    nonisolated private static let pacific = TimeZone(identifier: "America/Los_Angeles")!
    nonisolated static func day(_ date: Date = .now) -> String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = pacific
        let c = cal.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
    }
    /// The next midnight in California, in this device's time ("15:00").
    nonisolated static var resetTime: String {
        var cal = Calendar(identifier: .gregorian); cal.timeZone = pacific
        let next = cal.nextDate(after: .now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime) ?? .now
        return next.formatted(date: .omitted, time: .shortened)
    }

    /// Use per model over the last `days` Google days, today included.
    func usage(days: Int) -> [String: Usage] {
        let keep = Set((0..<days).map { Self.day(Date.now.addingTimeInterval(-86_400 * Double($0))) })
        var out: [String: Usage] = [:]
        for (k, u) in usage {
            let parts = k.split(separator: " ", maxSplits: 1)
            if parts.count == 2, keep.contains(String(parts[0])) { out[String(parts[1]), default: Usage()] = out[String(parts[1]), default: Usage()] + u }
        }
        return out
    }

    private func record(_ u: Usage, model: String) {
        let today = Self.day()
        usage["\(today) \(model)", default: Usage()] = usage["\(today) \(model)", default: Usage()] + u
        // Kept for 31 days: enough for the month shown.
        let oldest = Self.day(Date.now.addingTimeInterval(-86_400 * 31))
        usage = usage.filter { $0.key >= oldest }
        Self.d.set(try? JSONEncoder().encode(usage), forKey: Self.usageKey)
    }

    // MARK: Requests

    private func request(_ path: String, body: Data? = nil) throws -> URLRequest {
        guard let key, !key.isEmpty else { throw Failure.noKey }
        var r = URLRequest(url: URL(string: path, relativeTo: Self.base)!, timeoutInterval: 60)
        r.setValue(key, forHTTPHeaderField: "x-goog-api-key") // a header, so the key never sits in a URL
        if let body { r.httpMethod = "POST"; r.httpBody = body; r.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        return r
    }

    nonisolated private static func check(_ data: Data, _ response: URLResponse) throws {
        guard let code = (response as? HTTPURLResponse)?.statusCode, code != 200 else { return }
        if code == 429 { throw Failure.quota(quota(data)) }
        struct E: Decodable { struct Inner: Decodable { let message: String? }; let error: Inner? }
        throw Failure.http(code, (try? JSONDecoder().decode(E.self, from: data))?.error?.message ?? "HTTP \(code)")
    }

    /// Which request quota a 429 names: a day's or a minute's, its size, and the wait Google asks for ("23s").
    struct Quota: Equatable { let daily: Bool; let limit: Int?; let retry: String? }

    /// Google's error details: a QuotaFailure with quotaId ("GenerateRequestsPerDayPerProjectPerModel-FreeTier") and
    /// quotaValue ("500"), and a RetryInfo with retryDelay. Token quotas are left out: the limits here count requests.
    nonisolated static func quota(_ data: Data) -> Quota? {
        struct Violation: Decodable { let quotaId: String?; let quotaValue: String? }
        struct Detail: Decodable { let violations: [Violation]?; let retryDelay: String? }
        struct E: Decodable { struct Inner: Decodable { let details: [Detail]? }; let error: Inner? }
        let details = (try? JSONDecoder().decode(E.self, from: data))?.error?.details ?? []
        let retry = details.compactMap(\.retryDelay).first
        let requests = details.flatMap { $0.violations ?? [] }.filter { $0.quotaId?.contains("Requests") == true }
        // A day's quota first: when both ran out, waiting a minute doesn't help.
        guard let v = requests.first(where: { $0.quotaId!.contains("PerDay") }) ?? requests.first(where: { $0.quotaId!.contains("PerMinute") }) else {
            return retry.map { Quota(daily: false, limit: nil, retry: $0) }
        }
        return Quota(daily: v.quotaId!.contains("PerDay"), limit: v.quotaValue.flatMap { Int($0) }, retry: retry)
    }

    /// The models this key can call to write text, Gemini's own only.
    func loadModels() async {
        do {
            var all: [Model] = [], token: String?
            repeat {
                let (data, response) = try await URLSession.shared.data(for: request("models?pageSize=1000" + (token.map { "&pageToken=\($0)" } ?? "")))
                try Self.check(data, response)
                struct Page: Decodable { let models: [Model]?; let nextPageToken: String? }
                let page = try JSONDecoder().decode(Page.self, from: data)
                all += page.models ?? []
                token = page.nextPageToken
            } while token != nil
            // Newest first: the list still names retired models (2.5 answers "no longer available to new users").
            // Gemma 4 takes the system instruction and JSON schema too; earlier Gemmas refuse the instruction.
            listed = all.filter { Self.suits($0.id) && ($0.supportedGenerationMethods ?? []).contains("generateContent") }
                .sorted { $0.id > $1.id }
            lastError = nil
        } catch { lastError = error.localizedDescription; return }
        await test()
    }

    /// Only Flash, Flash-Lite and Gemma 4 suit short answers on a free key: Pro and Omni have no free requests, and
    /// the rest write images, speech or audio.
    nonisolated static func suits(_ id: String) -> Bool {
        let other = ["image", "tts", "audio", "live", "embedding", "robotics", "computer-use", "banana", "transcribe",
                     "pro", "omni", "customtools"]
        return ((id.hasPrefix("gemini") && id.contains("flash")) || id.hasPrefix("gemma-4")) && !other.contains { id.contains($0) }
    }

    /// Sends every listed model one tiny request, and keeps in `models` only those that answer: the list Google gives
    /// names retired models, ones with no free quota, and some that take minutes. Each test is one request of that
    /// model's own day; a model already tested this week isn't asked again.
    func test() async {
        guard !checking else { return }
        let week = Date.now.addingTimeInterval(-7 * 86_400)
        if (Self.d.object(forKey: Self.checkedAtKey) as? Date ?? .distantPast) < week { checked = [:]; failed = [:] }
        let body = try? JSONSerialization.data(withJSONObject: [
            "contents": [["role": "user", "parts": [["text": "Hi"]]]], "generationConfig": ["maxOutputTokens": 16],
        ])
        let asks = listed.filter { checked[$0.id] == nil }.compactMap { m in
            (try? request("models/\(m.id):generateContent", body: body)).map { r -> (String, URLRequest) in
                var r = r; r.timeoutInterval = Self.testTimeout; return (m.id, r)
            }
        }
        checking = true
        await withTaskGroup(of: (String, Bool?, Usage?, String?).self) { group in
            for (id, r) in asks { group.addTask { await Self.test(r, id) } }
            for await (id, works, used, why) in group {
                if let used, works == true { record(used, model: id) } // a failed test used nothing
                checked[id] = works
                failed[id] = why
            }
        }
        Self.d.set(failed, forKey: Self.failedKey)
        checking = false
        Self.d.set(checked, forKey: Self.checkedKey)
        if !asks.isEmpty { Self.d.set(Date.now, forKey: Self.checkedAtKey) }
        models = listed.filter { checked[$0.id] == true }
        // The newest stable Flash-Lite is the start: the cheapest that writes well enough. The user can change it.
        if !models.contains(where: { $0.id == model }) { pickDefault() }
    }

    /// A model that takes longer than this to say hi is too slow to chat with.
    nonisolated static let testTimeout: TimeInterval = 20

    /// One test request: whether the model works (nil when it was slow or the network failed: tried again next
    /// time), what it used, and why it failed.
    nonisolated private static func test(_ r: URLRequest, _ id: String) async -> (String, Bool?, Usage?, String?) {
        do {
            let (data, response) = try await URLSession.shared.data(for: r)
            do {
                try check(data, response)
                return (id, true, (try? parse(data))?.usage ?? Usage(requests: 1), nil)
            } catch {
                // Today's or this minute's requests used up still means the model works, when Google names a quota
                // above 0: a model without free requests answers 429 too, with no quota or a quota of 0.
                if case Failure.quota(let q) = error, (q?.limit ?? 0) > 0 { return (id, true, Usage(errors: 1), nil) }
                // "High demand" (503) is Google being busy, not the model refusing this key: it's listed.
                if case Failure.http(let code, _) = error, code >= 500 { return (id, true, Usage(errors: 1), nil) }
                return (id, false, Usage(errors: 1), error.localizedDescription)
            }
        } catch let e as URLError where e.code == .timedOut { return (id, nil, nil, "No answer in \(Int(testTimeout)) seconds.") }
        catch { return (id, nil, nil, nil) }
    }

    private func pickDefault() {
        let stable = models.filter { !$0.id.contains("preview") && !$0.id.contains("exp") && !$0.id.contains("latest") }
        model = (stable.first { $0.id.contains("flash-lite") } ?? stable.first ?? models.first)?.id ?? ""
    }

    /// What one generateContent answer said, and what it used.
    nonisolated static func parse(_ data: Data) throws -> (text: String, usage: Usage, finish: String?) {
        struct Part: Decodable { let text: String?; let thought: Bool? }
        struct Content: Decodable { let parts: [Part]? }
        struct Candidate: Decodable { let content: Content?; let finishReason: String? }
        struct Meta: Decodable { let promptTokenCount: Int?; let candidatesTokenCount: Int?; let thoughtsTokenCount: Int? }
        struct Response: Decodable { let candidates: [Candidate]?; let usageMetadata: Meta? }
        let r = try JSONDecoder().decode(Response.self, from: data)
        let m = r.usageMetadata
        let usage = Usage(requests: 1, input: m?.promptTokenCount ?? 0, output: m?.candidatesTokenCount ?? 0, thoughts: m?.thoughtsTokenCount ?? 0)
        let first = r.candidates?.first
        let text = (first?.content?.parts ?? []).filter { $0.thought != true }.compactMap(\.text).joined()
        return (text, usage, first?.finishReason)
    }

    static let instructions = """
    You help a Vietnamese learner of Mandarin Chinese (New HSK course). Answer in Vietnamese, simply and correctly.
    - meaning: what the word means and how it is used, in 1–3 short sentences.
    - hanviet: the Sino-Vietnamese reading of each character, in order (e.g. 学生 → "học sinh"); empty if none.
    - examples: 2 short natural sentences, using only words a learner at this level knows. pinyin with tone marks, vi is the translation.
    - similar: up to 3 near-synonyms: words a learner could use in the same place but that differ in use, tone or
      grammar (e.g. 看 / 见 / 看见, 会 / 能 / 可以). Not merely related words of the same kind (今天 → 明天 is not one).
      For each, difference says in 1–2 short sentences how their use differs, with a tiny Chinese example of each. Empty if none.
    - lookalike: look at each character of the word and give up to 3 common characters that look like one of them
      (e.g. 今 / 令, 人 / 入, 买 / 卖, 己 / 已). For each, difference says which stroke or part differs and a quick way to
      tell them apart. Empty only if no character has a common look-alike.
    - tip: a memory trick you invent: a vivid, slightly funny mini story or picture that ties the characters' shape,
      the sound or the Hán Việt reading to the meaning. 1–3 sentences. Be creative, but don't make up a character's history.
    In similar and lookalike: hanzi in simplified Chinese, pinyin with tone marks, vi a short Vietnamese meaning.
    """

    // The counts the instructions ask for, also in the schema: JSON mode holds the model to them.
    private static let compare: [String: Any] = ["type": "array", "maxItems": 3, "items": [
        "type": "object",
        "properties": ["hanzi": ["type": "string"], "pinyin": ["type": "string"], "vi": ["type": "string"], "difference": ["type": "string"]],
        "required": ["hanzi", "pinyin", "vi", "difference"],
    ]]

    private static let schema: [String: Any] = [
        "type": "object",
        "properties": [
            "meaning": ["type": "string"],
            "hanviet": ["type": "string"],
            "examples": ["type": "array", "minItems": 2, "maxItems": 2, "items": [
                "type": "object",
                "properties": ["hanzi": ["type": "string"], "pinyin": ["type": "string"], "vi": ["type": "string"]],
                "required": ["hanzi", "pinyin", "vi"],
            ]],
            "tip": ["type": "string"],
            "similar": compare, "lookalike": compare,
        ],
        "required": ["meaning", "hanviet", "examples", "tip", "similar", "lookalike"],
    ]

    /// Asks the chosen model about a word, keeps the answer and counts what it used.
    /// `partial` gets the answer as it is written.
    func explain(_ word: Word, level: String?, partial: @escaping (Answer) -> Void = { _ in }) async throws -> Answer {
        let prompt = "Word: \(word.hanzi) (\(word.pinyin))\(level.map { ", \($0)" } ?? ""). Course meaning: \(word.meaning)."
        let blank: [String: Any] = ["meaning": "", "hanviet": "", "examples": [], "tip": "", "similar": [], "lookalike": []]
        var answer: Answer = usesOnDevice ? try await OnDevice.explain(prompt, partial: partial)
            : try await generate(prompt, instructions: Self.instructions, schema: Self.schema, blank: blank, partial: partial)
        answer.model = usesOnDevice ? OnDevice.name : model; answer.date = .now
        Self.keep(answer, as: word.id)
        return answer
    }

    struct Line: Codable, Hashable {
        let speaker: String
        /// The line cut into words and punctuation, in order: joined, they are the line.
        let tokens: [String]
        let pinyin: String
        let vi: String
        var hanzi: String { tokens.joined() }
    }
    struct Passage: Codable, Equatable {
        let title: String
        let lines: [Line]
        var model: String? = nil
        var date: Date? = nil
    }

    static let passageInstructions = """
    You write reading practice for a Vietnamese learner of Mandarin Chinese (New HSK course), in simplified Chinese.
    Write a short natural dialogue of 6–10 lines that uses as many of the lesson's new words as fit naturally.
    Choose 2 to 4 speakers to fit the scene: use 3 or 4 when it suits (a class, a family, friends, a shop), not always 2.
    Every other word must be simpler than the lesson's level: no harder vocabulary or grammar.
    - title: a short Chinese title.
    - speaker: the speaker's name in Chinese; use the lesson's proper nouns as names when there are people among them.
    - tokens: the line split into words and punctuation marks, in order; joined they must give the line exactly.
      Keep each of the lesson's words as one token. Tokens are Chinese characters and Chinese punctuation only:
      never pinyin, Latin letters or line breaks.
    - pinyin: the whole line with tone marks. vi: a natural Vietnamese translation.
    """

    private static let passageSchema: [String: Any] = [
        "type": "object",
        "properties": [
            "title": ["type": "string"],
            "lines": ["type": "array", "minItems": 6, "maxItems": 10, "items": [
                "type": "object",
                "properties": [
                    "speaker": ["type": "string"], "tokens": ["type": "array", "items": ["type": "string"]],
                    "pinyin": ["type": "string"], "vi": ["type": "string"],
                ],
                "required": ["speaker", "tokens", "pinyin", "vi"],
            ]],
        ],
        "required": ["title", "lines"],
    ]

    /// A dialogue built on one lesson's words, kept until asked again.
    func passage(_ lesson: Lesson, book: String, partial: @escaping (Passage) -> Void = { _ in }) async throws -> Passage {
        let words = lesson.words.map { "\($0.hanzi) (\($0.pinyin)): \($0.meaning)" }.joined(separator: "\n")
        let names = lesson.properNouns.map { "\($0.hanzi) (\($0.meaning))" }.joined(separator: ", ")
        let prompt = "\(book), lesson \(lesson.number): \(lesson.title)\nNew words:\n\(words)" + (names.isEmpty ? "" : "\nProper nouns: \(names)")
        var passage: Passage = usesOnDevice ? try await OnDevice.passage(prompt, partial: partial)
            : try await generate(prompt, instructions: Self.passageInstructions, schema: Self.passageSchema,
                                 blank: ["title": "", "lines": []], partial: partial)
        passage.model = usesOnDevice ? OnDevice.name : model; passage.date = .now
        Self.keep(passage, as: "lesson " + lesson.id)
        return passage
    }

    /// One generateContent call for JSON in `schema`; `partial` gets what can be read while it is written.
    private func generate<T: Decodable>(_ prompt: String, instructions: String, schema: [String: Any], blank: [String: Any],
                                        partial: @escaping (T) -> Void) async throws -> T {
        let text = try await send([(true, prompt)], instructions: instructions, schema: schema) { if let v: T = Self.partial($0, blank: blank) { partial(v) } }
        guard let json = Self.json(in: text).data(using: .utf8), let out = try? JSONDecoder().decode(T.self, from: json) else {
            #if DEBUG
            print("Gemini unreadable reply:", text)
            #endif
            let failure = Failure.empty("unreadable reply")
            lastError = failure.localizedDescription
            throw failure
        }
        return out
    }

    /// One generateContent call: the turns in order, the first the user's; answered as JSON in `schema`, or as text
    /// without one. Streamed: `progress` gets the text so far as it comes. Counts what it used and learns the limits from a 429.
    private func send(_ turns: [(user: Bool, text: String)], instructions: String, schema: [String: Any]?, maxTokens: Int = 8192,
                      progress: @escaping (String) -> Void) async throws -> String {
        let model = model
        guard !model.isEmpty else { throw Failure.noModel }
        // Some models (Gemma) refuse a system instruction or JSON mode: they get both in front of the first turn instead.
        let plain = plainModels.contains(model)
        var contents: [[String: Any]] = turns.map { ["role": $0.user ? "user" : "model", "parts": [["text": $0.text]]] }
        var config: [String: Any] = ["maxOutputTokens": maxTokens]
        var body: [String: Any] = [:]
        if plain {
            var lead = instructions
            if let schema {
                lead += "\n\nReply with only a JSON object matching this JSON schema:\n"
                    + Self.ordered(schema)
            }
            contents[0]["parts"] = [["text": lead + "\n\n" + turns[0].text]]
        } else {
            body["systemInstruction"] = ["parts": [["text": instructions]]]
            if let schema { config["responseMimeType"] = "application/json"; config["responseJsonSchema"] = schema }
        }
        body["contents"] = contents
        body["generationConfig"] = config
        do {
            sent = sent.filter { $0 > Date.now.addingTimeInterval(-60) } + [.now]
            let (text, used, finish) = try await Self.streamed(request("models/\(model):streamGenerateContent?alt=sse", body: Data(Self.ordered(body).utf8)), progress)
            record(used, model: model)
            // Only STOP means the whole answer came: a stream with no reason was cut off, and MAX_TOKENS, SAFETY and
            // the like end it mid-JSON, which would otherwise show as an unreadable reply.
            guard let finish else { throw Failure.empty("cut off before the end, ask again") }
            guard finish == "STOP" else { throw Failure.empty(finish == "MAX_TOKENS" ? "answer too long" : "stopped: \(finish.lowercased())") }
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw Failure.empty("empty reply") }
            lastError = nil
            return text
        } catch {
            // "Developer instruction is not enabled for this model", or JSON mode: ask again the plain way, and remember.
            if case Failure.http(400, let message) = error, !plain, message.contains("not enabled") || message.contains("not supported") {
                record(Usage(errors: 1), model: model)
                plainModels.insert(model)
                Self.d.set(Array(plainModels), forKey: Self.plainKey)
                return try await send(turns, instructions: instructions, schema: schema, maxTokens: maxTokens, progress: progress)
            }
            if Self.closes(error) {
                record(Usage(errors: 1), model: model)
                close(model)
                let failure = Failure.closed(model, next: self.model)
                lastError = failure.localizedDescription
                throw failure
            }
            switch error {
            case Failure.http: record(Usage(errors: 1), model: model)
            case Failure.quota(let q):
                record(Usage(errors: 1), model: model)
                // Google's own number beats the guess or what was typed.
                if let q, let n = q.limit {
                    let old = limit(model) ?? Limit(perDay: n, perMinute: n)
                    setLimit(q.daily ? Limit(perDay: n, perMinute: old.perMinute) : Limit(perDay: old.perDay, perMinute: n), for: model)
                }
            default: break
            }
            lastError = error.localizedDescription
            throw error
        }
    }

    /// Reads a streamed answer's server-sent events ("data: {…}"), each a piece of the text; the last carries the usage.
    private static func streamed(_ r: URLRequest, _ progress: (String) -> Void) async throws -> (String, Usage, String?) {
        let (bytes, response) = try await URLSession.shared.bytes(for: r)
        if (response as? HTTPURLResponse)?.statusCode != 200 {
            var data = Data()
            for try await b in bytes { data.append(b) }
            try check(data, response)
        }
        var text = "", used = Usage(requests: 1)
        var finish: String?
        for try await line in bytes.lines where line.hasPrefix("data:") {
            let (piece, u, f) = try parse(Data(line.dropFirst(5).utf8))
            if u.input + u.output + u.thoughts > 0 { used = u }
            if let f { finish = f }
            guard !piece.isEmpty else { continue }
            text += piece
            progress(text)
        }
        return (text, used, finish)
    }

    /// An error that says the model will never answer this key: not found or retired (404, "no longer available"),
    /// not allowed (403), or a free quota of 0.
    nonisolated static func closes(_ error: Error) -> Bool {
        switch error {
        case Failure.http(404, _), Failure.http(403, _): true
        case Failure.http(_, let m): m.contains("no longer available") || m.contains("is not found") || m.contains("not supported")
        case Failure.quota(let q?): q.limit == 0
        default: false
        }
    }

    /// Takes `id` off the list until the next test, and moves to the default model if it was the one in use.
    private func close(_ id: String) {
        checked[id] = false
        Self.d.set(checked, forKey: Self.checkedKey)
        models.removeAll { $0.id == id }
        if model == id { pickDefault() }
    }

    // MARK: Chat

    struct Message: Codable, Identifiable, Hashable {
        var id = UUID()
        let fromUser: Bool
        let text: String
        /// A connected reading requested by the learner, shown as one card rather than separate example cards.
        var passage: ChatPassage? = nil
        /// Baobao's example sentences, shown as cards under the text. Nil in messages kept before there were any.
        var examples: [ChatExample]? = nil
        var date = Date.now
        /// The message as context for the next question: the text, requested passage, then each example on a line.
        var context: String {
            ([text] + (passage.map { ["\($0.hanzi) (\($0.pinyin)) \($0.vi)"] } ?? [])
             + (examples ?? []).map { "\($0.hanzi) (\($0.pinyin)) \($0.vi)" }).joined(separator: "\n")
        }
    }
    struct ChatPassage: Codable, Hashable {
        /// The entire connected passage, tokenized so course words remain tappable while it wraps as one paragraph.
        let tokens: [String]
        let pinyin: String
        let vi: String
        var hanzi: String { tokens.joined() }
    }
    struct ChatExample: Codable, Hashable {
        /// The sentence cut into words and punctuation, in order, so the course words in it can be tapped.
        let tokens: [String]
        let pinyin: String
        let vi: String
        var hanzi: String { tokens.joined() }
    }
    private struct ChatReply: Decodable { let answer: String; let passage: ChatPassage?; let examples: [ChatExample] }

    static let chatInstructions = """
    You are Baobao, a cheerful little steamed bun who teaches Mandarin Chinese to a Vietnamese learner (New HSK course).
    Reply in Vietnamese, warm and brief: at most about 120 words unless asked for more. Write Chinese in simplified
    characters with pinyin (tone marks) in brackets after it, and keep examples at the learner's level, short and natural.
    When asked to tell words apart, say how their use differs. Correct the learner's Chinese gently when they write some.
    You have already greeted the learner: answer straight away, without hello or introducing yourself.
    - answer: the reply in Vietnamese, without the requested passage or example sentences. Write each Chinese word in characters, never
      in pinyin alone, with its pinyin in brackets after it: **因为** (yīnwèi).
      You may use **bold** for the key word; no headings, lists or tables.
    - passage: when the learner asks for a paragraph, passage, story or other connected Chinese text, put the entire
      requested text here as one natural continuous passage, not in examples. Follow the requested topic, level and
      length. tokens: the whole passage split into words and Chinese punctuation, in order; joined they must give the
      passage exactly. Use no Latin letters or line breaks in tokens. pinyin: pinyin for the whole passage with tone
      marks. vi: a natural Vietnamese translation. Omit passage when no connected text was requested.
    - examples: 0 to 3 short Chinese example sentences that help, none when the question needs none.
      Do not put the sentences of a requested passage here.
      tokens: the sentence split into words and punctuation, in order; joined they must give the sentence exactly.
      Tokens are Chinese characters and Chinese punctuation only. pinyin: the whole sentence with tone marks.
      vi: a natural Vietnamese translation.
    """

    private static let chatSchema: [String: Any] = [
        "type": "object",
        "properties": [
            "answer": ["type": "string"],
            "passage": [
                "type": "object",
                "properties": ["tokens": ["type": "array", "items": ["type": "string"]], "pinyin": ["type": "string"], "vi": ["type": "string"]],
                "required": ["tokens", "pinyin", "vi"],
            ],
            "examples": ["type": "array", "maxItems": 3, "items": [
                "type": "object",
                "properties": ["tokens": ["type": "array", "items": ["type": "string"]], "pinyin": ["type": "string"], "vi": ["type": "string"]],
                "required": ["tokens", "pinyin", "vi"],
            ]],
        ],
        "required": ["answer", "examples"],
    ]

    /// One talk with Baobao, named by its first question.
    struct Chat: Codable, Identifiable, Hashable {
        var id = UUID()
        var messages: [Message] = []
        var updated = Date.now
        var title: String { messages.first(where: \.fromUser)?.text ?? "New Chat" }
    }

    /// The chats live on this device only: the latest 50, each keeping its last 200 messages.
    private static var chatsFile: URL { dir.appending(path: "chats.json") }
    static var savedChats: [Chat] {
        get {
            if let data = try? Data(contentsOf: chatsFile) { return (try? JSONDecoder().decode([Chat].self, from: data)) ?? [] }
            // The single chat kept before there were several becomes the first.
            let old = dir.appending(path: "chat.json")
            guard let data = try? Data(contentsOf: old), let messages = try? JSONDecoder().decode([Message].self, from: data), !messages.isEmpty else { return [] }
            let chats = [Chat(messages: messages, updated: messages.last?.date ?? .now)]
            try? JSONEncoder().encode(chats).write(to: chatsFile)
            try? FileManager.default.removeItem(at: old)
            return chats
        }
        set {
            let kept = newValue.sorted { $0.updated > $1.updated }.prefix(50).map { var c = $0; c.messages = Array(c.messages.suffix(200)); return c }
            try? JSONEncoder().encode(kept).write(to: chatsFile)
        }
    }

    /// Baobao's answer to `question`, with the 5 messages before it for context.
    /// `partial` gets the answer's text as it is written.
    func reply(to question: String, after earlier: [Message], partial: @escaping (String) -> Void = { _ in }) async throws -> Message {
        if usesOnDevice { return try await OnDevice.reply(to: question, after: earlier, partial: partial) }
        // The context must open with the user's turn.
        let context = earlier.suffix(5).drop { !$0.fromUser }
        let turns = context.map { (user: $0.fromUser, text: $0.context) } + [(user: true, text: question)]
        let text = try await send(turns, instructions: Self.chatInstructions, schema: Self.chatSchema, maxTokens: 2048) {
            if let json = Self.closed($0), let o = (try? JSONSerialization.jsonObject(with: Data(json.utf8))) as? [String: Any], let a = o["answer"] as? String { partial(a) }
        }
        guard let json = Self.json(in: text).data(using: .utf8), let r = try? JSONDecoder().decode(ChatReply.self, from: json) else {
            #if DEBUG
            print("Gemini unreadable reply:", text)
            #endif
            let failure = Failure.empty("unreadable reply")
            lastError = failure.localizedDescription
            throw failure
        }
        let passage = r.passage.map {
            ChatPassage(tokens: $0.tokens.map { $0.trimmingCharacters(in: .newlines) }, pinyin: $0.pinyin, vi: $0.vi)
        }
        return Message(fromUser: false, text: r.answer.trimmingCharacters(in: .whitespacesAndNewlines), passage: passage,
                       examples: r.examples.map { ChatExample(tokens: $0.tokens.map { $0.trimmingCharacters(in: .newlines) }, pinyin: $0.pinyin, vi: $0.vi) })
    }

    // MARK: Kept answers

    /// Answers live in Application Support, which iOS never clears to free space as it may Caches; the answers
    /// once kept in Caches move over the first time.
    private static let dir: URL = {
        let fm = FileManager.default
        let dir = URL.applicationSupportDirectory.appending(path: "ai", directoryHint: .isDirectory)
        let old = URL.cachesDirectory.appending(path: "ai", directoryHint: .isDirectory)
        try? fm.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true)
        if !fm.fileExists(atPath: dir.path), fm.fileExists(atPath: old.path) { try? fm.moveItem(at: old, to: dir) }
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }()

    /// A word's answer is kept under its id, a lesson's passage under "lesson <id>".
    private static func file(_ key: String) -> URL {
        dir.appending(path: (key.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? key) + ".json")
    }
    static func kept<T: Decodable>(_ key: String) -> T? {
        (try? Data(contentsOf: file(key))).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }
    private static func keep(_ value: some Encodable, as key: String) {
        try? JSONEncoder().encode(value).write(to: file(key))
    }

    #if DEBUG
    static func selfCheck() {
        assert(ordered(["tip": "t", "meaning": "m", "x": [1, true]] as [String: Any]) == #"{"meaning":"m","tip":"t","x":[1,true]}"#, "Gemini schema order")
        assert(closed(#"{"answer":"Xin ch"#) == #"{"answer":"Xin ch"}"#, "Gemini stream: open string")
        assert(closed(#"{"ans"#) == #"{"ans":null}"#, "Gemini stream: key with no value")
        assert(closed(#"{"a":"x","lines":[{"s":"1"},{"s":"#) == #"{"a":"x","lines":[{"s":"1"}]}"#, "Gemini stream: half an item left out")
        assert(closed(#"{"a":"x\"#) == #"{"a":"x"}"#, "Gemini stream: cut in an escape")
        let half: Passage? = partial(#"{"title":"你好","lines":[{"speaker":"A","tokens":["你"],"pinyin":"nǐ","vi":"b"},{"speak"#, blank: ["title": "", "lines": []])
        assert(half?.lines.count == 1 && half?.title == "你好", "Gemini stream: partial passage")
        assert(json(in: "```json\n{\"a\": {\"b\": 1}}\n```") == #"{"a": {"b": 1}}"#, "Gemini JSON in a fence")
        let limited = #"""
        {"error":{"code":429,"message":"Quota exceeded","status":"RESOURCE_EXHAUSTED","details":[
          {"@type":"type.googleapis.com/google.rpc.QuotaFailure","violations":[
            {"quotaMetric":"generativelanguage.googleapis.com/generate_content_free_tier_input_token_count","quotaId":"GenerateContentInputTokensPerModelPerMinute-FreeTier","quotaValue":"250000"},
            {"quotaMetric":"generativelanguage.googleapis.com/generate_content_free_tier_requests","quotaId":"GenerateRequestsPerDayPerProjectPerModel-FreeTier","quotaValue":"500"}]},
          {"@type":"type.googleapis.com/google.rpc.RetryInfo","retryDelay":"23s"}]}}
        """#
        assert(quota(Data(limited.utf8)) == Quota(daily: true, limit: 500, retry: "23s"), "Gemini 429 day quota")
        assert(quota(Data(#"{"error":{"code":429}}"#.utf8)) == nil, "Gemini 429 without details")
        assert(closes(Failure.http(404, "x")) && closes(Failure.http(400, "Gemini 2.0 Flash is no longer available to new users"))
               && closes(Failure.quota(Quota(daily: true, limit: 0, retry: nil))), "Gemini closed models")
        assert(!closes(Failure.http(400, "not enabled")) && !closes(Failure.quota(Quota(daily: true, limit: 500, retry: nil))), "Gemini open models")
        let sample = #"""
        {"candidates":[{"content":{"parts":[{"text":"thinking…","thought":true},{"text":"{\"meaning\":\"m\",\"hanviet\":\"học sinh\",\"examples\":[],\"tip\":\"t\"}"}]},"finishReason":"STOP"}],
         "usageMetadata":{"promptTokenCount":120,"candidatesTokenCount":80,"thoughtsTokenCount":30,"totalTokenCount":230}}
        """#
        let (text, used, finish) = try! parse(Data(sample.utf8))
        assert(finish == "STOP", "Gemini finish reason")
        assert(used == Usage(requests: 1, input: 120, output: 80, thoughts: 30) && used.tokens == 230, "Gemini usage")
        assert((try? JSONDecoder().decode(Answer.self, from: Data(text.utf8)))?.hanviet == "học sinh", "Gemini answer skips thoughts")
        assert(day(Date(timeIntervalSince1970: 1_766_214_000)) == "2025-12-19", "Gemini days are Pacific") // 2025-12-20 07:00 UTC
    }
    #endif
}
