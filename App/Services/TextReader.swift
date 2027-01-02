import CoreImage
import Foundation
import Vision

/// Reads the Chinese in a picture, on the device (Apple Vision). The rest of Live Translate only knows the blocks it returns.
enum TextReader {
    enum Problem: Error { case unsupported }

    /// The accurate level is the only one that reads Chinese.
    private static func request(traditional: Bool) throws -> RecognizeTextRequest {
        var r = RecognizeTextRequest()
        r.recognitionLevel = .accurate
        // Its corrections are for languages with spaces and spelling.
        r.usesLanguageCorrection = false
        let can = r.supportedRecognitionLanguages
        // The first is the script it settles on when a character could be either.
        let want = (traditional ? ["zh-Hant", "zh-Hans"] : ["zh-Hans", "zh-Hant"]) + ["en-US"]
        r.recognitionLanguages = want.map { Locale.Language(identifier: $0) }.compactMap { w in
            can.first { $0.languageCode == w.languageCode && $0.script == w.script }
        }
        guard r.recognitionLanguages.contains(where: { $0.languageCode == .chinese }) else { throw Problem.unsupported }
        return r
    }

    /// `turn` is how far clockwise the picture must be turned for its text to stand up, when the phone is held on its side;
    /// the blocks come back in the picture as it is.
    static func read(_ picture: CIImage, turn: Int = 0, traditional: Bool) async throws -> [TextBlock] {
        let orientation: CGImagePropertyOrientation = switch turn { case 90: .right; case 180: .down; case 270: .left; default: .up }
        let size = picture.extent.size, upright = turn % 180 == 0 ? size : CGSize(width: size.height, height: size.width)
        let found = try await request(traditional: traditional).perform(on: picture, orientation: orientation)
        let lines = found.compactMap { o -> TextLine? in
            guard let best = o.topCandidates(1).first, best.confidence >= 0.3 else { return nil }
            // From Vision's bottom left corner to the top left one.
            func point(_ p: NormalizedPoint) -> CGPoint { CGPoint(x: p.x * upright.width, y: (1 - p.y) * upright.height) }
            let a = point(o.topLeft), b = point(o.topRight), c = point(o.bottomRight), d = point(o.bottomLeft)
            return TextLine(text: best.string, box: TextBox(center: CGPoint(x: (a.x + b.x + c.x + d.x) / 4, y: (a.y + b.y + c.y + d.y) / 4),
                                                            size: CGSize(width: hypot(b.x - a.x, b.y - a.y), height: hypot(d.x - a.x, d.y - a.y)),
                                                            angle: atan2(b.y - a.y, b.x - a.x)), confidence: best.confidence)
        }
        var blocks = TextBlock.group(lines)
        guard !blocks.isEmpty, !Task.isCancelled else { return [] }
        let paper = Paper(picture)
        for i in blocks.indices {
            blocks[i].box = blocks[i].box.turnedBack(turn, in: size)
            blocks[i].paper = paper.color(around: blocks[i])
        }
        return blocks
    }

    private static let context = CIContext(options: [.cacheIntermediates: false])

    /// A thumbnail to take the colour behind a text from.
    private struct Paper {
        private let width: Int, height: Int, scale: CGFloat, bytes: [UInt8]

        init(_ picture: CIImage) {
            let size = picture.extent.size
            scale = 240 / max(size.width, size.height, 1)
            width = max(1, Int(size.width * scale)); height = max(1, Int(size.height * scale))
            var b = [UInt8](repeating: 255, count: width * height * 4)
            let small = picture.transformed(by: CGAffineTransform(scaleX: scale, y: scale).translatedBy(x: 0 - picture.extent.minX, y: 0 - picture.extent.minY))
            TextReader.context.render(small, toBitmap: &b, rowBytes: width * 4, bounds: CGRect(x: 0, y: 0, width: width, height: height),
                                      format: .RGBA8, colorSpace: CGColorSpace(name: CGColorSpace.sRGB))
            bytes = b
        }

        /// The middle one, by brightness, of the colours just outside the block: a letter or a line next to it doesn't change it.
        func color(around block: TextBlock) -> SIMD3<Float> {
            let box = block.box, out = block.lineHeight * 0.12, c = cos(box.angle), s = sin(box.angle)
            let w = box.size.width / 2 + out, h = box.size.height / 2 + out
            var found: [SIMD3<Float>] = []
            for k in stride(from: CGFloat(-1), through: 1, by: 0.25) {
                for (x, y) in [(w * k, 0 - h), (w * k, h), (0 - w, h * k), (w, h * k)] as [(CGFloat, CGFloat)] {
                    let px = Int((box.center.x + x * c - y * s) * scale), py = Int((box.center.y + x * s + y * c) * scale)
                    guard px >= 0, py >= 0, px < width, py < height else { continue }
                    let i = (py * width + px) * 4
                    found.append(SIMD3(Float(bytes[i]), Float(bytes[i + 1]), Float(bytes[i + 2])) / 255)
                }
            }
            guard !found.isEmpty else { return SIMD3(repeating: 1) }
            return found.sorted { $0.brightness < $1.brightness }[found.count / 2]
        }
    }
}

extension SIMD3<Float> {
    /// How bright a colour looks, 0 to 1.
    var brightness: Float { x * 0.299 + y * 0.587 + z * 0.114 }
}
