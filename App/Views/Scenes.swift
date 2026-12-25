import SwiftUI

/// Each level's landmark: a picture in the asset catalog, named after its book.
enum Landscape: String {
    case temple = "scene-hsk1"      // Temple of Heaven
    case valley = "scene-hsk2"      // Jiuzhaigou
    case garden = "scene-hsk3"      // a Suzhou garden
    case potala = "scene-hsk4a"     // Potala Palace
    case pillars = "scene-hsk4b"    // Zhangjiajie
    case peaks = "scene-hsk5a"      // Huangshan
    case wall = "scene-hsk5b"       // the Great Wall
    case pearl = "scene-hsk6a"      // Shanghai
    case city = "scene-hsk6b"       // the Forbidden City

    /// A book's scene ("4A").
    static func level(_ book: String) -> Landscape {
        ["1": .temple, "2": .valley, "3": .garden, "4A": .potala, "4B": .pillars, "5A": .peaks, "5B": .wall, "6A": .pearl, "6B": .city][book] ?? .temple
    }

    /// The level's colour: one even run from teal round to amber, so the nine books read as a set. In OKLCH all have about the
    /// same lightness (0.73) and strength, 31° of hue apart. The run leaves out green: that means done. Each picture's sky is drawn in it.
    var sky: UInt32 {
        switch self {
        case .temple: 0x03c3a8
        case .valley: 0x08bdd2
        case .garden: 0x29b2ff
        case .potala: 0x88a1ff
        case .pillars: 0xbc8bff
        case .peaks: 0xe877d7
        case .wall: 0xff719b
        case .pearl: 0xff7b5a
        case .city: 0xf7981a
        }
    }

    var picture: Image { Image(rawValue) }
}

/// A level's landmark as a small picture: the one colourful thing on its row or card.
struct Landmark: View {
    let scene: Landscape
    var size: CGFloat = 48
    var body: some View {
        scene.picture
            .resizable()
            .frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size * 0.27, style: .continuous))
            .accessibilityHidden(true)
    }
}
