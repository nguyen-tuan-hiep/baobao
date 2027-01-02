import Foundation
import Translation

/// Chinese into the learner's language, on the device (Apple Translation): no key, no account, and no network once its
/// languages are downloaded. The rest of Live Translate gives it texts and gets texts back.
@MainActor @Observable final class Translator {
    enum State { case checking, ready, needsDownload, downloading, unsupported }

    struct Language: Identifiable, Hashable { let id, name: String }
    static let sources = [Language(id: "zh-Hans", name: "Simplified"), Language(id: "zh-Hant", name: "Traditional")]
    static let targets = [Language(id: "vi", name: "Vietnamese"), Language(id: "en", name: "English")]

    private(set) var state = State.checking
    /// Why the last download didn't happen.
    private(set) var problem: String?
    /// Set to ask for a download: the system's own sheet, which a view has to show (see translationTask).
    private(set) var download: TranslationSession.Configuration?
    /// The languages that can't be had on this device and system.
    private(set) var missing: Set<String> = []

    var source = saved("translate.source", sources) { didSet { if source != oldValue { changed("translate.source", source) } } }
    var target = saved("translate.target", targets) { didSet { if target != oldValue { changed("translate.target", target) } } }
    var pair: String { source.id + ">" + target.id }

    @ObservationIgnored private var session: TranslationSession?
    /// In memory only, and let go of when memory is short.
    @ObservationIgnored private let cache = NSCache<NSString, NSString>()

    init() { cache.countLimit = 500 }

    private static func saved(_ key: String, _ all: [Language]) -> Language {
        all.first { $0.id == UserDefaults.standard.string(forKey: key) } ?? all[0]
    }

    private func changed(_ key: String, _ language: Language) {
        UserDefaults.standard.set(language.id, forKey: key)
        session?.cancel()
        (session, download, problem, state) = (nil, nil, nil, .checking)
    }

    // The fast, traditional models: made for live use, and no Apple Intelligence needed. Before iOS 26.4 there are no others.
    private static func availability() -> LanguageAvailability {
        if #available(iOS 26.4, *) { LanguageAvailability(preferredStrategy: .lowLatency) } else { LanguageAvailability() }
    }
    private func open() -> TranslationSession {
        let (from, to) = (Locale.Language(identifier: source.id), Locale.Language(identifier: target.id))
        return if #available(iOS 26.4, *) { TranslationSession(installedSource: from, target: to, preferredStrategy: .lowLatency) }
        else { TranslationSession(installedSource: from, target: to) }
    }

    /// A session that translates now, without a download: of the fast models, or else of the system's own choice.
    private func installed() async -> TranslationSession? {
        var tries = [open()]
        if #available(iOS 26.4, *) { tries.append(TranslationSession(installedSource: .init(identifier: source.id), target: .init(identifier: target.id))) }
        for s in tries where (try? await s.translate("你好")) != nil { return s }
        return nil
    }

    /// Looks up whether the two languages can be used. Called as either changes, and again after a download.
    func check() async {
        let (asked, from) = (pair, Locale.Language(identifier: source.id)), availability = Self.availability()
        let status = await availability.status(from: from, to: Locale.Language(identifier: target.id))
        var missing = Set<String>()
        for t in Self.targets where await availability.status(from: from, to: Locale.Language(identifier: t.id)) == .unsupported { missing.insert(t.id) }
        // Said to need a download with the languages already in: only a translation that fails tells.
        let working = status == .supported ? await installed() : nil
        guard asked == pair, !Task.isCancelled else { return }
        self.missing = missing
        switch status {
        case .supported where working != nil: (session, state, problem) = (working, .ready, nil)
        case .installed: if session == nil { session = open() }; (state, problem) = (.ready, nil)
        case .supported: if state != .downloading { state = .needsDownload }
        default: state = .unsupported
        }
    }

    /// Asks to download the languages. The system asks the learner first, and shows how far it is.
    func askDownload() {
        (state, problem) = (.downloading, nil)
        var c = if #available(iOS 26.4, *) {
            TranslationSession.Configuration(source: .init(identifier: source.id), target: .init(identifier: target.id), preferredStrategy: .lowLatency)
        } else { TranslationSession.Configuration(source: .init(identifier: source.id), target: .init(identifier: target.id)) }
        // Asked before: the same languages again count as no change.
        if let last = download { c = last; c.invalidate() }
        download = c
    }

    /// The download itself, with the session the view was given.
    func fetch(with session: TranslationSession) async {
        let asked = pair
        var failed: String?
        do { try await session.prepareTranslation() } catch {
            let canceled = error is CancellationError || (error as? CocoaError)?.code == .userCancelled
            if !canceled { failed = "The download didn't finish. Check the connection and try again." }
        }
        guard asked == pair else { return }
        // Already in, and seen to be: not asked for again.
        if state == .downloading { state = .needsDownload }
        await check()
        if state == .needsDownload { problem = failed }
    }

    func cached(_ text: String) -> String? { cache.object(forKey: "\(pair)|\(text)" as NSString) as String? }

    /// Has the models loaded before the first text is there to translate.
    func warmUp() async { _ = try? await translate(["你好"]) }

    /// The translation of each text; `each` gets one as soon as it is there, before the rest.
    func translate(_ texts: [String], each: (String, String) -> Void = { _, _ in }) async throws -> [String: String] {
        var out: [String: String] = [:]
        for t in texts { out[t] = cached(t) }
        // From the top of the page down.
        var rest: [String] = []
        for t in texts where out[t] == nil && !rest.contains(t) { rest.append(t) }
        guard !rest.isEmpty else { return out }
        guard let session else { throw TranslationError.notInstalled }
        let asked = pair
        do {
            for try await r in session.translate(batch: rest.enumerated().map { .init(sourceText: $1, clientIdentifier: "\($0)") }) {
                guard let id = r.clientIdentifier.flatMap(Int.init), rest.indices.contains(id) else { continue }
                out[rest[id]] = r.targetText
                cache.setObject(r.targetText as NSString, forKey: "\(asked)|\(rest[id])" as NSString)
                if asked == pair { each(rest[id], r.targetText) }
            }
        } catch {
            // A session that failed is not used again; its languages may have been deleted in Settings.
            if asked == pair { self.session = nil; await check() }
            throw error
        }
        return out
    }
}
