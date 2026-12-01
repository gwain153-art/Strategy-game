import Foundation

/// Key/value store for the game's saves, kept as one JSON file in Application
/// Support. Unlike web storage, iOS never clears this behind your back.
final class SaveStore {
    private var data: [String: String]
    private let fileURL: URL

    init() {
        let fm = FileManager.default
        let dir = (fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                   ?? fm.temporaryDirectory).appendingPathComponent("FieldCommand", isDirectory: true)
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("storage.json")
        if let raw = try? Data(contentsOf: fileURL),
           let dict = try? JSONSerialization.jsonObject(with: raw) as? [String: String] {
            data = dict
        } else {
            data = [:]
        }
    }

    /// Everything saved so far, as a JSON object literal for the bridge script.
    func seedJSON() -> String {
        guard let raw = try? JSONSerialization.data(withJSONObject: data),
              let text = String(data: raw, encoding: .utf8) else { return "{}" }
        // U+2028/2029 are legal in JSON but can break older JS parsers.
        return text.replacingOccurrences(of: "\u{2028}", with: "\\u2028")
                   .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
    }

    func set(_ key: String, _ value: String) {
        data[key] = value
        flush()
    }

    func remove(_ key: String) {
        guard data.removeValue(forKey: key) != nil else { return }
        flush()
    }

    /// Written straight away, not on a background queue: saves are small and
    /// the important one happens as iOS is suspending the app.
    private func flush() {
        guard let raw = try? JSONSerialization.data(withJSONObject: data) else { return }
        try? raw.write(to: fileURL, options: .atomic)
    }
}
