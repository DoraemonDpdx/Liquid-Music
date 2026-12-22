import Foundation

/// Spells lyrics in Latin letters, on this Mac.
public enum Romanizer {
    /// One entry per line, `nil` where the line is already in Latin letters.
    public static func romanize(_ lines: [String]) -> [String?] {
        // Kanji alone looks like Chinese, so the whole song decides.
        let isJapanese = lines.contains { uses([0x3040...0x30FF], in: $0) }
        return lines.map { line in
            guard line.unicodeScalars.contains(where: { $0.properties.isAlphabetic && !isLatin($0) }) else { return nil }
            let result = isJapanese ? japanese(line) : uses([0x0900...0x097F, 0x0A00...0x0AFF], in: line) ? indic(line) : plain(line)
            return result == line ? nil : result
        }
    }

    /// Checks scalars, since one visible character can combine several.
    private static func uses(_ blocks: [ClosedRange<UInt32>], in text: String) -> Bool {
        text.unicodeScalars.contains { scalar in blocks.contains { $0.contains(scalar.value) } }
    }

    private static func isLatin(_ scalar: Unicode.Scalar) -> Bool {
        scalar.value < 0x250 || (0x1E00...0x1EFF).contains(scalar.value)
    }

    private static func plain(_ text: String) -> String {
        text.applyingTransform(.toLatin, reverse: false)?.applyingTransform(.stripDiacritics, reverse: false) ?? text
    }

    /// Devanagari, Gurmukhi, and Gujarati, spelled the way people type them: "dil", not "dila".
    private static func indic(_ text: String) -> String {
        guard var latin = text.applyingTransform(.toLatin, reverse: false)?.precomposedStringWithCanonicalMapping else { return text }
        // The short vowel every consonant carries is silent at the end of a word.
        latin = latin.replacing(/(\p{L}{2,})a(?!\p{L}|\p{M})/) { String($0.output.1) }
        for (letters, spelling) in [
            ("ch", "\u{1}"), ("c", "ch"), ("\u{1}", "chh"), ("ś", "sh"), ("ṣ", "sh"),
            ("ṁ", "n"), ("ṃ", "n"), ("m\u{0310}", "n"), ("r\u{0325}", "ri"), ("ē", "e"), ("ō", "o"),
        ] { latin = latin.replacing(letters, with: spelling) }
        return latin.applyingTransform(.stripDiacritics, reverse: false) ?? latin
    }

    /// Particles that sound different from their spelling.
    private static let particles = ["は": "wa", "へ": "e", "を": "o"]

    private static func japanese(_ text: String) -> String {
        let source = text as CFString
        let tokenizer = CFStringTokenizerCreate(
            nil, source, CFRange(location: 0, length: CFStringGetLength(source)),
            kCFStringTokenizerUnitWordBoundary, Locale(identifier: "ja") as CFLocale
        )
        var words: [String] = []
        while !CFStringTokenizerAdvanceToNextToken(tokenizer).isEmpty {
            let range = CFStringTokenizerGetCurrentTokenRange(tokenizer)
            let original = (text as NSString).substring(with: NSRange(location: range.location, length: range.length))
            let latin = CFStringTokenizerCopyCurrentTokenAttribute(tokenizer, kCFStringTokenizerAttributeLatinTranscription) as? String
            let word = (latin ?? original).trimmingCharacters(in: .whitespaces)
            guard !word.isEmpty else { continue }
            if let last = words.last, last.hasSuffix("~tsu"), let first = word.first {
                // A small っ doubles the consonant after it, even across a word break: "datta".
                words[words.count - 1] = last.dropLast(4) + (first == "c" ? "t" : String(first)) + word
            } else {
                words.append(particles[original] ?? word)
            }
        }
        return words.joined(separator: " ").replacing("~tsu", with: "")
    }
}
