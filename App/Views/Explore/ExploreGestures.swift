import SwiftUI

struct MapGestures: UIViewRepresentable {
    let bounds: CGRect
    let model: MapModel
    func makeUIView(context: Context) -> MapScroll { MapScroll(land: bounds, model: model) }
    func updateUIView(_ view: MapScroll, context: Context) {}
}

/// An empty scroll view over the map, for the system's own drag, pinch, momentum and bounce. One point of its content is a
/// kilometre, so its zoom is the camera's scale; it reaches past its edges by half the screen, so any place can come to
/// the middle and the country never leaves the screen.
final class MapScroll: UIScrollView, UIScrollViewDelegate {
    private let land: CGRect
    private let model: MapModel
    private let ground = UIView()
    private var laid = CGSize.zero
    private var stale = false
    /// The scale of the last overview, and when the map was last laid out from nothing.
    private var whole: CGFloat = 0, landed: CFTimeInterval = 0
    private var flight: (link: CADisplayLink, from: MapCamera, to: MapCamera, start: CFTimeInterval, time: CFTimeInterval)?

    init(land: CGRect, model: MapModel) {
        self.land = land
        self.model = model
        super.init(frame: .zero)
        model.scroll = self
        delegate = self
        ground.frame.size = land.size
        // Touches come to the scroll view itself.
        ground.isUserInteractionEnabled = false
        addSubview(ground)
        contentSize = land.size
        contentInsetAdjustmentBehavior = .never
        showsVerticalScrollIndicator = false; showsHorizontalScrollIndicator = false
        alwaysBounceVertical = true; alwaysBounceHorizontal = true
        // Springing back from a zoom is animated by the system out of the camera's sight.
        bouncesZoom = false
        scrollsToTop = false
        maximumZoomScale = MapLabels.closest
        let twice = UITapGestureRecognizer(target: self, action: #selector(tappedTwice))
        twice.numberOfTapsRequired = 2
        addGestureRecognizer(twice)
        // Doesn't wait for `twice` to fail: what is under the finger answers at once.
        addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped)))
    }
    required init?(coder: NSCoder) { fatalError() }

    /// The whole country, clear of the bars.
    var overview: MapCamera { view(of: land, margin: 12) }
    func view(of box: CGRect, margin: CGFloat) -> MapCamera {
        let room = bounds.inset(by: safeAreaInsets).insetBy(dx: margin, dy: margin)
        let fit = min(room.width / box.width, room.height / box.height)
        return camera(on: CGPoint(x: box.midX, y: box.midY), scale: min(maximumZoomScale, max(fit, 0.01)))
    }
    /// With a place in the middle of what the sidebar leaves in sight.
    func camera(on p: CGPoint, scale: CGFloat) -> MapCamera {
        MapCamera(center: CGPoint(x: p.x - (safeAreaInsets.left - safeAreaInsets.right) / 2 / scale, y: p.y), scale: scale, size: bounds.size)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard stale || bounds.size != laid, bounds.width > 0, bounds.height > 0 else { return }
        let before = laid == .zero ? model.left : model.camera, all = before.map { laid != .zero && $0.scale <= whole * 1.001 } ?? true
        if bounds.size == laid, CACurrentMediaTime() - landed > 0.3 {
            // The sidebar came or went. The map runs on under it and stands still; only the overview moves to the room there is.
            stale = false
            whole = overview.scale
            if whole < minimumZoomScale { (minimumZoomScale, model.floor) = (whole, whole) }
            if all { fly(to: overview) }
        } else {
            // A turned or resized window keeps the same place in its middle, and the overview stays the overview.
            land(at: all ? overview : before!)
        }
    }
    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        stale = true
        setNeedsLayout()
    }

    private func land(at camera: MapCamera) {
        laid = bounds.size
        stale = false
        contentInset = UIEdgeInsets(top: laid.height / 2, left: laid.width / 2, bottom: laid.height / 2, right: laid.width / 2)
        (whole, landed) = (overview.scale, CACurrentMediaTime())
        minimumZoomScale = whole
        model.floor = minimumZoomScale
        place(camera)
    }
    private func place(_ c: MapCamera) {
        zoomScale = min(maximumZoomScale, max(minimumZoomScale, c.scale))
        contentOffset = CGPoint(x: (min(land.maxX, max(land.minX, c.center.x)) - land.minX) * zoomScale - bounds.width / 2,
                                y: (min(land.maxY, max(land.minY, c.center.y)) - land.minY) * zoomScale - bounds.height / 2)
        report()
    }
    private func report() {
        guard laid.width > 0 else { return }
        let now = MapCamera(center: CGPoint(x: land.minX + (contentOffset.x + bounds.width / 2) / zoomScale,
                                            y: land.minY + (contentOffset.y + bounds.height / 2) / zoomScale), scale: zoomScale, size: bounds.size)
        if now != model.camera { model.camera = now }
    }

    // MARK: Moving there on its own

    func zoom(_ by: CGFloat, about p: CGPoint) {
        guard let now = flight?.to ?? model.camera else { return }
        fly(to: now.zoomed(to: min(maximumZoomScale, max(minimumZoomScale, now.scale * by)), about: p))
    }
    func fly(to: MapCamera, time: CFTimeInterval = 0.45) {
        guard let from = model.camera else { return }
        stopFlying()
        setContentOffset(contentOffset, animated: false) // ends a drag's momentum
        if UIAccessibility.isReduceMotionEnabled { return place(to) }
        let link = CADisplayLink(target: self, selector: #selector(fly(_:)))
        flight = (link, from, to, CACurrentMediaTime(), time)
        link.add(to: .main, forMode: .common)
    }
    @objc private func fly(_ link: CADisplayLink) {
        guard let f = flight else { return link.invalidate() }
        let t = min(1, (link.targetTimestamp - f.start) / f.time)
        if t >= 1 { stopFlying() }
        place(f.from.toward(f.to, t * t * (3 - 2 * t)))
    }
    private func stopFlying() { flight?.link.invalidate(); flight = nil }

    // MARK: Touch

    @objc private func tapped(_ tap: UITapGestureRecognizer) {
        let p = tap.location(in: self)
        model.tapped(CGPoint(x: p.x - bounds.minX, y: p.y - bounds.minY))
    }
    @objc private func tappedTwice(_ tap: UITapGestureRecognizer) {
        model.unchoose()
        let p = tap.location(in: self)
        zoom(2.2, about: CGPoint(x: p.x - bounds.minX, y: p.y - bounds.minY))
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // The second of two taps goes on from where the first's zoom was heading.
        if (touches.first?.tapCount ?? 1) < 2 { stopFlying() }
        super.touchesBegan(touches, with: event)
    }
    func viewForZooming(in scrollView: UIScrollView) -> UIView? { ground }
    func scrollViewDidScroll(_ scrollView: UIScrollView) { report() }
    func scrollViewDidZoom(_ scrollView: UIScrollView) { report() }
    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) { stopFlying() }
    func scrollViewWillBeginZooming(_ scrollView: UIScrollView, with view: UIView?) { stopFlying() }
    func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {
        if UIAccessibility.isReduceMotionEnabled { targetContentOffset.pointee = contentOffset }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window == nil { stopFlying() }
    }
}
