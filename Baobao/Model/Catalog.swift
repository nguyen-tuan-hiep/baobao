import Foundation
import UIKit

// The course: one file per textbook in Resources/Data (hsk1.json, hsk2.json, hsk4a.json, …), read by Catalog.books.
// The radical and pronunciation content, exported from the web app by tools/export-data.mjs.

struct Word: Codable, Identifiable, Hashable {
    let id, hanzi, pinyin, pos, meaning: String
    let emoji: String?
}

struct Lesson: Codable, Identifiable, Hashable {
    let id: String
    let number: Int
    let title: String
    let titlePinyin: String
    /// The title in Vietnamese; empty where the textbook has none.
    let translation: String
    let words: [Word]
    /// Names of people, places and brands: shown apart from the new words, not studied or counted.
    let properNouns: [Word]
}

/// One textbook: a level, or one volume of a level split in two (HSK 4A, 4B).
struct Book: Codable, Identifiable, Hashable {
    let level: Int
    /// "A" or "B" for a split level, else empty.
    let volume: String
    let textbook: String
    let lessons: [Lesson]
    var id: String { "3.0-\(level)\(volume)" }
    /// "HSK 1", "HSK 4A".
    var name: String { "HSK \(level)\(volume)" }
    var scene: Landscape { .level("\(level)\(volume)") }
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

struct Sound: Codable, Identifiable, Hashable {
    let id, group, kind, label, pinyin, say, approximate, mouth, caution: String
}

/// A syllable of the pinyin chart (syllables.json, made by tools/make-syllables.swift).
struct Syllable: Codable, Identifiable, Hashable {
    /// The syllable as written, without its tone; `initial` is "" when it starts with the final.
    let id, initial, final: String
    /// Up to three characters for each of the four tones, then the neutral one; "" where no character has that tone.
    let tones: [String]
    /// The syllable with a tone's mark; 5 is the neutral tone.
    func marked(_ tone: Int) -> String { Pinyin.marked("\(id)\(tone)") }

    /// Whether typed text finds it: the start of its letters ("zh", "lv"), with a tone if one is typed ("zhang3", "zhǎng"), or a character.
    func matches(_ text: String) -> Bool {
        let t = text.lowercased().filter { !$0.isWhitespace }.replacingOccurrences(of: "v", with: "ü").precomposedStringWithCanonicalMapping
        if tones.contains(where: { $0.contains(t) }) { return true }
        if t.allSatisfy({ "abcdefghijklmnopqrstuvwxyzü".contains($0) }) { return id.hasPrefix(t) }
        // A finished syllable when typed with a digit; with a mark it may still be growing.
        let digit = t.last?.isNumber == true, q = Pinyin.marked(t)
        return (1...5).contains { tone in
            !tones[tone - 1].isEmpty && (digit ? t == "\(id)\(tone)" : tone < 5 && marked(tone).hasPrefix(q))
        }
    }

    #if DEBUG
    static func selfCheck() {
        func found(_ q: String) -> [String] { Catalog.syllables.filter { $0.matches(q) }.map(\.id) }
        assert(found("zhang3") == ["zhang"] && found("zhǎng") == ["zhang"] && found("lv") == ["lü", "lüe"] && found("梦") == ["meng"])
        assert(found("me4").isEmpty && found("me5") == ["me"] && found("xyz").isEmpty)
        assert(Catalog.syllables.allSatisfy { $0.tones.count == 5 && $0.tones.contains { !$0.isEmpty } })
    }
    #endif
}

struct SoundGroup: Codable, Identifiable, Hashable { let id, title: String }

enum Catalog {
    /// Word and lesson ids start with this (HSK 3.0); progress from the old HSK 2.0 course had "hsk2-" and is left out.
    static let prefix = "hsk3-"
    static let books: [Book] = loadBooks()
    /// The textbooks of the course as they come out; those without their hsk*.json yet show as "Coming soon".
    static let planned = ["1", "2", "3", "4A", "4B", "5A", "5B", "6A", "6B"]
    static var comingSoon: [String] { planned.filter { p in !books.contains { "\($0.level)\($0.volume)" == p } } }
    static let radicalGroups: [RadicalGroup] = radicalFile.groups
    static let radicals: [Radical] = radicalFile.radicals
    static let radicalChars: [String: [RadicalChar]] = {
        let rows: [String: [[String]]] = load("radicalChars")
        // Only characters the course's books use (words and proper nouns): radicalChars.json covers a wider word
        // list, so a new book's characters show up once its JSON is added.
        let inCourse = Set(books.flatMap(\.lessons).flatMap { $0.words + $0.properNouns }.flatMap { $0.hanzi.map(String.init) })
        return rows.mapValues { $0.filter { inCourse.contains($0[0]) }.map { RadicalChar(char: $0[0], pinyin: $0[1], meaning: $0[2], other: $0[3]) } }
    }()
    static let tones = pronunciation.tones
    static let sounds = pronunciation.sounds
    static let soundGroups = pronunciation.groups
    static let initials = syllableFile.initials
    static let finals = syllableFile.finals
    static let syllables = syllableFile.syllables

    /// Every word with the lesson and book it belongs to, for the review deck and search.
    static let wordIndex: [String: (word: Word, lesson: Lesson, book: Book)] = {
        var index: [String: (word: Word, lesson: Lesson, book: Book)] = [:]
        for book in books { for lesson in book.lessons { for word in lesson.words { index[word.id] = (word, lesson, book) } } }
        return index
    }()

    private struct BookFile: Decodable {
        struct Lesson: Decodable { let title: String; let titlePinyin, titleVi: String?; let words: [Word]; let properNouns: [Word]? }
        struct Word: Decodable { let hanzi, pinyin, meaning: String; let pos, emoji: String? }
        let title: String
        let lessons: [Lesson]
    }

    /// Every hsk<level>[volume].json in the bundle, one book each, as the textbooks are; a split level's volumes (4a, 4b)
    /// number their lessons on. Ids are hsk3-<level>-<lesson>-<index>, as the progress already saved (and the web app) has them,
    /// so a word keeps its progress only while it keeps its place in its lesson.
    private static func loadBooks() -> [Book] {
        let names = (Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? [])
            .map { $0.deletingPathExtension().lastPathComponent }
            .compactMap { name in name.wholeMatch(of: /hsk(\d+)([a-z]?)/).map { (name: name, level: Int($0.1)!, volume: String($0.2)) } }
            .sorted { ($0.level, $0.volume) < ($1.level, $1.volume) }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        var numbered: [Int: Int] = [:]  // lessons so far in each level
        return names.map { file in
            let level = file.level
            let book: BookFile = load(file.name, decoder)
            var lessons: [Lesson] = []
            for l in book.lessons {
                let number = numbered[level, default: 0] + 1
                numbered[level] = number
                let id = String(format: "hsk3-%d-%02d", level, number)
                func word(_ w: BookFile.Word, _ wid: String) -> Word {
                    precondition(!w.hanzi.isEmpty && !w.meaning.isEmpty, "\(file.name).json: a word in \(l.title) has no hanzi or meaning")
                    return Word(id: wid, hanzi: w.hanzi, pinyin: w.pinyin, pos: w.pos ?? "", meaning: w.meaning, emoji: w.emoji)
                }
                lessons.append(Lesson(id: id, number: number, title: l.title, titlePinyin: l.titlePinyin ?? "", translation: l.titleVi ?? "",
                                      words: l.words.enumerated().map { word($1, "\(id)-\($0)") },
                                      properNouns: (l.properNouns ?? []).enumerated().map { word($1, "\(id)-p\($0)") }))
            }
            return Book(level: level, volume: file.volume.uppercased(), textbook: book.title, lessons: lessons)
        }
    }

    private struct RadicalFile: Codable { let groups: [RadicalGroup]; let radicals: [Radical] }
    private struct PronunciationFile: Codable { let tones: [ToneGuide]; let sounds: [Sound]; let groups: [SoundGroup] }
    private struct SyllableFile: Codable { let initials, finals: [String]; let syllables: [Syllable] }
    private static let syllableFile: SyllableFile = load("syllables")
    private static let radicalFile: RadicalFile = load("radicals")
    private static let pronunciation: PronunciationFile = load("pronunciation")

    // The files ship inside the app, so a decode failure is a build mistake, not a runtime condition.
    private static func load<T: Decodable>(_ name: String, _ decoder: JSONDecoder = JSONDecoder()) -> T {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else { fatalError("Missing \(name).json in the app bundle") }
        do { return try decoder.decode(T.self, from: Data(contentsOf: url)) } catch { fatalError("Bad \(name).json: \(error)") }
    }
}
