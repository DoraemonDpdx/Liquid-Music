import Foundation

/// Reads TTML, the format word-timed lyrics come in.
///
/// Words are `<span begin end>` inside a `<p>` line. Whitespace between spans separates words;
/// spans that touch are syllables of one word.
final class TTMLParser: NSObject, XMLParserDelegate {
    private struct Span { let start: TimeInterval?; let end: TimeInterval?; let isSkipped: Bool }
    private struct Piece { var text: String; let start: TimeInterval?; let end: TimeInterval? }

    private var lines: [Lyrics.Line] = []
    private var lineStart: TimeInterval?
    private var isInLine = false
    private var spans: [Span] = []
    private var pieces: [Piece] = []

    static func lines(in document: String) -> [Lyrics.Line] {
        let reader = TTMLParser()
        let parser = XMLParser(data: Data(document.utf8))
        parser.delegate = reader
        // A document cut short still has good lines before the cut.
        parser.parse()
        return reader.lines
    }

    func parser(
        _ parser: XMLParser, didStartElement name: String, namespaceURI: String?,
        qualifiedName: String?, attributes: [String: String]
    ) {
        switch name {
        case "p":
            isInLine = true
            lineStart = attributes["begin"].flatMap(Self.seconds)
            pieces = []
            spans = []
        case "span" where isInLine:
            // Translations and transliterations repeat the line in another form.
            let role = attributes["ttm:role"] ?? ""
            let isSkipped = role.hasPrefix("x-") && role != "x-bg" || spans.last?.isSkipped == true
            spans.append(Span(
                start: attributes["begin"].flatMap(Self.seconds), end: attributes["end"].flatMap(Self.seconds),
                isSkipped: isSkipped
            ))
            // Backing vocals follow the line without a space of their own.
            pieces.append(Piece(text: role == "x-bg" ? " " : "", start: nil, end: nil))
        case "br" where isInLine:
            pieces.append(Piece(text: " ", start: nil, end: nil))
        default: break
        }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        guard isInLine, spans.last?.isSkipped != true else { return }
        let span = spans.last
        if let last = pieces.indices.last, pieces[last].start == span?.start, pieces[last].end == span?.end {
            pieces[last].text += string
        } else {
            pieces.append(Piece(text: string, start: span?.start, end: span?.end))
        }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        switch name {
        case "span" where isInLine:
            _ = spans.popLast()
            pieces.append(Piece(text: "", start: spans.last?.start, end: spans.last?.end))
        case "p":
            isInLine = false
            if let line = finishedLine() { lines.append(line) }
        default: break
        }
    }

    private func finishedLine() -> Lyrics.Line? {
        var words: [Lyrics.Word] = []
        var text = ""
        for piece in pieces {
            let collapsed = piece.text.replacing(/\s+/, with: " ")
            guard !collapsed.isEmpty else { continue }
            let isBlank = collapsed == " "
            if isBlank || collapsed.hasPrefix(" "), !text.isEmpty, !text.hasSuffix(" ") {
                text += " "
                if let last = words.indices.last { words[last].text += " " }
            }
            guard !isBlank else { continue }
            let body = collapsed.hasPrefix(" ") ? String(collapsed.dropFirst()) : collapsed
            text += body
            if let start = piece.start, let end = piece.end, end >= start {
                words.append(Lyrics.Word(text: body, start: start, end: end))
            } else if let last = words.indices.last {
                words[last].text += body
            }
        }
        text = text.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return nil }
        // Partly timed lines would lose text when drawn word by word.
        let isComplete = words.map(\.text).joined().trimmingCharacters(in: .whitespaces) == text
        return Lyrics.Line(text: text, start: lineStart ?? words.first?.start, words: isComplete ? words : [])
    }

    /// "27.395", "2:30.140", "1:02:03", "12.5s", or "500ms".
    static func seconds(_ text: String) -> TimeInterval? {
        if text.hasSuffix("ms") { return Double(text.dropLast(2)).map { $0 / 1000 } }
        let parts = (text.hasSuffix("s") ? text.dropLast() : text[...]).split(separator: ":").map { Double($0) }
        guard !parts.isEmpty, !parts.contains(nil) else { return nil }
        return parts.reduce(0) { $0 * 60 + ($1 ?? 0) }
    }
}

/// Reads LRC: `[mm:ss.xx]text`, one line each.
enum LRCParser {
    static func lines(in document: String) -> [Lyrics.Line] {
        document.split(whereSeparator: \.isNewline).flatMap { row -> [Lyrics.Line] in
            var rest = row[...]
            var starts: [TimeInterval] = []
            while let match = rest.prefixMatch(of: /\[(\d+):(\d+(?:\.\d+)?)\]/) {
                starts.append((Double(match.1) ?? 0) * 60 + (Double(match.2) ?? 0))
                rest = rest[match.range.upperBound...]
            }
            let text = rest.replacing(/<\d+:\d+(?:\.\d+)?>/, with: "").trimmingCharacters(in: .whitespaces)
            return starts.map { Lyrics.Line(text: text, start: $0) }
        }
        .sorted { ($0.start ?? 0) < ($1.start ?? 0) }
    }
}
