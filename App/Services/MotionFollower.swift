import Accelerate
import CoreImage
import Vision

/// Sees from one frame to the next how the camera's picture has shifted, in a few milliseconds: reading the text takes a hundred
/// times that, and the translations have to stay on it meanwhile.
struct MotionFollower {
    /// As shown: it rests while the picture only trembles.
    private(set) var motion = Motion()
    /// Since when the picture has stood still, or nearly.
    private(set) var rested: TimeInterval = 0
    private var exact = Motion()
    private var size = CGSize.zero
    private var zoom: CGFloat = 1
    private var looked: TimeInterval = 0
    /// The frame the next ones are compared with. Not always the one before: a slow drift is less than a pixel from one to the next.
    private var key: (image: CGImage, motion: Motion, time: TimeInterval)?
    private var last = CGVector.zero

    /// `full` is the frame's size as shown.
    mutating func next(_ frame: CVPixelBuffer, angle: Int, full: CGSize, zoom now: CGFloat, at time: TimeInterval) -> Motion {
        let zoomed = abs(now / zoom - 1) > 0.001 || full != size
        // Held still: ten looks a second are enough to see it move again, and keep the device cool.
        if !zoomed, time - rested > 0.7, time - looked < 0.09 { return motion }
        looked = time
        guard let thumb = Thumb(frame, angle: angle), let small = thumb.image else { return motion }
        let scale = thumb.scale
        if zoomed {
            if full == size {
                let c = CGPoint(x: size.width / 2, y: size.height / 2)
                (exact, motion) = (exact.zoomed(now / zoom, about: c), motion.zoomed(now / zoom, about: c))
            }
            (size, zoom, key, rested) = (full, now, nil, time)
        }
        guard let from = key else { renew(small, time); return motion }
        let request = VNTranslationalImageRegistrationRequest(targetedCGImage: small)
        try? VNImageRequestHandler(cgImage: from.image).perform([request])
        guard let t = (request.results?.first as? VNImageTranslationAlignmentObservation)?.alignmentTransform else { renew(small, time); return motion }
        // It says how to lay the new one on the old, from the bottom left corner.
        let shift = CGVector(dx: -t.tx / scale, dy: t.ty / scale), step = hypot(shift.dx - last.dx, shift.dy - last.dy)
        // Its steps are a few pixels wide; anything more is a hand that moves.
        if step > size.width * 0.01 { rested = time }
        // No hand moves that far in a thirtieth of a second: a blank wall, or something else in view.
        guard step < size.width * 0.12 else { renew(small, time); return motion }
        last = shift
        exact = from.motion.shifted(shift.dx, shift.dy)
        let off = CGVector(dx: exact.x - motion.x, dy: exact.y - motion.y), far = hypot(off.dx, off.dy)
        if far > 1.3 / scale {
            let k: CGFloat = far < 2.5 / scale ? 0.5 : 1
            motion.x += off.dx * k; motion.y += off.dy * k
        }
        if hypot(shift.dx, shift.dy) > size.width * 0.15 || time - from.time > 1 { renew(small, time) }
        return motion
    }

    private mutating func renew(_ image: CGImage, _ time: TimeInterval) { (key, last) = ((image, exact, time), .zero) }
}

/// The camera's picture small and grey, upright: taken straight from the brightness it holds already, without waking the GPU.
struct Thumb {
    let width: Int, height: Int, bytes: [UInt8]
    /// Its size against the picture's.
    let scale: CGFloat

    /// `angle` is how far clockwise the picture is turned to be shown.
    init?(_ pixels: CVPixelBuffer, angle: Int) {
        CVPixelBufferLockBaseAddress(pixels, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixels, .readOnly) }
        guard CVPixelBufferGetPlaneCount(pixels) > 0, let base = CVPixelBufferGetBaseAddressOfPlane(pixels, 0) else { return nil }
        let w = CVPixelBufferGetWidthOfPlane(pixels, 0), h = CVPixelBufferGetHeightOfPlane(pixels, 0)
        let onSide = angle % 180 != 0
        // 270 wide as shown: on larger ones Vision lost the shift.
        scale = min(1, 270 / CGFloat(onSide ? h : w))
        let sw = Int(CGFloat(w) * scale), sh = Int(CGFloat(h) * scale)
        var from = vImage_Buffer(data: base, height: vImagePixelCount(h), width: vImagePixelCount(w), rowBytes: CVPixelBufferGetBytesPerRowOfPlane(pixels, 0))
        var small = [UInt8](repeating: 0, count: sw * sh), turned = small
        let (tw, th) = onSide ? (sh, sw) : (sw, sh)
        let done = small.withUnsafeMutableBytes { s in
            turned.withUnsafeMutableBytes { t in
                var a = vImage_Buffer(data: s.baseAddress, height: vImagePixelCount(sh), width: vImagePixelCount(sw), rowBytes: sw)
                var b = vImage_Buffer(data: t.baseAddress, height: vImagePixelCount(th), width: vImagePixelCount(tw), rowBytes: tw)
                return vImageScale_Planar8(&from, &a, nil, vImage_Flags(kvImageNoFlags)) == kvImageNoError
                    // vImage counts quarter turns the other way round.
                    && vImageRotate90_Planar8(&a, &b, UInt8((4 - angle / 90) % 4), 0, vImage_Flags(kvImageNoFlags)) == kvImageNoError
            }
        }
        guard done else { return nil }
        (width, height, bytes) = (tw, th, turned)
    }

    var image: CGImage? {
        CGDataProvider(data: Data(bytes) as CFData).flatMap {
            CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(),
                    bitmapInfo: [], provider: $0, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
        }
    }
}

/// A frame at a glance, a few thousand grey cells: tells whether the camera still looks at what was read, for next to nothing.
struct Look {
    private let width: Int, height: Int, cell: CGFloat, cells: [Float]
    private let motion: Motion

    init(_ thumb: Thumb, motion: Motion) {
        self.motion = motion
        let n = max(1, max(thumb.width, thumb.height) / 120)
        cell = CGFloat(n) / thumb.scale
        width = thumb.width / n; height = thumb.height / n
        var cells = [Float](repeating: 0, count: width * height)
        for y in 0..<height * n { for x in 0..<width * n { cells[y / n * width + x / n] += Float(thumb.bytes[y * thumb.width + x]) } }
        self.cells = cells.map { $0 / Float(n * n) }
    }

    /// How alike the two are where they show the same place, up to 1; 0 if one shows much that the other doesn't.
    func likeness(to old: Look) -> Float {
        let m = motion.since(old.motion)
        guard width == old.width, height == old.height, abs(m.scale - 1) < 0.1 else { return 0 }
        var n: Float = 0, a: Float = 0, b: Float = 0, aa: Float = 0, bb: Float = 0, ab: Float = 0
        for y in 0..<height {
            let v = Int((((CGFloat(y) + 0.5) * cell - m.y) / m.scale / cell - 0.5).rounded())
            guard v >= 0, v < height else { continue }
            for x in 0..<width {
                let u = Int((((CGFloat(x) + 0.5) * cell - m.x) / m.scale / cell - 0.5).rounded())
                guard u >= 0, u < width else { continue }
                let p = cells[y * width + x], q = old.cells[v * width + u]
                n += 1; a += p; b += q; aa += p * p; bb += q * q; ab += p * q
            }
        }
        guard n > Float(width * height) * 0.85 else { return 0 }
        let va = aa / n - a / n * a / n, vb = bb / n - b / n * b / n
        // Two blank walls.
        if va < 4, vb < 4 { return 1 }
        return (ab / n - a / n * b / n) / max(1, (va * vb).squareRoot())
    }
}
