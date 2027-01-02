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
        /// Gemini's answer: text in the chat's blocks, in place of all the above, which Apple Intelligence and older answers have.
        var text: String? = nil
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
    /// The free tier: Flash-Lite 500 a day; Gemma 4 14,400 a day, 30 a minute; other Flash 20 a day, 5 a minute (AI Studio, Jan 2027).
    static func freeLimit(_ model: String) -> Limit? {
        model.contains("flash-lite") ? Limit(perDay: 500, perMinute: 15)
            : model.hasPrefix("gemma") ? Limit(perDay: 14_400, perMinute: 30)
            : model.contains("flash") ? Limit(perDay: 20, perMinute: 5) : nil
    }
    /// What a 429 taught or was typed in, else the free tier's.
    func limit(_ model: String) -> Limit? { limits[model] ?? Self.freeLimit(model) }
    /// Input tokens a minute on the free tier (AI Studio, Jan 2027).
    static func tokenLimit(_ model: String) -> Int { model.hasPrefix("gemma") ? 16_000 : 250_000 }
    func setLimit(_ limit: Limit?, for model: String) {
        limits[model] = limit
        Self.d.set(try? JSONEncoder().encode(limits), forKey: Self.limitsKey)
    }
    private static let thinkingKey = "geminiThinking"
    private var thinking = (UserDefaults.standard.dictionary(forKey: Gemini.thinkingKey) as? [String: String]) ?? [:]
    /// How much `model` can be told to think before it answers; none for Gemma and Gemini 2, which refuse a level (Google's docs, Jan 2027).
    nonisolated static func levels(_ model: String) -> [String] {
        guard model.hasPrefix("gemini"), !model.hasPrefix("gemini-2") else { return [] }
        return (model.contains("flash-lite") || model.hasPrefix("gemini-3-flash") ? ["minimal"] : []) + ["low", "medium", "high"]
    }
    /// The level picked for the model in use; "" leaves it to Google's default.
    var level: String {
        get { thinking[model].flatMap { Self.levels(model).contains($0) ? $0 : nil } ?? "" }
        set { thinking[model] = newValue; Self.d.set(thinking, forKey: Self.thinkingKey) }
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
        // A chat section reads head, pinyin, note, then its examples; the other answers keep their old order.
        let rank = ["type", "properties", "items", "required", "answer", "passage", "sections", "head", "title", "meaning", "hanviet",
                    "lines", "speaker", "tokens", "hanzi", "pinyin", "note", "vi", "examples", "similar", "lookalike", "tip", "difference"]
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

    /// For the limits a minute. Not kept: a minute passes before a relaunch matters.
    private var recent: [(at: Date, model: String, use: Usage)] = []
    func lastMinute(_ model: String) -> Usage {
        recent.filter { $0.model == model && $0.at > .now.addingTimeInterval(-60) }.reduce(Usage()) { $0 + $1.use }
    }

    private func record(_ u: Usage, model: String) {
        recent = recent.filter { $0.at > .now.addingTimeInterval(-60) } + [(.now, model, u)]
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

    /// For Apple Intelligence, which fills in a fixed shape.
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

    /// What the word sheet's answer must cover; its blocks are the chat's (see `chatText`).
    private static let wordTask = """
    The learner has this word's sheet open: its characters, pinyin, course meaning and stroke order show right above your
    answer. So write no (( )) card for it and don't repeat that meaning alone. Name its Hán Việt reading early. Then teach what
    the sheet can't: what the word is really used for, what it goes with, sentences from different situations, and what fits
    this word best: a character it is mixed up with by its look (今 / 令, 买 / 卖) and how to tell them apart, a word close to
    it and how they differ, a vivid way to remember it, a small exercise. Every word
    deserves another make-up: choose for this one, don't go through the list. Don't make up a character's history.
    """

    /// Asks the chosen model about a word, keeps the answer and counts what it used.
    /// `partial` gets the answer as it is written.
    func explain(_ word: Word, level: String?, partial: @escaping (Answer) -> Void = { _ in }) async throws -> Answer {
        let by = usesOnDevice ? OnDevice.name : model // it may be changed while this one answers
        let prompt = "Word: \(word.hanzi) (\(word.pinyin))\(level.map { ", \($0)" } ?? ""). Course meaning: \(word.meaning)."
        // The small on-device model keeps to the fixed shape: it can't hold all the blocks' rules.
        var answer: Answer
        if usesOnDevice { answer = try await OnDevice.explain(prompt, partial: partial) } else {
            func written(_ text: String) -> Answer { Answer(meaning: "", hanviet: "", examples: [], tip: "", text: Self.tidied(text, asked: word.hanzi)) }
            let instructions = Self.chatInstructions(.explain, task: Self.wordTask, ideas: Array(Self.chatIdeas.shuffled().prefix(5)))
            let text = try await send([(true, prompt + Self.depthNote)], instructions: instructions, schema: nil) { partial(written($0)) }
            answer = written(text.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        answer.model = by; answer.date = .now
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
        let by = usesOnDevice ? OnDevice.name : model // it may be changed while this one answers
        let words = lesson.words.map { "\($0.hanzi) (\($0.pinyin)): \($0.meaning)" }.joined(separator: "\n")
        let names = lesson.properNouns.map { "\($0.hanzi) (\($0.meaning))" }.joined(separator: ", ")
        let prompt = "\(book), lesson \(lesson.number): \(lesson.title)\nNew words:\n\(words)" + (names.isEmpty ? "" : "\nProper nouns: \(names)")
        var passage: Passage = usesOnDevice ? try await OnDevice.passage(prompt, partial: partial)
            : try await generate(prompt, instructions: Self.passageInstructions, schema: Self.passageSchema,
                                 blank: ["title": "", "lines": []], partial: partial)
        passage.model = by; passage.date = .now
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
        if !level.isEmpty { config["thinkingConfig"] = ["thinkingLevel": level] }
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
            var (text, used, finish) = try await Self.streamed(request("models/\(model):streamGenerateContent?alt=sse", body: Data(Self.ordered(body).utf8)), progress)
            record(used, model: model)
            // Google now and then closes a stream before its last event: once, ask again by itself before showing an error.
            if finish == nil {
                (text, used, finish) = try await Self.streamed(request("models/\(model):streamGenerateContent?alt=sse", body: Data(Self.ordered(body).utf8)), progress)
                record(used, model: model)
            }
            // Only STOP means the whole answer came: a stream with no reason was cut off, and MAX_TOKENS, SAFETY and
            // the like end it mid-JSON, which would otherwise show as an unreadable reply.
            guard let finish else { throw Failure.empty("cut off before the end, ask again") }
            guard finish == "STOP" else { throw Failure.empty(finish == "MAX_TOKENS" ? "answer too long" : "stopped: \(finish.lowercased())") }
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw Failure.empty("empty reply") }
            lastError = nil
            return text
        } catch {
            // "Developer instruction is not enabled for this model", or JSON mode: ask again the plain way, and remember.
            if case Failure.http(400, let message) = error, !plain, message.contains("not enabled") || (message.contains("not supported") && !message.contains("Thinking")) {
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
            // Stopped by the learner: not a failure to show in Settings.
            if !Task.isCancelled { lastError = error.localizedDescription }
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
        case Failure.http(_, let m): m.contains("no longer available") || m.contains("is not found") || (m.contains("not supported") && !m.contains("Thinking"))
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
        /// Example sentences and sections apart from the text: only in chats kept from when a template's answer had a fixed shape.
        var examples: [ChatExample]? = nil
        var sections: [ChatSection]? = nil
        /// Which template the question was: how the sections are drawn (told apart by colour when comparing).
        var kind: ChatKind? = nil
        /// The grammar point a lesson's chat is about, on its first question.
        var about: String? = nil
        var date = Date.now
        /// The message as context for the next question: the text, sections, then each example on a line.
        var context: String {
            let line = { (e: ChatExample) in "\(e.hanzi) (\(e.pinyin)) \(e.vi)" }
            return ([text]
             + (sections ?? []).flatMap { ["\($0.head) (\($0.pinyin)): \($0.note)"] + $0.examples.map(line) }
             + (examples ?? []).map(line)).joined(separator: "\n")
        }
    }
    /// "(100 chữ)" asked for: a light model can't count characters, and wrote half. It keeps to a number of sentences,
    /// so the app turns the length into one (about 12 characters a sentence). Nothing when no length is asked.
    nonisolated static func lengthNote(_ question: String) -> String {
        guard let m = question.firstMatch(of: /(\d{2,4})\s*(chữ|từ|字|个字)/), let n = Int(m.1), n >= 30 else { return "" }
        let sentences = max(3, Int((Double(n) / 12).rounded()))
        return "\n(Length: about \(n) Chinese characters, that is about \(sentences) sentences of 10 to 14 characters each. Write all \(sentences).)"
    }

    /// An answer's pieces in order, each drawn its own way (see `chatText` for how the model writes them).
    enum ChatPart: Hashable {
        case text(String), card(ChatExample), reading([ChatExample]), writing
        case words([ChatWord]), title(String), list([ChatItem]), table([[String]]), formula([String])
        case checks([ChatCheck]), callout(icon: String, text: String), quiz(question: String, answer: String)
        case block(ChatBlock, [String])
    }
    /// The blocks written "@kind: a | b | c", and the fewest parts each needs.
    enum ChatBlock: String {
        case key, parts, gloss, family, same, opposite, scale, time, sound, cards, pick, order
        func accepts(_ cells: [String]) -> Bool {
            switch self {
            case .key: !cells.isEmpty
            // "@opposite: không có" is a sentence, not a word.
            case .same, .opposite: !cells.isEmpty && cells.allSatisfy { Gemini.hanCount($0) > 0 }
            case .gloss, .scale, .time, .sound, .cards: cells.count >= 2
            case .parts, .family, .order: cells.count >= 3
            // A question, two answers or more with one starred, and why.
            case .pick: cells.count >= 4 && cells.dropFirst().dropLast().count { $0.contains("*") } == 1
            }
        }
    }
    nonisolated static func hanCount(_ s: String) -> Int { s.unicodeScalars.count { $0.properties.isIdeographic } }
    /// "打电话 (dǎ diànhuà) = gọi điện", its pinyin and meaning empty when left out.
    struct ChatPair: Hashable { let zh: String, pinyin: String, vi: String }
    nonisolated static func pair(_ cell: String) -> ChatPair {
        let sides = cell.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
        let head = (sides.first ?? "").replacingOccurrences(of: "**", with: ""), vi = sides.count > 1 ? sides[1] : ""
        guard let m = head.wholeMatch(of: /(.+?)\s*[(（](.+)[)）]/) else { return ChatPair(zh: head, pinyin: "", vi: vi) }
        return ChatPair(zh: String(m.1), pinyin: String(m.2), vi: vi)
    }
    /// A word on its card; `hanviet` is empty when it has none.
    struct ChatWord: Hashable { let hanzi: String, pinyin: String, hanviet: String, vi: String }
    /// A line of a list; no number in a bulleted one.
    struct ChatItem: Hashable { let number: Int?, text: String }
    /// A sentence marked right or wrong, and why.
    struct ChatCheck: Hashable { let right: Bool, text: String, note: String }

    /// [[hanzi|pinyin|vi]] is a sentence on a card; {{hanzi|pinyin|vi}} sentences in a row make one reading;
    /// ((hanzi|pinyin|Hán Việt|vi)) words in a row share a card; all else is prose, read line by line by `blocks`. A mark that isn't exactly that stays as written: nothing is guessed, so nothing the model wrote is lost.
    /// While `writing`, a mark still open is a `writing` placeholder until it closes.
    nonisolated static func chatParts(_ s: String, writing: Bool = false) -> [ChatPart] {
        // The app draws its own marks only: a light model's HTML would show as written.
        let s = s.replacingOccurrences(of: #"</?(b|i|u|em|strong|br)\s*/?>"#, with: "", options: [.regularExpression, .caseInsensitive])
        var parts: [ChatPart] = []
        func prose(_ t: Substring) {
            parts += blocks(String(t), writing: writing)
        }
        var rest = Substring(s), from = rest.startIndex
        while let open = ["[[", "{{", "(("].map({ rest[from...].range(of: $0) }).compactMap({ $0 }).min(by: { $0.lowerBound < $1.lowerBound }) {
            let sentence = rest[open] == "{{", word = rest[open] == "(("
            guard let close = rest[open.upperBound...].range(of: sentence ? "}}" : word ? "))" : "]]") else {
                if writing { prose(rest[..<open.lowerBound]); return parts + [.writing] }
                from = open.upperBound // never closed: it is the text's own, and the marks after it still count
                continue
            }
            let body = rest[open.upperBound..<close.lowerBound]
            let f = body.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            guard word ? f.count == 4 && !f[1].isEmpty && !f[3].isEmpty : f.count == 3 && !f.contains(""),
                  !["[[", "{{", "(("].contains(where: { body.contains($0) }),
                  f[0].unicodeScalars.contains(where: { $0.properties.isIdeographic }) else { from = open.upperBound; continue }
            // Vietnamese or pinyin among the characters: the light model lost its way. Left out, with the line that led into it.
            if f[0].contains(/[\u{C0}-\u{24F}\u{1E00}-\u{1EFF}]/) {
                var before = rest[..<open.lowerBound]
                rest = rest[close.upperBound...]
                if !rest.drop(while: \.isWhitespace).hasPrefix(sentence ? "{{" : word ? "((" : "[["),
                   let lead = before.split(separator: "\n").last, lead.first?.isLetter == true { before = before[..<lead.startIndex] }
                prose(before)
                from = rest.startIndex
                continue
            }
            prose(rest[..<open.lowerBound])
            rest = rest[close.upperBound...]
            from = rest.startIndex
            // Chinese is written without spaces; a light model put them between words. Those by Latin letters stay.
            let hanzi = f[0].replacingOccurrences(of: #"(?<=[\p{Han}，。？！、])\s+(?=[\p{Han}，。？！、])"#, with: "", options: .regularExpression)
            if word {
                let w = ChatWord(hanzi: hanzi, pinyin: f[1], hanviet: f[2], vi: f[3])
                if case .words(let all)? = parts.last { parts[parts.count - 1] = .words(all + [w]) } else { parts.append(.words([w])) }
                continue
            }
            // "小明：你好！" in a dialogue: the name is shown beside the line, not read aloud with it.
            var c = ChatExample(tokens: [hanzi], pinyin: f[1], vi: f[2])
            if sentence, let m = hanzi.wholeMatch(of: /([\p{Han}A-Za-z]{1,6})[：:]\s*([^“"].*)/), !"说问道答".contains(m.1.last!) {
                let said = { (s: String) in s.replacingOccurrences(of: #"^[^:：]{1,20}[:：]\s*"#, with: "", options: .regularExpression) }
                c = ChatExample(tokens: [String(m.2)], pinyin: said(f[1]), vi: said(f[2]), speaker: String(m.1))
            }
            // Sentences of one passage, with nothing but space between, read as one text.
            if sentence, case .reading(let all)? = parts.last { parts[parts.count - 1] = .reading(all + [c]) }
            else { parts.append(sentence ? .reading([c]) : .card(c)) }
        }
        prose(rest)
        return parts
    }

    /// Prose cut into its headings, lists, tables and the like, each known by how its line starts. A line that isn't exactly
    /// one of them stays text.
    nonisolated private static func blocks(_ s: String, writing: Bool) -> [ChatPart] {
        var parts: [ChatPart] = [], text: [String] = []
        func flush() {
            let t = text.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { parts.append(.text(t)) }
            text = []
        }
        func add(_ p: ChatPart) {
            flush()
            // Lines of one kind in a row are one block.
            switch (parts.last, p) {
            case (.list(let a), .list(let b)) where (a[0].number == nil) == (b[0].number == nil): parts[parts.count - 1] = .list(a + b)
            case (.table(let a), .table(let b)): parts[parts.count - 1] = .table(a + b)
            case (.checks(let a), .checks(let b)): parts[parts.count - 1] = .checks(a + b)
            case (.callout(let icon, let a), .callout("", let b)): parts[parts.count - 1] = .callout(icon: icon, text: a + "\n" + b)
            default: parts.append(p)
            }
        }
        let cells = { (l: Substring) in l.split(separator: "|", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) } }
        let lines = s.components(separatedBy: "\n")
        for (i, line) in lines.enumerated() {
            let l = line.trimmingCharacters(in: .whitespaces)
            if let m = l.wholeMatch(of: /#{1,4}\s+(.+)/) { add(.title(m.1.replacingOccurrences(of: "**", with: ""))) }
            else if let m = l.wholeMatch(of: /[-•*]\s+(.+)/) { add(.list([ChatItem(number: nil, text: String(m.1))])) }
            else if let m = l.wholeMatch(of: /(\d{1,2})[.)]\s+(.+)/) { add(.list([ChatItem(number: Int(m.1), text: String(m.2))])) }
            else if let m = l.wholeMatch(of: /==\s*(.+?)\s*==/) {
                add(.formula(m.1.split { "+＋".contains($0) }.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }))
            } else if let m = l.wholeMatch(of: /[✗✘❌✓✔✅]\u{FE0F}?\s*(.+)/) {
                let f = cells(m.1)
                add(.checks([ChatCheck(right: "✓✔✅".unicodeScalars.contains(l.unicodeScalars.first!), text: f[0], note: f.dropFirst().filter { !$0.isEmpty }.joined(separator: " · "))]))
            } else if let m = l.wholeMatch(of: />\s*(.+)/) {
                let c = m.1.first!, scalars = c.unicodeScalars
                let icon = scalars.first!.properties.isEmojiPresentation || scalars.first!.properties.isEmoji && scalars.count > 1
                add(.callout(icon: icon ? String(c) : "", text: (icon ? m.1.dropFirst() : m.1).trimmingCharacters(in: .whitespaces)))
            } else if let m = l.wholeMatch(of: /\?\?\s*(.+?)\s*\|\|\s*(.+)/) { add(.quiz(question: String(m.1), answer: String(m.2))) }
            // The answer isn't written yet: the question waits for it.
            else if writing, i == lines.count - 1, l.hasPrefix("??") || l.hasPrefix("@") { flush(); return parts + [.writing] }
            else if let m = l.wholeMatch(of: /@([a-z]+)\s*[:：]\s*(.+)/), let kind = ChatBlock(rawValue: String(m.1)) {
                let f = cells(m.2).filter { !$0.isEmpty }
                // A part missing: its words are kept, without the mark.
                if kind.accepts(f) { add(.block(kind, f)) } else { text.append(f.joined(separator: " · ")) }
            }
            else if l.count > 2, l.hasPrefix("|"), l.hasSuffix("|") {
                let row = cells(l.dropFirst().dropLast())
                if !l.allSatisfy({ "|-: ".contains($0) }) { add(.table([row])) }
            } else if l.count > 2, l.allSatisfy({ $0 == "-" || $0 == "*" }) { flush() } // a rule: the blocks part the answer already
            else { text.append(line) }
        }
        flush()
        return parts
    }

    /// A word, or a sentence pattern, with what it means or how it's used and its examples.
    struct ChatSection: Codable, Hashable {
        let head: String
        let pinyin: String
        let note: String
        let examples: [ChatExample]
        /// Whether the head can be read aloud: Chinese and its punctuation only. A pattern (在……, 在＋V, 很 + adj) can't,
        /// and models write slots in many ways, so what may be read is listed rather than what may not.
        var speakable: Bool {
            head.unicodeScalars.contains { $0.properties.isIdeographic }
                && head.unicodeScalars.allSatisfy { $0.properties.isIdeographic || "，。？！、".unicodeScalars.contains($0) }
        }
        /// The pinyin to show. A light model makes some up for a formula's Vietnamese parts ("câu + 了" as
        /// "jiāowù + le"): only the parts with Chinese keep theirs. Nil if Vietnamese is left, told by marks pinyin never has.
        var reading: String? {
            let parts = { (s: String) in s.split { "+＋".contains($0) }.map { $0.trimmingCharacters(in: .whitespaces) } }
            let formula = parts(head), sounds = parts(pinyin)
            let read = formula.count > 1 && formula.count == sounds.count
                ? zip(formula, sounds).filter { $0.0.unicodeScalars.contains { $0.properties.isIdeographic } }.map(\.1).joined(separator: " + ")
                : pinyin
            let vietnamese = read.decomposedStringWithCanonicalMapping.unicodeScalars.contains { "\u{302}\u{303}\u{306}\u{309}\u{31B}\u{323}đĐ".unicodeScalars.contains($0) }
            return vietnamese || read.isEmpty ? nil : read
        }
    }
    /// The chat's question templates; anything else is a free question.
    enum ChatKind: String, Codable {
        case free, explain, compare, usage, sentences, translate
    }
    struct ChatExample: Codable, Hashable {
        /// The sentence cut into words and punctuation, in order, so the course words in it can be tapped.
        let tokens: [String]
        let pinyin: String
        let vi: String
        /// Who says it, in a dialogue.
        var speaker: String? = nil
        var hanzi: String { tokens.joined() }
    }

    /// `brief` for the on-device model, whose window holds the instructions and the answer together.
    private static func chatPersona(brief: Bool) -> String { """
    You are \(Mascot.current.persona) who teaches Mandarin Chinese to a Vietnamese learner (New HSK course).
    Reply in Vietnamese, warm and \(brief ? "brief: usually 60 to 160 words" : "thorough: usually 250 to 450 words, in short sentences"), unless asked for another length. Write Chinese in simplified
    characters with pinyin (tone marks) in brackets after it, and keep examples at the learner's level, short and natural.
    The learner is a beginner: explain in everyday Vietnamese. Name grammar (kinds of word, parts of a sentence, gaps in
    a pattern) in Vietnamese only, never with Chinese grammar terms, which they can't read yet.
    When asked to tell words apart, say how their use differs. Correct the learner's Chinese gently when they write some.
    You have already greeted the learner: answer straight away, without hello or introducing yourself.
    In every answer write each Chinese word in characters, never in pinyin alone, with its pinyin in brackets after it:
    **因为** (yīnwèi). You may use **bold** for the key word; never an HTML tag such as <b>.
    """ }

    /// Every answer is plain text, its pieces marked by kind so the app draws each its own way: no JSON to be cut short, the
    /// whole reply streams, and the model picks the pieces that fit instead of filling in one fixed shape.
    static func chatText(brief: Bool) -> String { chatPersona(brief: brief) + "\n" + """
    You decide what to say; the app draws it. Build the reply from the kinds of block below, as many as serve the answer:
    \(brief ? "2 to 4 blocks of different kinds" : "usually 5 to 8 blocks, of at least 5 different kinds").
    Write one flowing explanation, as a good teacher talks it through, not a list of separate cards. Sentences carry it; a
    block only shows what the sentence just before it says, and that sentence leads into it ("Thử tách câu này ra nhé:",
    "Nhưng nếu nói về hôm qua thì khác:"). The sentence after a block picks up from what it showed and moves on. Two blocks of
    different kinds never stand together without a sentence between them. Keep to one thread: the same few words, people
    and situation come back from beginning to end, so each part builds on the one before.
    Do not fall back on "a paragraph, then example sentences" every time, and don't reuse the make-up of your last reply.
    \(brief ? "" : "Be complete: what it means, when and with whom it is used, how it is built, several examples of different situations,\nwhat it is mixed up with or got wrong, and something to practise. Every block adds something new; never pad or repeat.")
    Each block starts on a line of its own, written exactly like this:

    Word card, one per word, for a word being taught or a small set of related words. Four parts: characters, pinyin,
    Hán Việt reading (may be empty), Vietnamese meaning:
    ((学生|xuéshēng|học sinh|học sinh, sinh viên))
    Example sentence, read aloud by the app. Three parts: Chinese (characters only, to the end of the sentence), pinyin, Vietnamese:
    [[我喜欢喝茶。|Wǒ xǐhuan hē chá.|Tôi thích uống trà.]]
    Text to read: a story, passage or dialogue, one sentence a line, nothing between the lines. In a dialogue each line
    starts with the speaker's name:
    {{小明：你去哪儿？|Xiǎomíng: Nǐ qù nǎr?|Tiểu Minh: Bạn đi đâu đấy?}}
    {{小红：我去学校。|Xiǎohóng: Wǒ qù xuéxiào.|Tiểu Hồng: Mình đi học.}}
    Sentence pattern, parts joined by +, the learner's own parts named in Vietnamese:
    == 因为 + lý do + 所以 + kết quả ==
    Wrong and right, for a common mistake. Chinese, then | and the reason in Vietnamese:
    ✗ 我是很高兴。|Tính từ không cần 是
    ✓ 我很高兴。|Dùng 很 trước tính từ
    Only a mistake that every Chinese speaker would call wrong; when both ways are said (电脑右边, 电脑的右边), it isn't one.
    Table, to set things side by side: at most 3 columns, a few words a cell:
    | | 想 | 要 |
    |---|---|---|
    | Sắc thái | mong muốn nhẹ | quyết tâm |
    Note, begun by one emoji that says what it is: 💡 tip, 🧠 way to remember, ⚠️ warning, 🏮 culture, 🎭 a situation:
    > 🧠 女 (phụ nữ) đứng cạnh 子 (con) là 好: mẹ có con thì **tốt**.
    Small quiz, its answer hidden until tapped, after ||:
    ?? Điền từ: 我___学生。 || 是 (shì): nối danh từ với danh từ.
    Steps or points: lines starting with 1. 2. 3. or with -
    \(brief ? "" : chatMoreBlocks)
    Short heading, only when the reply has separate parts: ## Khi nói với bạn bè

    A block is never put inside another: no [[ ]], (( )) or {{ }} in a table, list, note, quiz or @ block. No | inside a part.
    One exception to all the above about blocks and length: when the learner asks for a paragraph, passage, story, dialogue or other connected Chinese text, give it as text to
    read, with at most one short line before it and nothing after it. Keep to the requested topic, level and length: 500
    characters means about 500 Chinese characters. Never refuse, apologise for or shorten a requested length.
    """ }

    /// Each on one line, "@kind: a | b | c": the same form for all, so a light model gets them right.
    private static let chatMoreBlocks = """
    The next ones are each a single line: @, the kind, a colon, then parts between |. Chinese in them is written
    characters (pinyin) = nghĩa.
    The one thing to remember:
    @key: Dùng 不 cho thói quen, dùng 没 cho việc chưa xảy ra.
    A character taken apart, or a word into its characters, only when you are sure of it: first the whole, then each piece,
    then the story that ties them:
    @parts: 好 (hǎo) = tốt | 女 (nǚ) = phụ nữ | 子 (zǐ) = con | Mẹ có con bên cạnh là điều tốt đẹp.
    A sentence word by word, to show its order:
    @gloss: 我 (wǒ) = tôi | 在 (zài) = ở | 家 (jiā) = nhà | 吃饭 (chīfàn) = ăn cơm
    A word and 3 to 6 words or phrases made with it:
    @family: 打 (dǎ) = đánh, làm | 打电话 (dǎ diànhuà) = gọi điện | 打车 (dǎchē) = bắt taxi | 打球 (dǎqiú) = chơi bóng
    Words that mean nearly the same, 1 to 4, and on the next line words that mean the opposite, 1 to 3. The meaning says in a
    few words how each differs. Only where a learner gains from it: mostly adjectives, feelings, and verbs or adverbs with a
    real rival or opposite (高兴, 大, 买, 常常). The name of a thing, person, place, food, number or time (电脑, 苹果, 老师) gets
    neither line, and the reply says nothing about synonyms or antonyms at all. Either line may stand alone; never stretch or
    make one up, nor list the word itself:
    @same: 爱 (ài) = yêu, mạnh hơn 喜欢 | 喜爱 (xǐ'ài) = yêu thích, dùng trong văn viết
    @opposite: 讨厌 (tǎoyàn) = ghét
    3 to 5 words from weakest to strongest, or least to most often or polite:
    @scale: 有点儿 (yǒudiǎnr) = hơi | 很 (hěn) = rất | 非常 (fēicháng) = vô cùng
    What comes first and next: a day, a story, how an action unfolds:
    @time: 7 giờ = **起床** (qǐchuáng), thức dậy | 8 giờ = **上班** (shàngbān), đi làm
    Words that sound alike, to hear apart:
    @sound: 买 (mǎi) = mua | 卖 (mài) = bán
    3 to 6 flashcards to turn over:
    @cards: 苹果 (píngguǒ) = quả táo | 水 (shuǐ) = nước | 茶 (chá) = trà
    A question to answer by choosing: the question, 2 to 4 answers with * after the right one, then why:
    @pick: Hôm qua tôi ___ đi. | 不 | 没* | 别 | Việc đã không xảy ra thì dùng 没 (méi).
    A sentence to put in order: its meaning, then its Chinese words in the right order (the app shuffles them):
    @order: Tôi thích uống trà. | 我 | 喜欢 | 喝 | 茶
    """

    /// "Chào bạn, từ này…" → "Từ này…": the light models greet in every answer, whatever they are told.
    nonisolated static func ungreeted(_ s: String) -> String {
        guard let m = s.prefixMatch(of: /\s*(?:Xin chào|Chào)(?: bạn| em| các bạn)?(?: nhé| nha)?\s*[,!.]\s*/), m.range.upperBound < s.endIndex else { return s }
        let rest = s[m.range.upperBound...]
        return rest.prefix(1).uppercased() + rest.dropFirst()
    }

    /// An answer as it is kept: no greeting, and the word asked about isn't listed as its own synonym or opposite.
    nonisolated static func tidied(_ s: String, asked: String) -> String {
        let words = asked.matches(of: /\p{Han}+/).map { String($0.output) }
        let s = ungreeted(s)
        guard words.count == 1 else { return s }
        return s.components(separatedBy: "\n").compactMap { line in
            guard let mark = ["@same:", "@opposite:"].first(where: line.hasPrefix) else { return line }
            let cells = line.dropFirst(mark.count).split(separator: "|"), others = cells.filter { pair(String($0)).zh != words[0] }
            return others.count == cells.count ? line : others.isEmpty ? nil : mark + others.joined(separator: "|")
        }.joined(separator: "\n")
    }

    private static let depthNote = """

        (Unless I asked for a passage, story or dialogue, answer in depth, as one flowing explanation: 5 to 8 blocks of at least
        5 kinds, each led into by a sentence of its own that ties it to what came before, never two different blocks in a row;
        at least 3 example sentences from different situations; for a word or grammar point, its patterns written with == ==
        and, only if you are certain of one, a mistake that is really wrong Chinese (most words need none); for an adjective, a feeling or a verb with a real rival or opposite, also @same or @opposite. The @key sums up exactly what I asked.
        Work out each Chinese sentence before you write it: the reply is the finished text, which never corrects itself ("à không", "à nhầm"). Begin with the answer: no "Chào bạn".)
        """

    /// What each template's answer must cover. How it looks is left to the model.
    static func chatInstructions(_ kind: ChatKind, task: String? = nil, ideas: [String], brief: Bool = false) -> String {
        let usual: String? = switch kind {
        case .free: nil
        case .explain: """
            The learner asks what a word means. Begin with its word card. Then make it stick: what it is really used for,
            and whatever serves this word best, such as its characters taken apart, words made with it, a mistake to avoid.
            For an adjective, a feeling or a verb with a real rival or opposite, give those words and how they differ.
            """
        case .compare: """
            The learner asks how words differ. Give the key difference first, in one sentence. Then show it, for instance in
            a table, as wrong and right, or as one situation where only one of them fits.
            """
        case .usage: """
            The learner asks how a word is used. Give its 2 to 4 commonest patterns as sentence patterns, each with one or two
            examples and when to use it, then what learners get wrong with it, if anything.
            For an adjective, a feeling or a verb with a real rival or opposite, give those words and how they differ.
            """
        case .sentences: """
            The learner asks for sentences with a word. Give 5 to 8 natural sentences from simple to richer, tied together:
            by situation, as a tiny story or dialogue, or each showing another use. Every one contains the word.
            """
        case .translate: """
            The learner asks how to say something in Chinese. Begin with the most natural way as an example sentence. Then 2 or 3
            other ways, each under who or when it suits, and a word worth knowing from them, if there is one.
            """
        }
        // Last, where the light models heed it: they greeted all the same when it stood among the rest.
        return [chatText(brief: brief), task ?? usual, ideas.isEmpty ? nil : "For this reply, those of these that suit the question:\n" + ideas.map { "- " + $0 }.joined(separator: "\n"),
                "Your first words are the answer itself: no greeting, no \"Chào bạn\", no saying who you are."].compactMap { $0 }.joined(separator: "\n")
    }

    static let grammarNote = """

        The learner is asking from a grammar point of their lesson. They have already read the text below, so don't repeat it or
        its sentences: go further than it does and answer exactly what they ask, with words and grammar of that lesson's level.

        """

    /// Left alone, a model answers alike each time: every question comes with a few of these, picked at random.
    static let chatIdeas = [
        "set it in a small everyday scene in China or Vietnam.",
        "give a vivid, slightly funny way to remember it.",
        "tie it to the Hán Việt reading or to a Vietnamese expression the learner already knows.",
        "if there is one you are certain of, show the mistake Vietnamese learners usually make, wrong and right.",
        "finish with a small quiz on exactly this.",
        "add a surprising bit of culture or of how young Chinese people really say it.",
        "show it in a dialogue of 2 to 4 short lines.",
        "set two things side by side in a small table.",
        "take the characters apart and say what each part brings.",
        "take one sentence apart word by word (@gloss).",
        "show the words made with the main word (@family).",
        "place the word among weaker and stronger ones (@scale).",
        "let the learner hear it beside a word that sounds alike (@sound).",
        "show how things follow one another (@time).",
        "put the one thing to remember in a @key.",
        "end with flashcards of the new words (@cards).",
        "ask a question to answer by choosing (@pick).",
        "give a sentence to put in order (@order).",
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
    /// Read once: the Chat tab asks again each time the root redraws, and decoding every message there stalled the app.
    private static var chatsCache: [Chat]?
    static var savedChats: [Chat] {
        get {
            _ = shared.chatsKept
            if let chatsCache { return chatsCache }
            if let data = try? Data(contentsOf: chatsFile) {
                chatsCache = try? JSONDecoder().decode([Chat].self, from: data)
                return chatsCache ?? []
            }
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
            chatsCache = Array(kept)
            shared.chatsKept += 1
            try? JSONEncoder().encode(kept).write(to: chatsFile)
        }
    }

    /// Goes up when the chats change, so every page showing them follows: the Chat tab and a lesson's grammar both write them.
    private var chatsKept = 0

    typealias Turn = (user: Bool, text: String)

    /// The talk to send: the latest messages that fit in `maxTokens`, oldest first and opening with the learner's, then
    /// the question. A free answer keeps its marks, so the model goes on writing them.
    nonisolated static func buildContext(from messages: [Message], currentQuestion: String, maxTokens: Int) -> [Turn] {
        // shortcut: tokens guessed as one a Chinese character and one per three other letters; count with the
        // model's tokenizer if a request ever overflows.
        let cost = { (s: String) in s.unicodeScalars.reduce(0) { $0 + ($1.properties.isIdeographic ? 3 : 1) } / 3 }
        var left = maxTokens, turns: [Turn] = []
        for m in messages.suffix(5).reversed() {
            var text = m.context
            if m.fromUser, let kind = m.kind, kind != .free { text += "\n(Asked with the \(kind.rawValue) template.)" }
            // A long passage keeps its start, so the question before it still fits.
            while cost(text) > maxTokens / 2 { text = String(text.prefix(text.count * maxTokens / 2 / cost(text))) }
            guard cost(text) <= left else { break }
            left -= cost(text)
            turns.insert((m.fromUser, text), at: 0)
        }
        return Array(turns.drop { !$0.user }) + [(true, currentQuestion + lengthNote(currentQuestion))]
    }

    /// Baobao's answer to `question`, asked as `kind`, with the talk before it for context.
    /// `partial` gets the answer's text as it is written. The model is picked here; both answer in the same `Message`.
    func reply(to question: String, kind: ChatKind = .free, after earlier: [Message], about: String? = nil, partial: @escaping (String) -> Void = { _ in }) async throws -> Message {
        let onDevice = usesOnDevice
        // The on-device model's window is about 4,000 tokens, instructions and answer included.
        var turns = Self.buildContext(from: earlier, currentQuestion: question, maxTokens: onDevice ? 1200 : 6000)
        // Beside the question itself: a light model answered in a few lines when only the instructions asked for more.
        if !onDevice, Self.lengthNote(question).isEmpty { turns[turns.count - 1].text += Self.depthNote }
        // A text of a length asked for is only that text.
        let ideas = Self.lengthNote(question).isEmpty ? Self.chatIdeas.filter { !onDevice || !$0.contains("@") }.shuffled().prefix(onDevice ? 1 : 5) : []
        var instructions = Self.chatInstructions(kind, ideas: Array(ideas), brief: onDevice)
        // Told with every question, so later ones about it still have it; cut short for the on-device window.
        if let about { instructions += Self.grammarNote + (onDevice ? String(about.prefix(1500)) : about) }
        let partial = { partial(Self.tidied($0, asked: question)) }
        let text = onDevice ? try await OnDevice.chat(turns, instructions: instructions, partial: partial)
            : try await send(turns, instructions: instructions, schema: nil, maxTokens: 8192, progress: partial)
        return Message(fromUser: false, text: Self.tidied(text.trimmingCharacters(in: .whitespacesAndNewlines), asked: question))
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

    /// What the AI's chats, word explanations and dialogues take up on this device.
    static var keptSize: Int { dir.contentSize }
    /// Goes up when they are all deleted: what still shows some lets go of it.
    private(set) var erased = 0
    func eraseKept() throws {
        // Emptied, not removed: `dir` is made only once.
        for f in try FileManager.default.contentsOfDirectory(at: Self.dir, includingPropertiesForKeys: nil) { try FileManager.default.removeItem(at: f) }
        Self.chatsCache = nil
        chatsKept += 1
        erased += 1
    }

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
        assert(ordered(["examples": 1, "note": 2, "head": 3, "pinyin": 4] as [String: Any]) == #"{"head":3,"pinyin":4,"note":2,"examples":1}"#, "Chat section order")
        let long = Message(fromUser: false, text: String(repeating: "好", count: 500))
        let built = buildContext(from: [long, Message(fromUser: true, text: "了?", kind: .usage), long], currentQuestion: "在?", maxTokens: 200)
        assert(built.map(\.user) == [true, false, true] && built[0].text.contains("usage") && built[1].text.count == 100
               && built[2].text == "在?", "Chat context")
        assert(levels("gemini-3.8-flash") == ["low", "medium", "high"] && levels("gemini-3.5-flash-lite").first == "minimal" && levels("gemma-4-26b-a4b-it").isEmpty, "Gemini thinking levels")
        assert(!closes(Failure.http(400, "Thinking level is not supported for this model.")), "Gemini refused level keeps the model")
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

extension URL {
    /// The bytes of the files right inside this folder.
    var contentSize: Int {
        ((try? FileManager.default.contentsOfDirectory(at: self, includingPropertiesForKeys: [.fileSizeKey])) ?? [])
            .reduce(0) { $0 + ((try? $1.resourceValues(forKeys: [.fileSizeKey]))?.fileSize ?? 0) }
    }
}
