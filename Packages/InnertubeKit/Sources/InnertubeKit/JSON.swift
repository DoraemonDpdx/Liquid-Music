import Foundation

/// A forgiving view over Innertube's deeply nested, frequently changing JSON.
/// Every lookup is optional-chaining by design: a missing key yields an empty value.
struct JSON {
    let raw: Any?

    init(_ raw: Any?) { self.raw = raw }

    init(data: Data) throws {
        raw = try JSONSerialization.jsonObject(with: data)
    }

    subscript(key: String) -> JSON { JSON((raw as? [String: Any])?[key]) }

    subscript(index: Int) -> JSON {
        guard let list = raw as? [Any], list.indices.contains(index) else { return JSON(nil) }
        return JSON(list[index])
    }

    var exists: Bool { raw != nil }
    var array: [JSON] { (raw as? [Any])?.map(JSON.init) ?? [] }
    var string: String? { raw as? String }
    var bool: Bool? { raw as? Bool }
    var double: Double? { (raw as? NSNumber)?.doubleValue ?? string.flatMap(Double.init) }

    /// `{ runs: [{ text }] }` or `{ simpleText }`, flattened.
    var text: String? {
        if let simple = self["simpleText"].string { return simple }
        let joined = self["runs"].array.compactMap { $0["text"].string }.joined()
        return joined.isEmpty ? nil : joined
    }

    /// The single `(name, body)` of a renderer wrapper such as `{ "musicShelfRenderer": {…} }`.
    var renderer: (name: String, body: JSON)? {
        guard let object = raw as? [String: Any],
              let key = object.keys.first(where: { $0.hasSuffix("Renderer") }) else { return nil }
        return (key, JSON(object[key]))
    }

    /// Depth-first search for the first value stored under `key`.
    func firstDescendant(_ key: String) -> JSON? {
        if let object = raw as? [String: Any] {
            if let hit = object[key] { return JSON(hit) }
            for value in object.values {
                if let hit = JSON(value).firstDescendant(key) { return hit }
            }
        } else if let list = raw as? [Any] {
            for value in list {
                if let hit = JSON(value).firstDescendant(key) { return hit }
            }
        }
        return nil
    }
}
