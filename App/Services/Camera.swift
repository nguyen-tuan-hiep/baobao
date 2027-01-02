import AVFoundation
import CoreImage
import os

/// The camera on the back, for Live Translate. Its picture goes straight to the preview; whoever reads the frames takes the
/// latest one when ready, so a slow reader never holds the picture up and frames never pile up.
final class Camera: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, @unchecked Sendable {
    enum State: Equatable { case off, running, denied, unavailable, interrupted(String) }
    struct Frame: @unchecked Sendable {
        /// As shown. Turned only when it is used: the camera turning every frame is work for nothing.
        let image: CIImage
        fileprivate let pixels: CVPixelBuffer, angle: Int
        var thumb: Thumb? { Thumb(pixels, angle: angle) }
        /// How far clockwise its text must be turned to stand up, with the phone held on its side.
        let turn: Int
        let number: Int
        /// Where the camera had gone by then, since it started.
        let motion: Motion
        /// Sharp enough to read: the camera neither moves nor looks for its focus.
        let steady: Bool
    }

    let session = AVCaptureSession()
    /// Told of every change, on the main thread.
    @MainActor var changed: ((State) -> Void)?
    /// Told with every frame, on the main thread, where the camera has gone.
    @MainActor var moved: ((Motion) -> Void)?
    @MainActor private(set) var hasTorch = false
    /// How far it zooms, where 1 is what the Camera app starts with.
    @MainActor private(set) var zooms: ClosedRange<CGFloat> = 1...1

    /// Everything done to the session: starting it takes long enough to hold the screen up.
    private let queue = DispatchQueue(label: "baobao.camera", qos: .userInitiated)
    private let frames = DispatchQueue(label: "baobao.camera.frames", qos: .userInitiated)
    private let output = AVCaptureVideoDataOutput()
    private let latest = OSAllocatedUnfairLock<(frame: Frame?, turn: Int, angle: Int, count: Int, easy: Bool)>(uncheckedState: (nil, 0, 0, 0, false))
    // On `queue` only.
    private var device: AVCaptureDevice?
    private var wanted = false
    private var zoomed: CGFloat = 1
    private var fps: Int?
    // On `frames` only.
    private var follower = MotionFollower()
    private var told = Motion()
    private var pace = 0
    // On the main thread only.
    @MainActor private var layer: AVCaptureVideoPreviewLayer?
    @MainActor private var started: AVCaptureDevice?
    @MainActor private var coordinator: AVCaptureDevice.RotationCoordinator?
    @MainActor private var watches: [NSKeyValueObservation] = []
    private var notes: [NSObjectProtocol] = []

    override init() {
        super.init()
        let center = NotificationCenter.default
        notes = [
            center.addObserver(forName: AVCaptureSession.wasInterruptedNotification, object: session, queue: nil) { [weak self] note in
                let reason = (note.userInfo?[AVCaptureSessionInterruptionReasonKey] as? Int).flatMap(AVCaptureSession.InterruptionReason.init)
                switch reason {
                // Comes back by itself with the app.
                case .videoDeviceNotAvailableInBackground: break
                case .videoDeviceNotAvailableWithMultipleForegroundApps: self?.tell(.interrupted("The camera needs the whole screen. Close the other app beside Baobao."))
                case .videoDeviceNotAvailableDueToSystemPressure: self?.tell(.interrupted("The device is too warm for the camera. Let it cool down a little."))
                default: self?.tell(.interrupted("Another app is using the camera."))
                }
            },
            center.addObserver(forName: AVCaptureSession.interruptionEndedNotification, object: session, queue: nil) { [weak self] _ in
                guard let self else { return }
                queue.async { if self.wanted { self.tell(.running) } }
            },
            center.addObserver(forName: AVCaptureSession.runtimeErrorNotification, object: session, queue: nil) { [weak self] _ in
                guard let self else { return }
                queue.async {
                    guard self.wanted else { return }
                    self.run()
                    self.tell(self.session.isRunning ? .running : .interrupted("The camera stopped. Open Live Translate again."))
                }
            },
        ]
    }

    deinit { notes.forEach(NotificationCenter.default.removeObserver) }

    private func tell(_ state: State) { Task { @MainActor in self.changed?(state) } }

    /// Starts the picture, asking for the camera the first time; false if there is none to be had.
    @MainActor func start() async -> Bool {
        // Before the permission: a device without a camera shouldn't ask for one.
        guard Self.find() != nil else { changed?(.unavailable); return false }
        guard await AVCaptureDevice.requestAccess(for: .video) else { changed?(.denied); return false }
        guard !Task.isCancelled else { return false }
        let found: AVCaptureDevice? = await withCheckedContinuation { done in
            queue.async {
                self.wanted = true
                self.setUp()
                self.zoomed = 1
                if self.device != nil { self.run() }
                done.resume(returning: self.device)
            }
        }
        guard !Task.isCancelled else { return false }
        guard let found else { changed?(.unavailable); return false }
        (started, hasTorch) = (found, found.hasTorch)
        let usual = Self.usual(found)
        zooms = found.minAvailableVideoZoomFactor / usual ... max(1, min(10, found.maxAvailableVideoZoomFactor / usual))
        follow(found)
        changed?(.running)
        return true
    }

    func stop() {
        queue.async {
            self.wanted = false
            // Turns the light off too.
            if self.session.isRunning { self.session.stopRunning() }
            self.latest.withLockUnchecked { $0.frame = nil }
        }
        tell(.off)
    }

    /// The zoom and the pace go in once it runs: starting may put the camera back to its own, the widest lens at 30 frames.
    private func run() {
        if !session.isRunning { session.startRunning() }
        zoomNow(zoomed)
        if let fps { paceNow(fps) }
    }

    /// Lets the camera rest while something lies over its picture, which stays as it was.
    func pause() {
        queue.async { if self.session.isRunning { self.session.stopRunning() } }
    }

    func goOn(torch: Bool) {
        queue.async { if self.wanted, self.device != nil { self.run() } }
        if torch { self.torch(true) }
    }

    /// Fewer frames throughout: the device is warm, or saves its battery.
    func ease(_ on: Bool) { latest.withLockUnchecked { $0.easy = on } }

    /// How many frames a second the camera takes. Everything follows from it: its own work, the preview, and the glass over it.
    private func setPace(_ fps: Int) { queue.async { self.fps = fps; self.paceNow(fps) } }

    private func paceNow(_ fps: Int) {
        guard let d = device, d.activeFormat.videoSupportedFrameRateRanges.contains(where: { $0.minFrameRate <= Double(fps) && $0.maxFrameRate >= Double(fps) }),
              (try? d.lockForConfiguration()) != nil else { return }
        defer { d.unlockForConfiguration() }
        let one = CMTime(value: 1, timescale: CMTimeScale(fps))
        // The shortest may never be longer than the longest.
        if one > d.activeVideoMaxFrameDuration { d.activeVideoMaxFrameDuration = one; d.activeVideoMinFrameDuration = one }
        else { d.activeVideoMinFrameDuration = one; d.activeVideoMaxFrameDuration = one }
        // The same at any pace, so the picture doesn't get brighter or darker as it changes.
        d.activeMaxExposureDuration = max(d.activeFormat.minExposureDuration, min(d.activeFormat.maxExposureDuration, CMTime(value: 1, timescale: 24)))
    }

    /// The last frame, if it is a newer one than `number`.
    func frame(after number: Int) -> Frame? { latest.withLockUnchecked { $0.frame.flatMap { $0.number > number ? $0 : nil } } }

    func torch(_ on: Bool) {
        queue.async {
            guard let d = self.device, d.hasTorch, d.isTorchAvailable, (try? d.lockForConfiguration()) != nil else { return }
            // Half is plenty for a page, and the lamp is what heats most.
            if on { try? d.setTorchModeOn(level: 0.5) } else { d.torchMode = .off }
            d.unlockForConfiguration()
        }
    }

    func zoom(_ to: CGFloat) { queue.async { self.zoomNow(to) } }

    private func zoomNow(_ to: CGFloat) {
        zoomed = to
        guard let d = device, (try? d.lockForConfiguration()) != nil else { return }
        d.videoZoomFactor = min(d.maxAvailableVideoZoomFactor, max(d.minAvailableVideoZoomFactor, to * Self.usual(d)))
        d.unlockForConfiguration()
    }

    // MARK: Setting up

    /// Its own 1 is the widest lens, half the size of what the Camera app shows.
    private static func usual(_ d: AVCaptureDevice) -> CGFloat { d.displayVideoZoomFactorMultiplier > 0 ? 1 / d.displayVideoZoomFactorMultiplier : 1 }

    /// The camera that is several in one comes first: close to a page it changes to the lens that can focus there.
    private static func find() -> AVCaptureDevice? {
        let types: [AVCaptureDevice.DeviceType] = [.builtInTripleCamera, .builtInDualWideCamera, .builtInWideAngleCamera]
        return types.lazy.compactMap { AVCaptureDevice.default($0, for: .video, position: .back) }.first
    }

    private func setUp() {
        guard device == nil, let d = Self.find(), let input = try? AVCaptureDeviceInput(device: d) else { return }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        // Small print needs the pixels; more than this only makes reading slower.
        session.sessionPreset = session.canSetSessionPreset(.hd1920x1080) ? .hd1920x1080 : .high
        output.alwaysDiscardsLateVideoFrames = true
        // As the camera makes them, brightness apart from colour.
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
        output.setSampleBufferDelegate(self, queue: frames)
        guard session.canAddInput(input), session.canAddOutput(output) else { return }
        session.addInput(input); session.addOutput(output)
        // Beside another app on an iPad.
        if session.isMultitaskingCameraAccessSupported { session.isMultitaskingCameraAccessEnabled = true }
        device = d
    }

    // MARK: Turning with the device

    @MainActor func attach(_ layer: AVCaptureVideoPreviewLayer) {
        self.layer = layer
        layer.session = session
        layer.videoGravity = .resizeAspectFill
        // A new preview, as on coming back from a photo.
        coordinator = nil
        if let started { follow(started) }
    }

    /// Keeps the picture upright on the screen, and the frames just as they are shown, so a place in one is a place in the other.
    @MainActor private func follow(_ device: AVCaptureDevice) {
        guard coordinator == nil, let layer else { return }
        let c = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: layer)
        coordinator = c
        let apply: @Sendable () -> Void = { [weak self] in Task { @MainActor in self?.turned() } }
        watches = [c.observe(\.videoRotationAngleForHorizonLevelPreview) { _, _ in apply() }, c.observe(\.videoRotationAngleForHorizonLevelCapture) { _, _ in apply() }]
        turned()
    }

    @MainActor private func turned() {
        guard let c = coordinator else { return }
        let shown = c.videoRotationAngleForHorizonLevelPreview, level = c.videoRotationAngleForHorizonLevelCapture
        if let p = layer?.connection, p.isVideoRotationAngleSupported(shown) { p.videoRotationAngle = shown }
        latest.withLockUnchecked {
            $0.turn = (Int((level - shown).rounded()) % 360 + 360) % 360
            $0.angle = (Int(shown.rounded()) % 360 + 360) % 360
        }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let (angle, easy) = latest.withLockUnchecked { ($0.angle, $0.easy) }
        let image = CIImage(cvPixelBuffer: pixels).oriented(angle == 90 ? .right : angle == 180 ? .down : angle == 270 ? .left : .up)
        let device = (connection.inputPorts.first?.input as? AVCaptureDeviceInput)?.device, time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
        let motion = follower.next(pixels, angle: angle, full: image.extent.size, zoom: device?.videoZoomFactor ?? 1, at: time)
        let still = time - follower.rested, steady = still > 0.25 && device?.isAdjustingFocus != true
        latest.withLockUnchecked { $0.count += 1; $0.frame = Frame(image: image, pixels: pixels, angle: angle, turn: $0.turn, number: $0.count, motion: motion, steady: steady) }
        if motion != told { told = motion; Task { @MainActor in self.moved?(motion) } }
        // A picture that stands still looks the same with half the frames; the first move brings them back.
        let fps = easy || still > 3 ? 15 : 24
        if fps != pace { pace = fps; setPace(fps) }
    }
}
