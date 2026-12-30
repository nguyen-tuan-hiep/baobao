import SwiftUI

extension Rating {
    /// Baobao's face for each answer.
    var mood: Mood { switch self { case .again: .sad; case .hard: .thinking; case .good: .happy; case .easy: .starry } }
}

/// Baobao reacting to a rating: shakes his head and sighs at Again, cocks it and ponders at Hard, jumps and bounces
/// for Good, and jumps with a spin among sparkles for Easy.
/// The pop-in and the motion run as Core Animation, on the render server: driven from SwiftUI they froze for the
/// moment the answer is saved and the next card drawn, right as he starts to move.
struct RatingReaction: View {
    let rating: Rating
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if rating == .easy && !reduceMotion {
                // shortcut: the sparkles still tick on the main thread, small and only on Easy; move them too if they stutter.
                TimelineView(.animation) { ctx in
                    let t = ctx.date.timeIntervalSinceReferenceDate
                    ZStack {
                        ForEach(0..<3) { i in
                            let a = t * 2.2 + Double(i) * 2.09
                            Glyph("sparkle", size: 14 + CGFloat(i) * 3).foregroundStyle(Palette.streakCore)
                                .offset(x: cos(a) * 52, y: sin(a) * 30 - 18)
                                .opacity(0.6 + 0.4 * sin(t * 6 + Double(i)))
                        }
                    }
                }
            }
            if !reduceMotion && (rating == .easy || rating == .good) { Burst(reach: rating == .easy ? 110 : 80).frame(width: 60, height: 60) }
            Animated(content: MascotMark(mood: rating.mood), motion: reduceMotion ? nil : rating)
        }
        .accessibilityHidden(true)
    }

    /// `tilt` leans him about his feet; `spin` turns him about his middle.
    struct Motion { var x = 0.0, y = 0.0, tilt = 0.0, squash = 0.0, spin = 0.0 }

    /// A motion as a function of time over `duration` seconds.
    struct Clip { let duration: Double; let at: (Double) -> Motion }

    /// What he does first, once: shakes his head at Again, cocks it at Hard, jumps for Good, jumps and spins for Easy.
    /// Ends where `loop` starts, so the two run on without a seam.
    static func intro(_ rating: Rating) -> Clip {
        switch rating {
        case .again:
            // "No, no": three quick shakes that die away, with a slight sag.
            return Clip(duration: 0.55) { t in
                let k = 1 - t / 0.55
                return Motion(x: sin(t * 2 * .pi * 5.5) * 7 * k, tilt: sin(t * 2 * .pi * 5.5) * 6 * k, squash: 0.04 * sin(.pi * t / 0.55))
            }
        case .hard:
            // Cocks his head to one side, overshooting a little.
            return Clip(duration: 0.4) { t in
                let p = t / 0.4
                return Motion(tilt: 8 * (1 - pow(1 - p, 3)) + 3 * sin(.pi * p), squash: 0.03 * sin(.pi * p))
            }
        case .good:
            // Crouch, jump (stretched in the air), land with a squash.
            return Clip(duration: 0.6) { t in
                switch t {
                case ..<0.1: return Motion(squash: 0.08 * t / 0.1)
                case ..<0.45:
                    let p = (t - 0.1) / 0.35, arc: Double = sin(.pi * p)
                    let squash: Double = -0.06 * arc + 0.08 * max(0, 1 - p * 5)
                    return Motion(y: -22 * arc, squash: squash)
                default: let p = (t - 0.45) / 0.15; return Motion(squash: 0.07 * sin(.pi * p))
                }
            }
        case .easy:
            // A higher jump with a full turn at the top, then a squashy landing.
            return Clip(duration: 0.75) { t in
                switch t {
                case ..<0.1: return Motion(squash: 0.08 * t / 0.1)
                case ..<0.6:
                    let p = (t - 0.1) / 0.5, turn: Double = p * p * (3 - 2 * p), arc: Double = sin(.pi * p)
                    let squash: Double = -0.05 * arc + 0.08 * max(0, 1 - p * 5)
                    return Motion(y: -30 * arc, squash: squash, spin: 360 * turn)
                default: let p = (t - 0.6) / 0.15; return Motion(squash: 0.08 * sin(.pi * p))
                }
            }
        }
    }

    /// Then this, over and over until he goes.
    static func loop(_ rating: Rating) -> Clip {
        switch rating {
        case .again:
            // A slow, sad sigh: sinking a little and swaying.
            return Clip(duration: 2.4) { t in
                let w = 2 * .pi * t / 2.4
                return Motion(y: 1.5 * (1 - cos(w)), tilt: 3 * sin(w), squash: 0.025 * (1 - cos(w)))
            }
        case .hard:
            // Head tilted, rocking slowly side to side as he thinks.
            return Clip(duration: 2.2) { t in
                let w = 2 * .pi * t / 2.2
                return Motion(y: -1.5 * sin(2 * w), tilt: 8 * cos(w))
            }
        case .good:
            // Little happy bounces.
            return Clip(duration: 0.6) { t in
                let p = sin(.pi * t / 0.6)
                return Motion(y: -5 * p, squash: -0.03 * p)
            }
        case .easy:
            // Bouncier, with a wiggle.
            return Clip(duration: 0.5) { t in
                let p = sin(.pi * t / 0.5)
                return Motion(y: -9 * p, tilt: 6 * sin(2 * .pi * t / 0.5), squash: -0.04 * p)
            }
        }
    }

    /// Squash, then tilt (both about his feet, the layer's anchor), then spin, then the offset.
    /// `k` scales the distances, for a Baobao other than the 130 pt one the moves were made for.
    static func transform(_ m: Motion, k: Double = 1) -> CATransform3D {
        let squash = CATransform3DMakeScale(1 + m.squash, 1 - m.squash, 1)
        let tilt = CATransform3DMakeRotation(m.tilt * .pi / 180, 0, 0, 1)
        // His middle is about 45 pt above his feet in the 130 pt reaction.
        let mid = 45 * k
        let spin = CATransform3DConcat(CATransform3DConcat(CATransform3DMakeTranslation(0, mid, 0), CATransform3DMakeRotation(m.spin * .pi / 180, 0, 0, 1)),
                                       CATransform3DMakeTranslation(0, -mid, 0))
        return CATransform3DConcat(CATransform3DConcat(CATransform3DConcat(squash, tilt), spin), CATransform3DMakeTranslation(m.x * k, m.y * k, 0))
    }

    /// A clip as a Core Animation transform, sampled finely enough that Easy's turn moves under 10° a step.
    static func keyframes(_ clip: Clip, k: Double = 1) -> CAKeyframeAnimation {
        let steps = max(24, Int(clip.duration * 90))
        let a = CAKeyframeAnimation(keyPath: "transform")
        a.values = (0...steps).map { NSValue(caTransform3D: transform(clip.at(clip.duration * Double($0) / Double(steps)), k: k)) }
        a.duration = clip.duration; a.calculationMode = .linear
        return a
    }

    /// Runs a rating's moves on `layer` (anchored at his feet): its intro once, then its loop until taken off.
    static func play(_ rating: Rating, on layer: CALayer, k: Double = 1) {
        let first = intro(rating), then = keyframes(loop(rating), k: k)
        let start = keyframes(first, k: k)
        start.fillMode = .forwards; start.isRemovedOnCompletion = false
        then.beginTime = layer.convertTime(CACurrentMediaTime(), from: nil) + first.duration
        then.repeatCount = .infinity; then.isRemovedOnCompletion = false
        layer.add(start, forKey: "intro")
        layer.add(then, forKey: "loop")
    }

    /// The mark in a UIKit view: the outer layer pops in, the inner one (anchored at his feet) loops the motion.
    private struct Animated<Content: View>: UIViewRepresentable {
        let content: Content
        let motion: Rating?

        final class Host: UIView {
            let inner: UIView
            /// Kept so the hosted SwiftUI view keeps its controller.
            var controller: UIViewController?
            init(_ inner: UIView) {
                self.inner = inner
                super.init(frame: .zero)
                inner.backgroundColor = .clear
                inner.layer.anchorPoint = CGPoint(x: 0.5, y: 1)
                addSubview(inner)
            }
            required init?(coder: NSCoder) { nil }
            override func layoutSubviews() {
                super.layoutSubviews()
                inner.bounds = bounds
                inner.layer.position = CGPoint(x: bounds.midX, y: bounds.maxY)
            }
        }

        func makeUIView(context: Context) -> Host {
            let hosting = UIHostingController(rootView: content)
            if #available(iOS 16.4, *) { hosting.safeAreaRegions = [] }
            let host = Host(hosting.view)
            host.controller = hosting
            let pop = CASpringAnimation(keyPath: "transform.scale")
            (pop.fromValue, pop.toValue) = (0.3, 1)
            // SwiftUI's .spring(response: 0.3, dampingFraction: 0.55).
            pop.mass = 1; pop.stiffness = pow(2 * .pi / 0.3, 2); pop.damping = 0.55 * 2 * sqrt(pop.stiffness)
            pop.duration = pop.settlingDuration
            let fade = CABasicAnimation(keyPath: "opacity")
            (fade.fromValue, fade.toValue, fade.duration) = (0, 1, 0.15)
            host.layer.add(pop, forKey: "pop"); host.layer.add(fade, forKey: "fade")
            if let motion { RatingReaction.play(motion, on: host.inner.layer) }
            return host
        }

        func updateUIView(_ host: Host, context: Context) {}
    }
}
