import SwiftUI
import ImageIO

/// What Live Translate looks at, what it has read there, and the translations: camera or photo → TextReader → TextTracker → Translator.
@MainActor @Observable final class LiveTranslation {
    /// A picture that stands still: a photo, or the camera's last frame.
    struct Still: Identifiable, Equatable {
        let id = UUID()
        let image: CGImage
        /// From the camera: shown as the preview was, so nothing moves as it freezes.
        let frozen: Bool
        /// The script it has been read in already, by the camera.
        var script: String?
    }

    private(set) var still: Still?
    private(set) var blocks: [TextBlock] = []
    /// The size of the picture `blocks` are placed in.
    private(set) var size = CGSize.zero
    private(set) var camera = Camera.State.off
    private(set) var hasTorch = false
    private(set) var torch = false
    /// Nothing has been read yet, or only just.
    private(set) var reading = true
    private(set) var problem: String?
    /// Where the camera has gone since the frame `blocks` are placed in.
    private(set) var motion = Motion()
    /// 1 is what the Camera app starts with.
    private(set) var zoom: CGFloat = 1
    /// A sheet is up: the camera stays on, but its text is not read.
    var resting = false

    let translator = Translator()
    /// Made when first asked for: that takes long enough to hold the screen up (see TranslateView.settled).
    @ObservationIgnored private(set) lazy var source: Camera = {
        let source = Camera()
        source.changed = { [weak self] in
            self?.camera = $0
            if $0 != .running { self?.torch = false }
        }
        source.moved = { [weak self] in
            guard let self else { return }
            latest = $0
            let m = $0.since(base)
            // Nothing to move, or nothing that moves.
            if still == nil, !blocks.isEmpty, m != motion { motion = m }
        }
        return source
    }()
    private var tracker = TextTracker()
    private var translating = false
    /// Which of the camera's runs this is.
    @ObservationIgnored private var run = 0
    private var notBefore = Date.distantPast
    /// The frame the tracker's blocks are placed in, and the last one seen.
    @ObservationIgnored private var base = Motion()
    @ObservationIgnored private var latest = Motion()
    /// The blocks are of what the camera looks at now.
    @ObservationIgnored private var current = false

    // MARK: Camera

    /// Reads what is in front of the camera until cancelled.
    func live() async {
        clear()
        zoom = 1
        run += 1
        let mine = run
        let started = await source.start()
        // One that ends late, its reading still under way, must not stop the camera for the next, already begun.
        defer { if mine == run, started || Task.isCancelled { source.stop(); UIApplication.shared.isIdleTimerDisabled = false } }
        guard started else { return }
        hasTorch = source.hasTorch
        var last = 0, tries = 0, settled = false, paused = false
        /// How often the same view was read again and nothing was new: each time it is left alone for longer.
        var calm = 0, stirred = ContinuousClock.now
        var read: (look: Look, at: ContinuousClock.Instant)?, waiting: ContinuousClock.Instant?
        while !Task.isCancelled {
            if resting != paused {
                paused = resting
                if paused { source.pause() } else { source.goOn(torch: torch); stirred = .now }
            }
            // Left lying on a table, the phone may lock itself as ever, and the camera stops with it.
            let awake = !paused && stirred.duration(to: .now) < .seconds(60)
            if UIApplication.shared.isIdleTimerDisabled != awake { UIApplication.shared.isIdleTimerDisabled = awake }
            guard !paused, let frame = source.frame(after: last), let thumb = frame.thumb else { try? await Task.sleep(for: .milliseconds(paused ? 150 : 50)); continue }
            last = frame.number
            let process = ProcessInfo.processInfo, hot = process.thermalState.rawValue >= ProcessInfo.ThermalState.serious.rawValue
            source.ease(hot || process.isLowPowerModeEnabled)
            // Read once, and then left in peace until the camera looks at something else: nothing on the page stirs, and the device stays cool.
            let look = Look(thumb, motion: frame.motion), alike = read.map { look.likeness(to: $0.look) } ?? 0, same = alike > Self.sameView
            current = same && !blocks.isEmpty
            if !same { calm = 0; stirred = .now }
            if alike < 0.3, !blocks.isEmpty { tracker = TextTracker(); show([]) }
            if same, settled, let read, read.at.duration(to: .now) < .seconds(blocks.isEmpty ? min(15, 3 << calm) : min(60, 10 << calm)) {
                waiting = nil
                try? await Task.sleep(for: .milliseconds(200))
                continue
            }
            // A blurred picture is read wrong. But someone who never holds still gets something too.
            let since = waiting ?? .now
            waiting = since
            guard frame.steady || since.duration(to: .now) > .seconds(1.5) else { try? await Task.sleep(for: .milliseconds(50)); continue }
            waiting = nil
            do {
                let found = try await TextReader.read(frame.image, turn: frame.turn, traditional: translator.source.id == "zh-Hant")
                guard !Task.isCancelled else { return }
                read = (look, .now)
                if frame.image.extent.size != size { tracker = TextTracker(); size = frame.image.extent.size; base = frame.motion }
                // Once more to be sure; what two readings agree on stays.
                tries = same ? tries + 1 : 1
                let knows = tracker.knows(found)
                if settled, same { calm = knows ? min(calm + 1, 3) : 0 }
                settled = same && (knows || tries > 2)
                if !(same && knows) {
                    rebase(frame.motion)
                    tracker.update(found)
                    show(tracker.blocks)
                }
                current = !blocks.isEmpty
                if settled || !blocks.isEmpty { reading = false }
                translateMissing()
            } catch {
                guard !Task.isCancelled else { return }
                fail(error)
                try? await Task.sleep(for: .seconds(1))
            }
            try? await Task.sleep(for: .milliseconds(hot ? 1000 : 100))
        }
    }

    private static let sameView: Float = 0.8

    /// Places everything in another frame, where it looks the same.
    private func rebase(_ to: Motion) {
        let m = to.since(base)
        tracker.move(m)
        blocks = blocks.map { $0.moved(m) }
        (base, motion) = (to, latest.since(to))
    }

    func zoom(to: CGFloat) {
        zoom = min(source.zooms.upperBound, max(source.zooms.lowerBound, to))
        source.zoom(zoom)
    }

    func toggleTorch() { torch.toggle(); source.torch(torch) }

    /// Holds the camera's picture still.
    func freeze() {
        guard let frame = source.frame(after: 0), let image = Self.context.createCGImage(frame.image, from: frame.image.extent) else { return }
        rebase(frame.motion)
        motion = Motion()
        // What was just read needs no second reading: it is there at once. Else what there is stays until it is read.
        still = Still(image: image, frozen: true, script: current ? translator.source.id : nil)
    }

    func resume() { still = nil }

    private static let context = CIContext(options: [.cacheIntermediates: false])

    // MARK: Photo

    func open(_ data: Data) async {
        let image = await Task.detached(priority: .userInitiated) { Self.decode(data) }.value
        guard !Task.isCancelled else { return }
        guard let image else { problem = "This picture can't be opened."; return }
        clear()
        still = Still(image: image, frozen: false)
    }

    func cantOpen() { problem = "This picture can't be opened." }

    /// Turned upright, and no larger than reading needs: a camera's 48 megapixels would take 200 MB.
    private nonisolated static func decode(_ data: Data) -> CGImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: 3072,
        ] as CFDictionary)
    }

    /// Reads the picture standing still.
    func readStill() async {
        guard let still else { return }
        if still.script == translator.source.id { reading = false; translateMissing(); return }
        (reading, problem) = (true, nil)
        let image = CIImage(cgImage: still.image)
        do {
            let found = try await TextReader.read(image, traditional: translator.source.id == "zh-Hant")
            guard !Task.isCancelled, still.id == self.still?.id else { return }
            // What the camera had translated keeps its translation.
            if !still.frozen || image.extent.size != size { tracker = TextTracker() }
            size = image.extent.size
            tracker.update(found)
            self.still?.script = translator.source.id
            show(tracker.blocks)
            reading = false
            translateMissing()
        } catch {
            guard !Task.isCancelled, still.id == self.still?.id else { return }
            reading = false
            fail(error)
        }
    }

    // MARK: Translation

    /// The languages, looked up as they change and until a download that was asked for is in.
    func prepare() async {
        tracker.forgetTranslations()
        show(tracker.blocks)
        await translator.check()
        if translator.state == .ready { Task { await translator.warmUp() } }
        translateMissing()
    }

    func translateMissing() {
        guard translator.state == .ready, !translating, Date.now >= notBefore else { return }
        let wanted = blocks.filter { $0.translated != $0.text }.map(\.text)
        guard !wanted.isEmpty else { return }
        // Seen before: at once, without a moment of the original.
        let known = Dictionary(wanted.compactMap { t in translator.cached(t).map { (t, $0) } }, uniquingKeysWith: { a, _ in a })
        if !known.isEmpty { took(known, of: Array(known.keys)) }
        let rest = wanted.filter { known[$0] == nil }
        guard !rest.isEmpty else { return }
        translating = true
        let pair = translator.pair
        Task {
            do {
                let done = try await translator.translate(rest) { text, translation in took([text: translation], of: [text]) }
                translating = false
                if pair == translator.pair { problem = nil; took(done, of: rest) }
            } catch {
                translating = false
                if pair == translator.pair, translator.state == .ready {
                    problem = "The translation didn't work. Trying again…"
                    notBefore = .now + 3
                    Task { try? await Task.sleep(for: .seconds(3.1)); translateMissing() }
                }
            }
            // What came into view meanwhile, or another language.
            translateMissing()
        }
    }

    private func took(_ done: [String: String], of asked: [String]) {
        tracker.translate(done, asked: asked)
        show(tracker.blocks)
    }

    // MARK: -

    private func show(_ new: [TextBlock]) { if new != blocks { blocks = new } }

    private func clear() {
        tracker = TextTracker()
        (blocks, reading, problem, motion, current) = ([], true, nil, Motion(), false)
    }

    private func fail(_ error: Error) {
        problem = error is TextReader.Problem ? "This device can't read Chinese text in pictures." : "The text couldn't be read. Try again."
    }
}
