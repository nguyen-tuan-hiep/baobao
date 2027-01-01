import WidgetKit
import CryptoKit
import Foundation
import Observation
import Security
import SwiftData
import UIKit

/// Local-first sync with the web app through the Cloudflare Worker in learn-chinese/worker. No account: devices that
/// share a Sync Key share one space. Records are the backup v5 rows (see Backup), so the web reads them as-is:
///   card    "flash:<wordId>"          newer `updatedAt` wins
///   lesson  wordId                     learned (`done.vocab`) or not; newer wins. Here: a Card, or a Forgotten row
///   review  "flash:<wordId>@<ISO>"     append-only
///   setting "archive:flash:<wordId>"   the word's answers over 90 days old, folded into one row (ReviewArchive), which deletes
///                              their review records; the one reaching furthest wins
///   day     "<date>@<device>"          each device writes its own; StudyDay.remote adds the others up
///   setting "desiredRetention", …      `{value}`; newer wins (see Settings.synced)
///   setting "fsrsWeights"     the learner's own 21 weights (Optimizer): `{value: [number]}`; newer wins
///   setting "achievement:<id>"         a badge: `{value: ms earned}`; the earlier day wins here. The web skips settings it doesn't know.
///   saved   wordId                     `{wordId, savedAt, lists}` (ms; collection ids); newer wins; unsaved: deleted
///   saved   "list:<id>"                a collection: `{wordId: id, savedAt: null, list: {name, icon, color, created}}`; newer wins; deleted: deleted
/// A deleted record has no data on the server, only its hidden id: the row here stays until its delete is pushed, then goes.
/// (Older builds sent `savedAt: null` and `removed: true` instead; both are still read as deletes.)
/// End-to-end encrypted, the same way as the web's syncCrypto.ts: the server sees only kind, a hidden id, the time
/// and ciphertext, and authenticates with a token derived from the key, never the key itself.
@MainActor enum Sync {
    /// The deployed Worker. Set "syncServer" to http://localhost:8787 to use a `wrangler dev` on this Mac from the simulator.
    static var server: URL { URL(string: UserDefaults.standard.string(forKey: "syncServer") ?? "https://hanyu-sync.hanyu-sync.workers.dev")! }
    /// The web app, for the pairing link in the QR code ("syncWeb" overrides).
    static var web: URL? { URL(string: UserDefaults.standard.string(forKey: "syncWeb") ?? "https://nguyen-tuan-hiep.github.io/learn-chinese/") }

    @MainActor @Observable final class Status {
        var key: String? = Sync.stored(Sync.keyService)
        /// The key last turned off here, offered back so turning sync on again doesn't make a new space.
        var previous: String? = Sync.stored(Sync.previousService)
        var syncing = false
        var lastSync: Date? = UserDefaults.standard.object(forKey: "syncLast") as? Date
        var error: String?
    }
    static let status = Status()

    private static let d = UserDefaults.standard
    private static var device: String {
        if let id = d.string(forKey: "syncDevice") { return id }
        let id = base32(random(5)); d.set(id, forKey: "syncDevice"); return id
    }
    /// After an erase: the server never sends a device its own records back, so under the old id they would stay missing here.
    static func renewDevice() { d.removeObject(forKey: "syncDevice") }
    private static var cursor: Int { get { d.integer(forKey: "syncCursor") } set { d.set(newValue, forKey: "syncCursor") } }
    /// When the last push started (seconds since 1970); 0 pushes everything.
    private static var lastPush: Double { get { d.double(forKey: "syncLastPush") } set { d.set(newValue, forKey: "syncLastPush") } }
    /// Set once the unsaved words and deleted collections kept from older builds have been pushed as deletes.
    private static var deletesPushed: Bool { get { d.bool(forKey: "syncDeletesPushed") } set { d.set(newValue, forKey: "syncDeletesPushed") } }
    /// Whether a delete must wait to be pushed: with sync off, there is nobody to tell.
    static var on: Bool { status.key != nil }
    /// Set once everything has been pulled again: earlier builds worked out the web's due dates anew, some days off.
    private static var dueRepulled: Bool { get { d.bool(forKey: "syncDueRepulled") } set { d.set(newValue, forKey: "syncDueRepulled") } }

    // MARK: Key

    private static func random(_ n: Int) -> [UInt8] {
        var b = [UInt8](repeating: 0, count: n)
        _ = SecRandomCopyBytes(kSecRandomDefault, n, &b)
        return b
    }

    private static func base32(_ bytes: [UInt8]) -> String {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var out = "", value = 0, bits = 0
        for b in bytes {
            value = (value << 8) | Int(b); bits += 8
            while bits >= 5 { out.append(alphabet[(value >> (bits - 5)) & 31]); bits -= 5 }
        }
        if bits > 0 { out.append(alphabet[(value << (5 - bits)) & 31]) }
        return out
    }

    private static func grouped(_ k: String) -> String {
        stride(from: 0, to: k.count, by: 4).map { i in String(k.dropFirst(i).prefix(4)) }.joined(separator: "-")
    }

    private static func unbase32(_ s: String) -> [UInt8] {
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ234567")
        var out: [UInt8] = [], value = 0, bits = 0
        for ch in s {
            value = (value << 5) | (alphabet.firstIndex(of: ch) ?? 0); bits += 5
            if bits >= 8 { out.append(UInt8((value >> (bits - 8)) & 255)); bits -= 8 }
        }
        return out
    }

    // MARK: Encryption (HKDF-SHA256 → auth token, AES-256-GCM key, HMAC key for ids)

    struct Keys { let auth: String; let enc: SymmetricKey; let ids: SymmetricKey }

    static func keys(_ key: String) -> Keys {
        let ikm = SymmetricKey(data: unbase32(key.filter { $0 != "-" }))
        func derive(_ info: String, _ n: Int) -> SymmetricKey {
            HKDF<SHA256>.deriveKey(inputKeyMaterial: ikm, salt: Data("baobao-sync-v1".utf8), info: Data(info.utf8), outputByteCount: n)
        }
        return Keys(auth: derive("auth", 20).withUnsafeBytes { base32([UInt8]($0)) }, enc: derive("enc", 32), ids: derive("ids", 32))
    }

    static func hide(_ k: Keys, _ kind: String, _ id: String) -> String {
        Data(HMAC<SHA256>.authenticationCode(for: Data("\(kind)\n\(id)".utf8), using: k.ids)).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-").replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    /// What the server stores: the id hidden, `{id, data}` sealed with `kind\nhiddenId` as associated data.
    static func lock(_ k: Keys, _ c: [String: Any]) throws -> [String: Any] {
        let kind = c["kind"] as? String ?? "", id = c["id"] as? String ?? "", hid = hide(k, kind, id)
        if c["deleted"] as? Bool == true { return ["kind": kind, "id": hid, "data": NSNull(), "updatedAt": c["updatedAt"] ?? 0, "deleted": true] }
        let plain = try JSONSerialization.data(withJSONObject: ["id": id, "data": c["data"] ?? NSNull()])
        let box = try AES.GCM.seal(plain, using: k.enc, authenticating: Data("\(kind)\n\(hid)".utf8))
        return ["kind": kind, "id": hid, "data": box.combined!.base64EncodedString(), "updatedAt": c["updatedAt"] ?? 0]
    }

    /// Nil for a record this key can't open (another key's, or tampered with).
    static func unlock(_ k: Keys, _ c: [String: Any]) -> [String: Any]? {
        guard let kind = c["kind"] as? String, let hid = c["id"] as? String, (c["deleted"] as? Bool) != true,
              let s = c["data"] as? String, let raw = Data(base64Encoded: s), let box = try? AES.GCM.SealedBox(combined: raw),
              let plain = try? AES.GCM.open(box, using: k.enc, authenticating: Data("\(kind)\n\(hid)".utf8)),
              let o = (try? JSONSerialization.jsonObject(with: plain)) as? [String: Any], let id = o["id"] as? String, hide(k, kind, id) == hid
        else { return nil }
        return ["kind": kind, "id": id, "data": o["data"] ?? NSNull(), "updatedAt": c["updatedAt"] ?? 0]
    }

    /// 20 random bytes as 32 base32 characters, grouped for reading: "K7QD-…".
    static func newKey() -> String { grouped(base32(random(20))) }

    /// A key as typed or pasted (any case, with or without dashes), or nil when it isn't one.
    static func normalize(_ input: String) -> String? {
        let k = input.uppercased().filter { $0 != "-" && !$0.isWhitespace }
        return k.count == 32 && k.allSatisfy({ "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567".contains($0) }) ? grouped(k) : nil
    }

    fileprivate static let keyService = "app.baobao.hanyu.sync", previousService = "app.baobao.hanyu.sync.previous"

    static func stored(_ service: String) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecReturnData as String: true]
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let data = out as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static func store(_ value: String?, _ service: String) {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service]
        SecItemDelete(q as CFDictionary)
        guard let value else { return }
        var add = q
        add[kSecValueData as String] = Data(value.utf8)
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }

    /// Turns sync on with this key (new or pasted) and starts over: push everything, pull everything. Nil turns it off.
    static func setKey(_ key: String?) {
        if key == nil, let old = status.key { store(old, previousService); status.previous = old }
        store(key, keyService)
        cursor = 0; lastPush = 0
        status.key = key; status.lastSync = nil; status.error = nil
        d.removeObject(forKey: "syncLast")
        if key != nil { Task { await run() } }
    }

    /// Drops the key kept for Reconnect from this device. Progress, and the copy on the server, stay.
    static func forgetKey() { store(nil, previousService); status.previous = nil }

    /// After a restore: push every record again, so the restored progress reaches the other devices.
    static func pushEverything() { lastPush = 0; daysRestored = Date.now.dayKey; soon() }

    /// The day a backup was restored, until a sync has told this device's study time from the others' (see `apply`): a
    /// backup holds each day's total, and pushed as this device's own, the others would add their time to it once more.
    static var daysRestored: String? { get { d.string(forKey: "syncDaysRestored") } set { d.set(newValue, forKey: "syncDaysRestored") } }

    /// Answers given on the widget at `date` reached the app only now, maybe after a push that began later.
    static func pushAgain(from date: Date) { lastPush = min(lastPush, max(0, date.timeIntervalSince1970 - 1)) }

    /// Reviews taken back, as [wordId, review ms, undone ms], until the next push carries them.
    private static var undoneQueue: [[String]] {
        get { d.array(forKey: "syncUndone") as? [[String]] ?? [] }
        set { d.set(newValue, forKey: "syncUndone") }
    }

    /// An answer was taken back: the next push marks it undone on the server, so other devices drop it too. Always, as its
    /// review may be there already without this device knowing: a push under way, or one that failed halfway. (A deleted record can't say which review it was: its id is hidden and its data dropped.)
    static func undone(wordId: String, review: Date, at: Date) {
        guard on else { return }
        undoneQueue.append([wordId, String(ms(review)), String(ms(at))])
    }

    // MARK: When

    private static var pending: Task<Void, Never>?
    /// Syncs as soon as the change in hand is done, so what one tap changes goes up together.
    static func soon() {
        guard status.key != nil, pending == nil else { return }
        // Never cancelled: that would break off a request under way. A change during one queues one more run.
        pending = Task { pending = nil; await run() }
    }

    /// Leaving the app: one last push, with the few seconds iOS grants for it.
    static func inBackground() {
        guard status.key != nil, backgroundTask == .invalid else { return }
        // iOS calls the expiry handler on the main thread.
        backgroundTask = UIApplication.shared.beginBackgroundTask { MainActor.assumeIsolated { endBackgroundTask() } }
        // Waits out a sync already running too: ending the time early could suspend the app before the last answers went up.
        Task { await refresh(); endBackgroundTask() }
    }

    private static var backgroundTask = UIBackgroundTaskIdentifier.invalid
    private static func endBackgroundTask() {
        guard backgroundTask != .invalid else { return }
        UIApplication.shared.endBackgroundTask(backgroundTask)
        backgroundTask = .invalid
    }

    // MARK: Round trip

    private static var running = false
    private static var again = false

    /// Pull to refresh: syncs now, or waits out the sync already running, so the spinner stays until it's done.
    static func refresh() async {
        await run()
        while running { try? await Task.sleep(for: .milliseconds(100)) }
    }

    private static var answered = true

    /// Syncs the moment another device of this key pushes (the server's /live), so a card answered there leaves the queue
    /// here. Runs until cancelled, for while the review is open. A server without /live only means the usual syncs.
    static func listen() async {
        var wait = 2.0
        while !Task.isCancelled, let key = status.key {
            // http(s) → ws(s)
            let url = URL(string: "ws" + server.absoluteString.dropFirst(4) + "/live?device=\(device)")!
            let socket = URLSession.shared.webSocketTask(with: url, protocols: ["baobao", keys(key).auth])
            socket.resume()
            answered = true
            // The first answer says the line is open; a later one missing, that it was lost without a word.
            let beat = Task {
                while !Task.isCancelled {
                    guard answered else { socket.cancel(); return }
                    answered = false
                    try? await socket.send(.string("ping"))
                    try? await Task.sleep(for: .seconds(30))
                }
            }
            await withTaskCancellationHandler {
                var open = false
                while let message = try? await socket.receive() {
                    answered = true
                    // On opening too: what was pushed while nobody listened.
                    if !open { open = true; wait = 2; await run() } else if case .string("new") = message { await run() }
                }
            } onCancel: { socket.cancel(with: .goingAway, reason: nil) }
            beat.cancel()
            try? await Task.sleep(for: .seconds(wait * .random(in: 0.5...1)))
            wait = min(wait * 2, 60)
        }
    }

    /// Pushes this device's changes and pulls the others'. Calls during a sync queue one more run.
    static func run() async {
        let context = BaobaoApp.container.mainContext
        guard let key = status.key else {
            if let old = try? ReviewArchive.old(context), !old.rows.isEmpty { try? ReviewArchive.take(old.rows, in: context); try? context.save() }
            return
        }
        if running { again = true; return }
        running = true; status.syncing = true; status.error = nil
        defer {
            running = false; status.syncing = false
            if again { again = false; Task { await run() } }
        }
        do {
            // First, so none of them is older than this push without being in it.
            LiveStudy.takeWidgetAnswers()
            let started = Date.now
            let keys = Self.keys(key)
            // Old answers are folded only by a device that synced since they were given: it has the others' old answers too.
            let old: (rows: [ReviewArchive], logs: [ReviewLog]) = lastPush > ReviewArchive.cutoff().timeIntervalSince1970 ? try ReviewArchive.old(context) : ([], [])
            let changes = try collect(since: lastPush, old: old, in: context)
            var at = 0, more = true, next = dueRepulled ? cursor : 0
            var pulled: [[String: Any]] = [], removed: [[String: Any]] = []
            while at < changes.count || more {
                // Past the last change while the server still has more to send, the page is empty.
                // Sealed and opened a page at a time: all at once, a first sync froze the screen for seconds.
                let page = try changes.dropFirst(at).prefix(500).map { try lock(keys, $0) }
                var req = URLRequest(url: server.appending(path: "sync"))
                req.httpMethod = "POST"
                req.setValue("Bearer \(keys.auth)", forHTTPHeaderField: "Authorization")
                req.setValue("application/json", forHTTPHeaderField: "Content-Type")
                req.httpBody = try JSONSerialization.data(withJSONObject: ["since": next, "device": device, "changes": page])
                let (data, response) = try await URLSession.shared.data(for: req)
                // Sync was turned off or moved to another key meanwhile (or progress erased): this answer is for the old one.
                guard status.key == key else { return }
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                if code == 401 { throw Failure("This Sync Key is not valid.") }
                guard code == 200, let body = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let changes = body["changes"] as? [[String: Any]], let newer = (body["cursor"] as? NSNumber)?.intValue else {
                    throw Failure("Sync failed (\(code)).")
                }
                // The server holds nothing for this key (dropped after 15 idle days): start over, sending everything this device has.
                if body["empty"] as? Bool == true, lastPush > 0 { lastPush = 0; cursor = 0; again = true; return }
                removed += changes.filter { $0["deleted"] as? Bool == true && $0["kind"] as? String == "saved" }
                pulled += changes.compactMap { unlock(keys, $0) }
                next = newer; more = body["more"] as? Bool ?? false; at += 500
            }
            // All pages at once: a card's reviews can come a page after it.
            try forget(removed, keys: keys, in: context)
            try apply(pulled, in: context)
            // Only now that the server has the folded rows: until then the answers stay, and a failed sync loses nothing.
            try ReviewArchive.take(old.rows, in: context)
            try context.save()
            cursor = next; dueRepulled = true
            // After a restore, once more: the study time, held back until now, goes up.
            if daysRestored != nil { daysRestored = nil; lastPush = 0; again = true } else { lastPush = started.timeIntervalSince1970 }
            // Their deletes are on the server now: the rows go here too.
            for l in try context.fetch(FetchDescriptor<WordList>(predicate: #Predicate { $0.removed && $0.updatedAt < started })) { context.delete(l) }
            for s in try context.fetch(FetchDescriptor<SavedWord>(predicate: #Predicate { $0.savedAt == nil && $0.updatedAt < started })) { context.delete(s) }
            try context.save()
            deletesPushed = true
            // Pushed: drop the undone reviews this run carried, keeping any taken back while it ran.
            undoneQueue.removeAll { (Double($0[2]) ?? 0) < ms(started) }
            status.lastSync = .now; d.set(status.lastSync, forKey: "syncLast")
            // Reviews pulled in (from the web, often after the app left the screen) move the widgets' due counts.
            if !pulled.isEmpty || !removed.isEmpty, WidgetSnapshot.make(cards: (try? context.fetch(FetchDescriptor<Card>())) ?? [], context: context).save() {
                WidgetCenter.shared.reloadAllTimelines()
            }
        } catch let e as Failure {
            status.error = e.message
        } catch {
            status.error = "Could not reach the sync server."
        }
    }

    private struct Failure: Error { let message: String; init(_ m: String) { message = m } }

    private static func ms(_ d: Date) -> Double { (d.timeIntervalSince1970 * 1000).rounded() }

    /// Records changed since the last push (all of them on the first).
    private static func collect(since: Double, old: (rows: [ReviewArchive], logs: [ReviewLog]), in context: ModelContext) throws -> [[String: Any]] {
        let first = since == 0, after = Date(timeIntervalSince1970: since)
        let cards = try context.fetch(FetchDescriptor<Card>())
        // Cards from before sync carry no stamp; their last answer is the next best thing.
        func stamp(_ c: Card) -> Date { c.updatedAt > .distantPast ? c.updatedAt : c.lastReview ?? c.created }
        // After the first push, only the histories of words that changed are read, not the whole log after every answer.
        let fresh = first ? [] : try context.fetch(FetchDescriptor<ReviewLog>(predicate: #Predicate { $0.date > after }))
        let words = Array(Set(cards.filter { stamp($0) > after }.map(\.wordId) + fresh.map(\.wordId)))
        let logs = try context.fetch(first ? FetchDescriptor<ReviewLog>() : FetchDescriptor<ReviewLog>(predicate: #Predicate { words.contains($0.wordId) }))
        let byWord = Dictionary(uniqueKeysWithValues: cards.map { ($0.wordId, $0) })
        let reps = Dictionary(grouping: logs, by: \.wordId).mapValues(\.count), archives = ReviewArchive.byWord(context)
        var out: [[String: Any]] = []
        func add(_ kind: String, _ id: String, _ data: Any, _ at: Date) { out.append(["kind": kind, "id": id, "data": data, "updatedAt": ms(at)]) }
        func gone(_ kind: String, _ id: String, _ at: Date) { out.append(["kind": kind, "id": id, "updatedAt": ms(at), "deleted": true]) }
        // Deletes kept from older builds go once, whenever they were made.
        let unsent = !deletesPushed

        for c in cards {
            let at = stamp(c)
            if first || at > after { add("card", "flash:\(c.wordId)", Backup.cardRow(c, reps: (reps[c.wordId] ?? 0) + (archives[c.wordId]?.reps ?? 0)), at) }
            // A word is learned from when its card was made; this keeps both sides comparing the same time.
            if first || c.created > after { add("lesson", c.wordId, ["lessonId": c.wordId, "done": ["vocab": ms(c.created)]], c.created) }
        }
        for f in try context.fetch(FetchDescriptor<Forgotten>()) where first || f.at > after {
            add("lesson", f.wordId, ["lessonId": f.wordId, "done": [String: Any]()], f.at)
        }
        let firsts = Backup.firstAnswers(logs)
        for log in logs where first || log.date > after {
            guard let c = byWord[log.wordId] else { continue }
            add("review", "flash:\(log.wordId)@\(Backup.string(log.date))", Backup.reviewRow(log, card: c, first: firsts[log.wordId] == log.date), log.date)
        }
        // Before the deletes: no device may miss the answers without having the row that counts them.
        for a in first ? Array(archives.values) : old.rows { add("setting", "archive:flash:\(a.wordId)", a.row, a.until) }
        for log in old.logs { gone("review", "flash:\(log.wordId)@\(Backup.string(log.date))", .now) }
        // The same id as the review, so it replaces it on the server. No rating: apps without undo support skip it.
        for u in undoneQueue {
            guard u.count == 3, let r = Double(u[1]), let at = Double(u[2]) else { continue }
            let when = Date(timeIntervalSince1970: r / 1000)
            add("review", "flash:\(u[0])@\(Backup.string(when))", ["cardId": "flash:\(u[0])", "review": Backup.string(when), "undone": true],
                Date(timeIntervalSince1970: at / 1000))
        }
        // Days only grow, and only today's can still change: send each one touched since the last push.
        let fromDay = after.dayKey
        for day in try context.fetch(FetchDescriptor<StudyDay>()) where daysRestored == nil && (first || day.key >= fromDay) {
            let own = day.seconds - day.remote
            if own > 0 { add("day", "\(day.key)@\(device)", ["date": day.key, "seconds": own], .now) }
        }
        for s in try context.fetch(FetchDescriptor<SavedWord>()) where first || s.updatedAt > after || (unsent && s.savedAt == nil) {
            if let at = s.savedAt { add("saved", s.wordId, ["wordId": s.wordId, "savedAt": ms(at), "lists": s.inLists], s.updatedAt) }
            else { gone("saved", s.wordId, s.updatedAt) }
        }
        // shortcut: collections ride on the "saved" kind, as older Workers accept no new kinds; give them a kind of their
        // own once no device runs a build from before collections.
        for l in try context.fetch(FetchDescriptor<WordList>()) where first || l.updatedAt > after || (unsent && l.removed) {
            let id = "list:\(l.id)"
            if l.removed { gone("saved", id, l.updatedAt); continue }
            add("saved", id, ["wordId": id, "savedAt": NSNull(), "list": ["name": l.name, "icon": l.icon.map { $0 as Any } ?? NSNull(), "color": l.color.map { $0 as Any } ?? NSNull(), "created": ms(l.created)] as [String: Any]], l.updatedAt)
        }
        // shortcut: badges ride on the "setting" kind, as older Workers accept no new kinds (see collections above).
        for e in try context.fetch(FetchDescriptor<Earned>()) where first || e.updatedAt > after {
            add("setting", "achievement:\(e.id)", ["value": ms(e.at)], e.updatedAt)
        }
        // Settings have no change hook: compare with what was last seen, and stamp a change when it shows up.
        var seen = settingsSeen
        for (key, _) in Settings.synced {
            guard let v = (d.object(forKey: key) as? NSNumber)?.doubleValue else { continue } // never set: the default
            // Set before the first push: oldest possible, so any real change wins. Set since for the first time: a change.
            var at = seen[key]?[1] ?? (first ? 1 : ms(.now))
            if seen[key]?[0] != v { if seen[key] != nil { at = ms(.now) }; seen[key] = [v, at] }
            if first || at > since * 1000 { add("setting", key, ["value": v], Date(timeIntervalSince1970: at / 1000)) }
        }
        if d.object(forKey: Settings.weights) != nil { // the same, but 21 numbers
            let v = FSRS.weights.w, had = seen[Settings.weights]
            let at = had?.dropLast() == v[...] ? had!.last! : had == nil && first ? 1 : ms(.now)
            seen[Settings.weights] = v + [at]
            if first || at > since * 1000 { add("setting", Settings.weights, ["value": v], Date(timeIntervalSince1970: at / 1000)) }
        }
        settingsSeen = seen
        return out
    }

    /// Each synced setting's value and stamp (ms) as last pushed or pulled.
    private static var settingsSeen: [String: [Double]] {
        get { d.dictionary(forKey: "syncSettings") as? [String: [Double]] ?? [:] }
        set { d.set(newValue, forKey: "syncSettings") }
    }

    /// Saved words and collections deleted on another device. Their ids are hidden and their data is gone, so each is matched
    /// against the hidden ids of the rows here. A word's own record says which collections it is still in.
    private static func forget(_ gone: [[String: Any]], keys: Keys, in context: ModelContext) throws {
        guard !gone.isEmpty else { return }
        let lists = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<WordList>()).map { (hide(keys, "saved", "list:\($0.id)"), $0) })
        let words = Dictionary(uniqueKeysWithValues: try context.fetch(FetchDescriptor<SavedWord>()).map { (hide(keys, "saved", $0.wordId), $0) })
        for c in gone {
            guard let hid = c["id"] as? String, let ts = (c["updatedAt"] as? NSNumber)?.doubleValue else { continue }
            let at = Date(timeIntervalSince1970: ts / 1000)
            if let l = lists[hid], l.updatedAt < at { context.delete(l) }
            if let w = words[hid], w.updatedAt < at { context.delete(w) }
        }
    }

    /// Applies what other devices pushed. Malformed records are skipped.
    private static func apply(_ changes: [[String: Any]], in context: ModelContext) throws {
        let restored = daysRestored
        guard !changes.isEmpty || restored != nil else { return }
        // Cards before lessons: a lesson row decides in the end whether the word is learned. Reviews last: the fetches for the
        // other kinds look through everything not saved yet, and these can be 90,000.
        let order = ["card": 0, "lesson": 1, "day": 2, "setting": 3, "saved": 4, "review": 5]
        let sorted = changes.sorted { order[$0["kind"] as? String ?? ""] ?? 9 < order[$1["kind"] as? String ?? ""] ?? 9 }
        // Read once and kept up to date below: a fetch looks through everything not saved yet, so one per word took a new
        // device minutes for 90,000 reviews.
        var cards = Dictionary(try context.fetch(FetchDescriptor<Card>()).map { ($0.wordId, $0) }, uniquingKeysWith: { $1 })
        var forgotten = Dictionary(try context.fetch(FetchDescriptor<Forgotten>()).map { ($0.wordId, $0) }, uniquingKeysWith: { $1 })
        var touchedDays = Set<String>()
        // Words whose card or reviews changed here: their cards are rebuilt from the merged review log at the end.
        var touchedWords = Set<String>()
        // The pulled cards' answer counts, to tell which already count every review (see the end).
        var reps: [String: Int] = [:]
        // The histories of every word in this page, read once: a fetch per pulled review stalled a large first sync.
        let words = Array(Set(changes.compactMap { c -> String? in
            let data = c["data"] as? [String: Any]
            return (data?["cardId"] as? String ?? data?["id"] as? String).map { String($0.dropFirst(6)) }
        }))
        // Words answered here before this pull, and those of them that get another device's answer from it.
        var mine = Set(ReviewArchive.byWord(context).keys)
        // First: the answers these count are neither kept nor taken in again.
        try ReviewArchive.take(changes.compactMap { c in
            (c["id"] as? String)?.hasPrefix("archive:") == true ? (c["data"] as? [String: Any]).flatMap { ReviewArchive($0) } : nil
        }, in: context)
        let archives = ReviewArchive.byWord(context)
        var history = Dictionary(grouping: try context.fetch(FetchDescriptor<ReviewLog>(predicate: #Predicate { words.contains($0.wordId) })), by: \.wordId)
        mine.formUnion(history.keys)
        var merged = Set<String>()

        for c in sorted {
            guard let kind = c["kind"] as? String, let id = c["id"] as? String, let ts = (c["updatedAt"] as? NSNumber)?.doubleValue,
                  (c["deleted"] as? Bool) != true, let data = c["data"] as? [String: Any] else { continue }
            let at = Date(timeIntervalSince1970: ts / 1000)
            switch kind {
            case "card":
                guard let ref = data["ref"] as? String, id == "flash:\(ref)", let entry = Catalog.wordIndex[ref], let m = Backup.memory(data) else { continue }
                if let local = cards[ref] {
                    let stamp = local.updatedAt > .distantPast ? local.updatedAt : local.lastReview ?? local.created
                    // As new as the one here: the same answer, with the schedule the device that gave it showed.
                    if at >= stamp { local.memory = m; local.updatedAt = at; touchedWords.insert(ref); reps[ref] = (data["reps"] as? NSNumber)?.intValue }
                } else if (forgotten[ref]?.at ?? .distantPast) < at {
                    // The other device answered it after this one took it out: it is learned again.
                    let new = Card(wordId: ref, lessonId: entry.lesson.id, now: (try? Backup.date(data["createdAt"])) ?? at)
                    new.memory = m; new.updatedAt = at
                    context.insert(new); cards[ref] = new
                    touchedWords.insert(ref); reps[ref] = (data["reps"] as? NSNumber)?.intValue
                    if let f = forgotten.removeValue(forKey: ref) { context.delete(f) }
                }
            case "lesson":
                // Rows for whole lessons (skipped, pronunciation done) are the web's alone.
                guard let entry = Catalog.wordIndex[id], let done = data["done"] as? [String: Any] else { continue }
                let local = cards[id], gone = forgotten[id]
                if at <= (local?.created ?? gone?.at ?? .distantPast) { continue }
                if done["vocab"] != nil {
                    if let local { local.created = at } else { let new = Card(wordId: id, lessonId: entry.lesson.id, now: at); context.insert(new); cards[id] = new }
                    if let gone { context.delete(gone); forgotten[id] = nil }
                } else {
                    if let local { context.delete(local); cards[id] = nil }
                    if let gone { gone.at = at } else { let new = Forgotten(wordId: id, at: at); context.insert(new); forgotten[id] = new }
                }
            case "review":
                guard let cardId = data["cardId"] as? String, cardId.hasPrefix("flash:"), let when = try? Backup.date(data["review"]) else { continue }
                let word = String(cardId.dropFirst(6))
                guard !word.hasPrefix("hsk2-") else { continue } // the removed HSK 2.0 course
                if archives[word]?.counts(when) == true { continue }
                let logs = history[word] ?? []
                let same = logs.filter { abs($0.date.timeIntervalSince(when)) < 0.001 }
                // Taken back on the device that gave it.
                if data["undone"] as? Bool == true {
                    for log in same { context.delete(log); touchedWords.insert(word) }
                    history[word] = logs.filter { log in !same.contains { $0 === log } }
                    continue
                }
                guard let rating = (data["rating"] as? NSNumber)?.intValue, (1...4).contains(rating) else { continue }
                if same.isEmpty {
                    let log = ReviewLog(date: when, wordId: word, rating: rating, before: Backup.before(data))
                    context.insert(log)
                    history[word, default: []].append(log)
                    touchedWords.insert(word)
                    if mine.contains(word) { merged.insert(word) }
                }
                // A first answer on another device counts toward today's new words here too (Progress.queue).
                if (data["state"] as? NSNumber)?.intValue == CardState.new.rawValue, let c = cards[word], (c.firstReview ?? .distantFuture) > when {
                    c.firstReview = when
                }
            case "day":
                guard !id.hasSuffix("@\(device)"), let key = data["date"] as? String, key.count == 10,
                      let seconds = (data["seconds"] as? NSNumber)?.intValue, seconds >= 0 else { continue }
                if let row = (try? context.fetch(FetchDescriptor<RemoteDay>(predicate: #Predicate { $0.id == id })))?.first {
                    if row.updatedAt < at { row.seconds = seconds; row.updatedAt = at }
                } else { context.insert(RemoteDay(id: id, key: key, seconds: seconds, updatedAt: at)) }
                touchedDays.insert(key)
            case "saved" where id.hasPrefix("list:"):
                let listId = String(id.dropFirst(5))
                // Default has no record of its own; one came from a build that had a Default row.
                guard data["wordId"] as? String == id, !listId.isEmpty, listId != WordList.defaultID, let list = data["list"] as? [String: Any] else { continue }
                let row = (try? context.fetch(FetchDescriptor<WordList>(predicate: #Predicate { $0.id == listId })))?.first
                if list["removed"] as? Bool == true { if let row, row.updatedAt < at { context.delete(row) }; continue }
                guard let name = list["name"] as? String, !name.isEmpty else { continue }
                let icon = list["icon"] as? String, color = list["color"] as? String
                let created = (list["created"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) } ?? at
                if let row {
                    if row.updatedAt < at { row.name = name; row.icon = icon; row.color = color; row.removed = false; row.updatedAt = at }
                } else {
                    let row = WordList(id: listId, name: name, created: created, updatedAt: at); row.icon = icon; row.color = color
                    context.insert(row)
                }
            case "saved":
                guard data["wordId"] as? String == id, Catalog.wordIndex[id] != nil else { continue }
                let savedAt = (data["savedAt"] as? NSNumber).map { Date(timeIntervalSince1970: $0.doubleValue / 1000) }
                // An older web sends no collections: a word it saves keeps the ones it had here (or goes in Default).
                let lists = data["lists"] as? [String]
                let row = (try? context.fetch(FetchDescriptor<SavedWord>(predicate: #Predicate { $0.wordId == id })))?.first
                guard let savedAt else { if let row, row.updatedAt < at { context.delete(row) }; continue }
                if let row {
                    if row.updatedAt < at { row.savedAt = savedAt; if let lists { row.lists = lists }; row.updatedAt = at }
                } else { context.insert(SavedWord(wordId: id, savedAt: savedAt, updatedAt: at, lists: lists)) }
            case "setting" where id.hasPrefix("achievement:"):
                let badge = String(id.dropFirst(12))
                guard !badge.isEmpty, let v = (data["value"] as? NSNumber)?.doubleValue, v > 0 else { continue }
                let day = Date(timeIntervalSince1970: v / 1000)
                if let row = (try? context.fetch(FetchDescriptor<Earned>(predicate: #Predicate { $0.id == badge })))?.first { row.at = min(row.at, day) }
                else { context.insert(Earned(id: badge, at: day, updatedAt: at)) }
            case "setting" where id == Settings.weights:
                guard let w = Weights(data["value"] as? [Double]), (settingsSeen[id]?.last ?? 0) < ts else { continue }
                if w != FSRS.weights { FSRS.adopt(w) }
                settingsSeen[id] = w.w + [ts]
            case "setting":
                guard let range = Settings.synced.first(where: { $0.key == id })?.range,
                      let v = (data["value"] as? NSNumber)?.doubleValue, range.contains(v), (settingsSeen[id]?[1] ?? 0) < ts else { continue }
                if id == Settings.retention { d.set(v, forKey: id) } else { d.set(Int(v.rounded()), forKey: id) }
                settingsSeen[id] = [v, ts]
            default: continue
            }
        }
        // Newer-wins alone would drop one side's answers when two devices reviewed the same word between syncs. The
        // review log holds every answer from every device, so the card is replayed from it instead, then pushed: the
        // web replays it too, with its own spread of the due dates, and takes this one once it counts every answer.
        // Only after a new answer to a word answered here too, so two devices can't keep sending
        // each other the same word, and a new device doesn't move the dates it just got.
        // shortcut: replays with today's retention, so a word whose history spans a retention change gets today's schedule.
        try? context.save()
        for word in touchedWords {
            guard let c = cards[word] else { continue }
            let logs = history[word] ?? []
            guard let last = logs.map(\.date).max() else { continue }
            // A pulled card that counts every review is kept as it is: each app spreads its due dates in its own way, so
            // replaying it here would move the word to another day than on the device that answered it.
            let covers = reps[word] == logs.count + (archives[word]?.reps ?? 0) && c.lastReview.map { abs($0.timeIntervalSince(last)) < 0.001 } == true
            if !covers {
                c.memory = FSRS.replay(logs.map { ($0.date, $0.rating, $0.before) }, id: word, created: c.created, from: archives[word]?.memory)
                if merged.contains(word) { c.updatedAt = .now; again = true }
            }
            if let first = logs.map(\.date).min(), (c.firstReview ?? .distantFuture) > first { c.firstReview = first }
        }

        // Fold the other devices' time into each day, keeping this device's own.
        if restored != nil { touchedDays.formUnion(try context.fetch(FetchDescriptor<RemoteDay>()).map(\.key)) }
        for key in touchedDays {
            let remote = ((try? context.fetch(FetchDescriptor<RemoteDay>(predicate: #Predicate { $0.key == key }))) ?? []).reduce(0) { $0 + $1.seconds }
            if let day = (try? context.fetch(FetchDescriptor<StudyDay>(predicate: #Predicate { $0.key == key })))?.first {
                // Up to the day of a restore, `seconds` is the backup's total: the others' time is in it already.
                day.seconds = key <= restored ?? "" ? max(day.seconds, remote) : day.seconds + remote - day.remote
                day.remote = remote
            } else {
                let day = StudyDay(key: key, seconds: remote); day.remote = remote
                context.insert(day)
            }
        }
    }
}
