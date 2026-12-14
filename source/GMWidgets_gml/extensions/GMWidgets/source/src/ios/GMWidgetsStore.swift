// Shared by the game (the GMWidgets library) and the widget target: the same file is compiled into both.
// The two programs meet in the app group's folder: gmwidgets/kind_<id>.json = the scene, shown_<id> = the look a background
// button chose, taps/<time>.json = taps the game hasn't heard of, images/<name>.png.

import ActivityKit
import Foundation

struct GMWidgetsStore {
    let folder: URL

    /// The settings the build wrote into the Info.plist of the game and of the widget target
    static func setting(_ key: String) -> String { Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "" }
    static var group: String { setting("GMWidgetsAppGroup") }
    static var scheme: String { setting("GMWidgetsScheme") }
    /// Darwin notification: "there is a new tap"
    static var tapSignal: String { group + ".gmwidgets.tap" }

    /// nil when the app group is missing from the signature
    init?() {
        guard !Self.group.isEmpty, let base = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Self.group) else { return nil }
        folder = base.appendingPathComponent("gmwidgets", isDirectory: true)
        for sub in ["images", "taps"] {
            try? FileManager.default.createDirectory(at: folder.appendingPathComponent(sub), withIntermediateDirectories: true)
        }
    }

    static func safe(_ name: String) -> String {
        String(name.map { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "_" || $0 == "-") ? $0 : "_" })
    }
    func sceneFile(_ kind: String) -> URL { folder.appendingPathComponent("kind_" + Self.safe(kind) + ".json") }
    func shownFile(_ kind: String) -> URL { folder.appendingPathComponent("shown_" + Self.safe(kind)) }
    func imageFile(_ name: String) -> URL { folder.appendingPathComponent("images/" + Self.safe(name) + ".png") }

    /// Readable while the phone is locked: a lock screen widget may be drawn then
    func write(_ data: Data, to file: URL) -> Bool {
        do { try data.write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication]); return true } catch { return false }
    }

    func scene(_ kind: String) -> [String: Any]? {
        guard let d = try? Data(contentsOf: sceneFile(kind)) else { return nil }
        return try? JSONSerialization.jsonObject(with: d) as? [String: Any]
    }
    func shown(_ kind: String) -> String { (try? String(contentsOf: shownFile(kind), encoding: .utf8)) ?? "" }

    // ---- taps: one file each, so that two programs can write at the same time ----

    func addTap(source: String, kind: String, action: String, data: String, background: Bool) {
        let now = Date().timeIntervalSince1970
        let tap: [String: Any] = ["source": source, "kind": kind, "action": action, "data": data, "time": now,
                                  "background": background ? 1 : 0, "launched": 0]
        guard let d = try? JSONSerialization.data(withJSONObject: tap) else { return }
        let name = String(format: "%017.6f_%@.json", now, UUID().uuidString)
        _ = write(d, to: folder.appendingPathComponent("taps/" + name))
    }
    func takeTaps() -> [String] {
        let dir = folder.appendingPathComponent("taps")
        let names = ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []).filter { $0.hasSuffix(".json") }.sorted()
        return names.compactMap { name in
            let f = dir.appendingPathComponent(name)
            defer { try? FileManager.default.removeItem(at: f) }
            return try? String(contentsOf: f, encoding: .utf8)
        }
    }
}

/// What a Live Activity carries. The game and the widget target need the same type; a push from a server fills ContentState.
@available(iOS 16.1, *)
struct GMWidgetsAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        /// The scene as JSON, or "z:" + base64 of its raw DEFLATE data
        var scene: String
    }
    var name: String
}

enum GMWidgetsPack {
    static func pack(_ text: String) -> String {
        guard text.utf8.count > 1200, let z = try? (Data(text.utf8) as NSData).compressed(using: .zlib) else { return text }
        return "z:" + (z as Data).base64EncodedString()
    }
    static func unpack(_ text: String) -> [String: Any]? {
        var d = Data(text.utf8)
        if text.hasPrefix("z:") {
            guard let z = Data(base64Encoded: String(text.dropFirst(2))), let p = try? (z as NSData).decompressed(using: .zlib) else { return nil }
            d = p as Data
        }
        return try? JSONSerialization.jsonObject(with: d) as? [String: Any]
    }
}
