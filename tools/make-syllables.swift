// Builds Baobao/Resources/Data/syllables.json, the pinyin chart: every Mandarin syllable and, for each tone, up to three
// characters read that way. Readings are the system's own (a character's usual one), so the zh-CN voice says each
// character as the chart has it. Characters a learner meets first come first: the HSK word list, then GB 2312's common
// level; its rarer level only fills a tone nothing else has.
// Usage: swift tools/make-syllables.swift [path/to/HSK2_0_full.csv]   (default: ../learn-chinese/HSK2_0_full.csv)
import Foundation

let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
let list = CommandLine.arguments.count > 1 ? URL(fileURLWithPath: CommandLine.arguments[1]) : root.appending(path: "../learn-chinese/HSK2_0_full.csv")

let finals = ["a", "ai", "ao", "an", "ang", "o", "ong", "ou", "e", "ei", "en", "eng", "er",
              "i", "ia", "iao", "ie", "iu", "ian", "iang", "in", "ing", "iong",
              "u", "ua", "uo", "uai", "ui", "uan", "un", "uang", "ueng", "ü", "üe", "üan", "ün"]
let initials = ["", "b", "p", "m", "f", "d", "t", "n", "l", "g", "k", "h", "j", "q", "x", "zh", "ch", "sh", "r", "z", "c", "s"]
/// How a final is written with no initial.
let alone = ["i": "yi", "ia": "ya", "iao": "yao", "ie": "ye", "iu": "you", "ian": "yan", "iang": "yang", "in": "yin", "ing": "ying", "iong": "yong",
             "u": "wu", "ua": "wa", "uo": "wo", "uai": "wai", "ui": "wei", "uan": "wan", "un": "wen", "uang": "wang", "ueng": "weng",
             "ü": "yu", "üe": "yue", "üan": "yuan", "ün": "yun"]

/// Spelling → its row and column. Built from the parts, so a spelling can't land in the wrong cell.
var cells: [String: (Int, Int)] = [:]
for (r, i) in initials.enumerated() {
    for (c, f) in finals.enumerated() {
        if ["j", "q", "x"].contains(i) {
            // After j, q and x, u is ü; plain u finals never follow them.
            if f.hasPrefix("u") { continue }
            cells[i + f.replacingOccurrences(of: "ü", with: "u")] = (r, c)
        } else { cells[i.isEmpty ? alone[f] ?? f : i + f] = (r, c) }
    }
}

let tones: [Character: (Character, Int)] = {
    var t: [Character: (Character, Int)] = [:]
    for (plain, marked) in [("a", "āáǎà"), ("e", "ēéěè"), ("i", "īíǐì"), ("o", "ōóǒò"), ("u", "ūúǔù"), ("ü", "ǖǘǚǜ")] {
        for (n, m) in marked.enumerated() { t[m] = (Character(plain), n) }
    }
    return t
}()
/// "méng" → ("meng", 1); no mark is tone index 4, the neutral tone.
func split(_ reading: String) -> (String, Int) {
    var tone = 4
    let plain = reading.precomposedStringWithCanonicalMapping.map { ch -> Character in
        guard let (p, n) = tones[ch] else { return ch }
        tone = n; return p
    }
    return (String(plain), tone)
}

func gb2312(_ rows: ClosedRange<UInt8>) -> [Character] {
    let gb = String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(CFStringEncoding(CFStringEncodings.EUC_CN.rawValue)))
    return rows.flatMap { r in (UInt8(1)...94).compactMap { String(data: Data([r + 0xA0, $0 + 0xA0]), encoding: gb)?.first } }
}
let isHan = { (c: Character) in c.unicodeScalars.allSatisfy { (0x4E00...0x9FFF).contains($0.value) } }
let common = try String(contentsOf: list, encoding: .utf8).filter(isHan) + gb2312(16...55)

/// Parts of characters, and characters the system gives a reading people rarely use.
let skip = Set("丿冂亻氵忄扌艹啜拓翟仆哏")
/// Characters with two everyday readings: the voice may say the other one, so they give way to one with a single reading.
let twoWays = Set("调重还便降卷担朝传弹散炮冲钉恶更冠间将种应尽禁累载扎挣钻着为地得处藏")

var chart: [String: [[Character]]] = [:]
func add(_ c: Character, onlyIfEmpty: Bool) {
    guard !skip.contains(c), let reading = String(c).applyingTransform(.mandarinToLatin, reverse: false) else { return }
    let (plain, tone) = split(reading)
    guard cells[plain] != nil else { return }
    var row = chart[plain] ?? Array(repeating: [], count: 5)
    guard !row[tone].contains(c), row[tone].count < 3, !onlyIfEmpty || row[tone].isEmpty else { return }
    row[tone].append(c)
    chart[plain] = row
}
for c in common where !twoWays.contains(c) { add(c, onlyIfEmpty: false) }
for c in common where twoWays.contains(c) { add(c, onlyIfEmpty: false) }
for c in gb2312(56...87) { add(c, onlyIfEmpty: true) }

struct Syllable: Encodable { let id, initial, final: String; let tones: [String] }
struct Chart: Encodable { let initials, finals: [String]; let syllables: [Syllable] }
let out = chart.sorted { cells[$0.key]! < cells[$1.key]! }.map { id, t in
    Syllable(id: id, initial: initials[cells[id]!.0], final: finals[cells[id]!.1], tones: t.map { String($0) })
}
let encoder = JSONEncoder()
encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
try encoder.encode(Chart(initials: initials, finals: finals, syllables: out)).write(to: root.appending(path: "Baobao/Resources/Data/syllables.json"))
print("\(out.count) syllables, \(out.flatMap { $0.tones.prefix(4) }.filter { !$0.isEmpty }.count) tones")
