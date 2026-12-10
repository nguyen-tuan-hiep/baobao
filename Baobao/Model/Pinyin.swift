import Foundation

enum Pinyin {
    /// Typed pinyin with tone digits as marks: "ni3hao3" → "nǐhǎo", "nv3" → "nǚ"; 5 or 0 is the neutral tone. As the web's numbersToMarks.
    /// A digit marks the letters just before it; with no tone typed in between ("xiexie4"), the last vowel group takes it.
    static func marked(_ text: String) -> String {
        #if DEBUG
        _ = checked
        #endif
        return mark(text)
    }

    /// Whether a typed answer is the word's pinyin, as marks: case, spaces, apostrophes and punctuation aside ("nǐ hǎo" = "nǐhǎo"; tones count).
    static func same(_ typed: String, _ pinyin: String) -> Bool {
        let a = plain(mark(typed)), b = plain(pinyin)
        return !a.isEmpty && a == b
    }

    private static func plain(_ s: String) -> String {
        s.lowercased().replacingOccurrences(of: "u:", with: "ü").replacingOccurrences(of: "v", with: "ü")
            .precomposedStringWithCanonicalMapping
            .filter { !$0.isWhitespace && !$0.isPunctuation && $0 != "’" }
    }

    private static let marks: [Character: [Character]] = [
        "a": ["ā", "á", "ǎ", "à"], "e": ["ē", "é", "ě", "è"], "i": ["ī", "í", "ǐ", "ì"],
        "o": ["ō", "ó", "ǒ", "ò"], "u": ["ū", "ú", "ǔ", "ù"], "ü": ["ǖ", "ǘ", "ǚ", "ǜ"],
    ]

    private static func mark(_ text: String) -> String {
        var out: [Character] = []
        for ch in text {
            guard let tone = ch.wholeNumberValue, tone <= 5 else { out.append(ch); continue }
            // The plain letters just typed (v and u: for ü).
            var start = out.endIndex
            while start > 0, "abcdefghijklmnopqrstuvwxyzü:".contains(out[start - 1]) { start -= 1 }
            guard start < out.endIndex else { out.append(ch); continue }
            var syl = String(out[start...]).replacingOccurrences(of: "u:", with: "ü").replacingOccurrences(of: "v", with: "ü")
            let chars = Array(syl)
            // The last vowel group: a or e takes the mark, then the o of "ou", else the last vowel.
            if (1...4).contains(tone), let end = chars.lastIndex(where: { marks[$0] != nil }) {
                var first = end
                while first > 0, marks[chars[first - 1]] != nil { first -= 1 }
                let group = chars[first...end]
                let at = group.firstIndex(where: { $0 == "a" || $0 == "e" })
                    ?? (String(group).contains("ou") ? group.firstIndex(of: "o") : nil) ?? end
                var marked = chars
                marked[at] = marks[chars[at]]![tone - 1]
                syl = String(marked)
            }
            out.replaceSubrange(start..., with: syl)
        }
        return String(out)
    }

    #if DEBUG
    private static let checked: Void = {
        for (typed, want) in [("ni3hao3", "nǐhǎo"), ("ni3 hao3", "nǐ hǎo"), ("xiexie4", "xiexiè"), ("xie4xie", "xièxie"), ("liu2", "liú"), ("gou3", "gǒu"),
                              ("nv3", "nǚ"), ("lu:4", "lǜ"), ("zhong1guo2", "zhōngguó"), ("ma5", "ma"), ("dian3r", "diǎnr"), ("3", "3"), ("nǐhao3", "nǐhǎo")] {
            assert(mark(typed) == want, "Pinyin.marked(\(typed)) = \(mark(typed)), want \(want)")
        }
        assert(same("ni3 hao3", "nǐ hǎo") && same("nǐhǎo", "nǐ hǎo") && same("Xi'an", "Xī'ān") == false && same("xi1'an1", "Xī'ān"))
        assert(!same("ni hao", "nǐ hǎo") && !same("", "") && same("lv4se4", "lǜsè") && same("duì bu qǐ", "duìbuqǐ"))
    }()
    #endif
}
