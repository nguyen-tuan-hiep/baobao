import Foundation

// The course, radical and pronunciation content, exported from the web app by tools/export-data.mjs.

struct Word: Codable, Identifiable, Hashable {
    let id, hanzi, pinyin, pos, meaning: String
    let emoji: String?
}

struct Lesson: Codable, Identifiable, Hashable {
    let id: String
    let number: Int
    let title, titlePinyin, titleEn: String
    /// HSK 2.0 levels 4–6 come in two books ("HSK 4A", "HSK 4B").
    let volume: String?
    let words: [Word]
}

struct Book: Codable, Identifiable, Hashable {
    let version: String
    let level: Int
    let textbook: String
    let lessons: [Lesson]
    var id: String { "\(version)-\(level)" }
}

struct RadicalGroup: Codable, Identifiable, Hashable { let id, label: String }

struct Radical: Codable, Identifiable, Hashable {
    let form: String
    let full: String?
    let pinyin, meaning, group, note: String
    var id: String { form }
}

struct RadicalChar: Identifiable, Hashable {
    let char, pinyin, meaning, other: String
    var id: String { char }
}

struct ToneGuide: Codable, Identifiable, Hashable {
    let tone: Int
    let label, mark, pinyin, say, direction, caution: String
    var id: Int { tone }
}

struct TonePair: Codable, Identifiable, Hashable {
    let tones: [Int]
    let hanzi, pinyin, meaning: String
    var id: String { hanzi }
}

struct Sound: Codable, Identifiable, Hashable {
    let id, group, kind, label, pinyin, say, approximate, mouth, caution: String
}

struct SoundGroup: Codable, Identifiable, Hashable { let id, title: String }

enum HSKVersion: String, CaseIterable, Identifiable {
    case v2 = "2.0", v3 = "3.0"
    var id: String { rawValue }
    var label: String { "HSK \(rawValue)" }
    var levels: String { self == .v2 ? "6 levels" : "4 levels" }
    /// Word and lesson ids start with this, so progress is kept apart per version.
    var prefix: String { self == .v2 ? "hsk2-" : "hsk3-" }
}

enum Catalog {
    static let books: [Book] = load("courses")
    static let radicalGroups: [RadicalGroup] = radicalFile.groups
    static let radicals: [Radical] = radicalFile.radicals
    static let radicalChars: [String: [RadicalChar]] = {
        let rows: [String: [[String]]] = load("radicalChars")
        return rows.mapValues { $0.map { RadicalChar(char: $0[0], pinyin: $0[1], meaning: $0[2], other: $0[3]) } }
    }()
    static let tones = pronunciation.tones
    static let tonePairs = pronunciation.tonePairs
    static let sounds = pronunciation.sounds
    static let soundGroups = pronunciation.groups

    static func books(_ version: HSKVersion) -> [Book] { books.filter { $0.version == version.rawValue } }

    /// Every word with the lesson and book it belongs to, for the review deck and search.
    static let wordIndex: [String: (word: Word, lesson: Lesson, book: Book)] = {
        var index: [String: (word: Word, lesson: Lesson, book: Book)] = [:]
        for book in books { for lesson in book.lessons { for word in lesson.words { index[word.id] = (word, lesson, book) } } }
        return index
    }()

    private struct RadicalFile: Codable { let groups: [RadicalGroup]; let radicals: [Radical] }
    private struct PronunciationFile: Codable { let tones: [ToneGuide]; let tonePairs: [TonePair]; let sounds: [Sound]; let groups: [SoundGroup] }
    private static let radicalFile: RadicalFile = load("radicals")
    private static let pronunciation: PronunciationFile = load("pronunciation")

    // The files ship inside the app, so a decode failure is a build mistake, not a runtime condition.
    private static func load<T: Decodable>(_ name: String) -> T {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else { fatalError("Missing \(name).json in the app bundle") }
        do { return try JSONDecoder().decode(T.self, from: Data(contentsOf: url)) } catch { fatalError("Bad \(name).json: \(error)") }
    }
}
