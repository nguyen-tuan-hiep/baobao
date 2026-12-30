import SwiftUI

/// Pixel art, in cells: drawn from rows of letters, or made out of flat art.
enum PixelArt {
    private static let colors: [Character: UInt32] = [
        "k": 0x4a4a52, "e": 0x1f1410, "w": 0xeaf4fb, "s": 0xb7d0ee, "c": 0xf6e3b8,
        "r": 0xd8433a, "R": 0xa82a24, "o": 0xf08a24, "O": 0xc9651a, "y": 0xffc83d, "Y": 0xd99a1e,
        "g": 0x4f9a4a, "G": 0x2f6b35, "d": 0x173f7d, "b": 0x4585e6, "p": 0x6a45a8, "P": 0x432a73, "n": 0x9a5a2a, "t": 0x9aa3b2, "T": 0x6f7889, "i": 0xff9dbb,
    ]

    /// A cell for each letter `colors` knows, or for each # in `ink`.
    static func cells(_ ctx: GraphicsContext, _ rows: ArraySlice<String>, x: CGFloat, y: CGFloat, cell: CGFloat, ink: UInt32? = nil, scene: Bool = false) {
        for (j, row) in rows.enumerated() {
            // Neighbours of one colour are painted as one box.
            var i = 0, rest = row[...]
            while let ch = rest.first {
                let after = rest.drop { $0 == ch }, n = rest.count - after.count
                if let hex = ink.flatMap({ ch == "#" ? $0 : nil }) ?? colors[ch] {
                    ctx.fill(Path(CGRect(x: x + CGFloat(i) * cell, y: y + CGFloat(j) * cell, width: CGFloat(n) * cell + 0.3, height: cell + 0.3)), with: .color(scene ? .scene(hex) : Color(hex: hex)))
                }
                i += n; rest = after
            }
        }
    }

    /// Writing small enough to need every pixel put by hand: a font is mush at this size.
    static let words: [String: [String]] = [
        "你好": [
            "..#..#.......#.........", "..#..#.......#...#####.", ".#..######.#####.....#.", ".#..#....#...#.#....#..", "##.#..#.#...#..#...#...", ".#....#.....#..#...#...",
            ".#..#.#.#...#.#.#######", ".#..#.#..#...##....#...", ".#.#..#..#...##....#...", ".#....#.....#..#...#...", ".#...##....#.....##....",
        ],
        "大": ["..#..", "#####", "..#..", ".#.#.", "#...#"], "人": ["..#..", "..#..", "..#..", ".#.#.", "#...#"], "中": ["..#..", "#####", "#.#.#", "#####", "..#.."],
        "ā": ["#####", ".....", ".###.", "....#", ".####", "#...#", ".####"], "á": ["...#.", "..#..", ".###.", "....#", ".####", "#...#", ".####"],
        "ǎ": [".#.#.", "..#..", ".###.", "....#", ".####", "#...#", ".####"], "à": [".#...", "..#..", ".###.", "....#", ".####", "#...#", ".####"],
        "z": ["####", "..#.", ".#..", "####"], "Z": ["#####", "...#.", "..#..", ".#...", "#####"],
    ]

    /// How many samples of the flat drawing go into a cell, each way.
    static let samples = 4

    /// Flat art as pixel art: each cell takes the colour most of its samples have, so edges stay hard and no colours are mixed.
    static func pixelated(_ image: CGImage) -> CGImage? {
        let w = image.width, h = image.height, s = samples, columns = w / s, rows = h / s
        var from = [UInt32](repeating: 0, count: w * h), to = [UInt32](repeating: 0, count: columns * rows)
        let space = CGColorSpace(name: CGColorSpace.sRGB)!, info = CGImageAlphaInfo.premultipliedLast.rawValue
        guard columns > 0, rows > 0, let read = CGContext(data: &from, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space, bitmapInfo: info) else { return nil }
        read.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        read.flush()
        // Straight at the memory, and a cell of one colour (nearly all are) taken as it is: this runs for every frame of a
        // mascot's film, on the main thread, and held up whatever was moving on the page.
        from.withUnsafeBufferPointer { from in
            for row in 0..<rows {
                for column in 0..<columns {
                    let corner = row * s * w + column * s
                    var best = from[corner], plain = true, y = 0
                    while y < s, plain {
                        var x = 0
                        while x < s { if from[corner + y * w + x] != best { plain = false }; x += 1 }
                        y += 1
                    }
                    if !plain {
                        var most = 0
                        for a in 0..<s * s {
                            let c = from[corner + a / s * w + a % s]
                            var n = 0
                            for b in 0..<s * s where from[corner + b / s * w + b % s] == c { n += 1 }
                            if n > most { most = n; best = c }
                        }
                    }
                    to[row * columns + column] = best
                }
            }
        }
        return CGContext(data: &to, width: columns, height: rows, bitsPerComponent: 8, bytesPerRow: columns * 4, space: space, bitmapInfo: info)?.makeImage()
    }
}
