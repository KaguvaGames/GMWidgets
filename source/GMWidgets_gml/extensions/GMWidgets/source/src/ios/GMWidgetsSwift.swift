// GMWidgets for iOS, the game's side: writes scenes and pictures into the app group, asks WidgetKit to draw again, and starts,
// changes and ends Live Activities. What is drawn lives in the widget target (extensions/GMWidgets/WidgetExtension).

import ActivityKit
import Foundation
import UIKit
import WidgetKit

private enum Code {
    static let ok: Int32 = 0, notSupported: Int32 = -1, invalid: Int32 = -2, notFound: Int32 = -3, storage: Int32 = -4,
               tooLarge: Int32 = -5, notAllowed: Int32 = -6, io: Int32 = -7, failed: Int32 = -8
}

private func json(_ o: Any) -> String {
    guard let d = try? JSONSerialization.data(withJSONObject: o) else { return "{}" }
    return String(decoding: d, as: UTF8.self)
}
private func reply(_ code: Int32, _ message: String = "") -> String {
    json(["success": code == 0 ? 1 : 0, "error": Int(code), "message": code == 0 ? "" : message])
}

public class GMWidgetsSwift: GMWidgetsInternalSwift {
    private let store = GMWidgetsStore()
    private var error = ""
    private var tapListener: GMFunction?
    private var liveListener: GMFunction?
    private var watched = Set<String>()
    private let lock = NSLock()

    private static let noStorage = "the app group \"" + GMWidgetsStore.group + "\" is missing from the app's signature (docs/IOS_SETUP.md)"
    private static let needsIOS = "iOS 16.2 or later is needed"

    public override init() {
        super.init()
        NotificationCenter.default.addObserver(self, selector: #selector(active), name: UIApplication.didBecomeActiveNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(left), name: UIApplication.didEnterBackgroundNotification, object: nil)
        GMWidgetsLinks.setHandler { [weak self] in self?.deliver() }
        // the widget target tells us about a background button pressed while the game is on screen (Live Activities)
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), Unmanaged.passUnretained(self).toOpaque(), { _, me, _, _, _ in
            guard let me else { return }
            let s = Unmanaged<GMWidgetsSwift>.fromOpaque(me).takeUnretainedValue()
            DispatchQueue.main.async { s.deliver() }
        }, GMWidgetsStore.tapSignal as CFString, nil, .deliverImmediately)
    }

    @objc private func active() { deliver() }

    private func result(_ code: Int32, _ message: String = "") -> Int32 { error = code == 0 ? "" : message; return code }

    // ---- taps ---------------------------------------------------------------------------------------------------------

    /// Background taps wait in the app group, taps that opened the game in GMWidgetsLinks. The game hears them when it is in front.
    private func deliver() {
        guard let l = tapListener, UIApplication.shared.applicationState != .background else { return }
        for t in store?.takeTaps() ?? [] { l.call(t) }
        for link in GMWidgetsLinks.take() {
            guard let u = link["url"] as? URL, let c = URLComponents(url: u, resolvingAgainstBaseURL: false) else { continue }
            var q: [String: String] = [:]
            for i in c.queryItems ?? [] { q[i.name] = i.value ?? "" }
            l.call(json(["source": q["src"] ?? "widget", "kind": q["kind"] ?? "", "action": q["a"] ?? "", "data": q["d"] ?? "",
                         "time": Date().timeIntervalSince1970, "background": 0, "launched": (link["launched"] as? Bool ?? false) ? 1 : 0]))
        }
    }
    public override func widgets_native_listen(callback: GMFunction) -> Int32 {
        tapListener = callback
        DispatchQueue.main.async { self.deliver() }
        return result(Code.ok)
    }

    // ---- information ----------------------------------------------------------------------------------------------------

    public override func widgets_native_last_error() -> String { error }

    public override func widgets_native_info() -> String {
        var f: [Int] = []
        if #available(iOS 16.2, *) {
            if store != nil {
                f.append(0)
                f.append(1)
                if #available(iOS 17.0, *) { f.append(2) }
            }
            if ActivityAuthorizationInfo().areActivitiesEnabled {
                f.append(4)
                if Self.hasIsland { f.append(5) }
            }
        }
        return json(["os": "ios", "features": f, "storage": store != nil ? 1 : 0, "app_group": GMWidgetsStore.group])
    }
    /// iPhones with a Dynamic Island keep 51 points or more free at the top; a notch is 50 at most
    private static var hasIsland: Bool {
        guard UIDevice.current.userInterfaceIdiom == .phone, Thread.isMainThread else { return false }
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows } + UIApplication.shared.windows
        return windows.contains { max($0.safeAreaInsets.top, $0.safeAreaInsets.left) >= 51 }
    }

    // ---- home screen widgets ----------------------------------------------------------------------------------------------

    /// Kinds that changed since the game came to the front. iOS can lose a request while it is busy with the same widget (seen right after
    /// an installation), so they are asked for once more when the player leaves the game, which is when the widgets are looked at.
    private var changed = Set<String>()
    private func refresh(_ kind: String) {
        changed.insert(kind)
        WidgetCenter.shared.reloadTimelines(ofKind: kind)
    }
    @objc private func left() {
        for k in changed { WidgetCenter.shared.reloadTimelines(ofKind: k) }
        changed.removeAll()
    }
    private func ready(_ s: GMWidgetsStore?) -> Int32 {
        guard #available(iOS 16.2, *) else { return result(Code.notSupported, Self.needsIOS) }
        return s == nil ? result(Code.storage, Self.noStorage) : result(Code.ok)
    }

    public override func widgets_native_publish(kind: String, json: String) -> Int32 {
        let r = ready(store)
        guard r == 0, let s = store else { return r }
        try? FileManager.default.removeItem(at: s.shownFile(kind))
        guard s.write(Data(json.utf8), to: s.sceneFile(kind)) else { return result(Code.io, "could not save the widget") }
        refresh(kind)
        return r
    }
    public override func widgets_native_clear(kind: String) -> Int32 {
        let r = ready(store)
        guard r == 0, let s = store else { return r }
        try? FileManager.default.removeItem(at: s.shownFile(kind))
        try? FileManager.default.removeItem(at: s.sceneFile(kind))
        refresh(kind)
        return r
    }
    public override func widgets_native_image(name: String, path: String) -> Int32 {
        let r = ready(store)
        guard r == 0, let s = store else { return r }
        if path.isEmpty { try? FileManager.default.removeItem(at: s.imageFile(name)); return r }
        guard let d = FileManager.default.contents(atPath: path), s.write(d, to: s.imageFile(name)) else {
            return result(Code.io, "could not read the picture " + path)
        }
        return r
    }

    public override func widgets_native_installed(callback: GMFunction) -> Int32 {
        let r = ready(store)
        if r != 0 { callback.call(reply(r, error)); return r }
        WidgetCenter.shared.getCurrentConfigurations { answer in
            switch answer {
            case .success(let all):
                let list = all.map { i -> [String: Any] in
                    let f = Self.family(i.family)
                    return ["kind": i.kind, "family": f.0, "width": f.1, "height": f.2]
                }
                callback.call(json(["success": 1, "error": 0, "message": "", "widgets": list]))
            case .failure(let e):
                callback.call(json(["success": 0, "error": Int(Code.failed), "message": e.localizedDescription, "widgets": [Any]()]))
            }
        }
        return r
    }
    /// The size's name and its template size: iOS doesn't tell the app the real one
    private static func family(_ f: WidgetFamily) -> (String, Int, Int) {
        if #available(iOS 16.0, *) {
            switch f {
            case .accessoryRectangular: return ("lock_rect", 160, 72)
            case .accessoryCircular: return ("lock_circle", 72, 72)
            case .accessoryInline: return ("lock_inline", 220, 20)
            default: break
            }
        }
        switch f {
        case .systemMedium: return ("medium", 338, 158)
        case .systemLarge: return ("large", 338, 354)
        default: return ("small", 158, 158)
        }
    }

    public override func widgets_native_request_add(kind: String, callback: GMFunction) -> Int32 {
        let m = "iOS has no request to add a widget: the player holds the home screen and taps Edit"
        callback.call(reply(Code.notSupported, m))
        return result(Code.notSupported, m)
    }

    // ---- Live Activities -----------------------------------------------------------------------------------------------------

    @available(iOS 16.2, *)
    private func content(_ text: String) -> (ActivityContent<GMWidgetsAttributes.ContentState>?, [String: Any], Int32, String) {
        guard let o = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else { return (nil, [:], Code.invalid, "wrong JSON") }
        let scene = o["scene"] as? String ?? ""
        if scene.isEmpty { return (nil, o, Code.ok, "") }
        let packed = GMWidgetsPack.pack(scene)
        if packed.utf8.count > 3700 { return (nil, o, Code.tooLarge, "a Live Activity holds 4 KB, this one needs \(packed.utf8.count) bytes: use fewer elements") }
        // without a stale time, the end of the first countdown: iOS draws again then, and the countdown's done_text shows
        let stale = (o["stale_at"] as? Double) ?? Self.firstEnd(GMWidgetsPack.unpack(scene))
        return (ActivityContent(state: .init(scene: packed), staleDate: stale.map { Date(timeIntervalSince1970: $0) }), o, Code.ok, "")
    }
    private static func firstEnd(_ scene: [String: Any]?) -> Double? {
        let now = Date().timeIntervalSince1970
        let fams = (scene?["fam"] as? [String: [String: Any]])?.values
        return fams?.flatMap { $0["els"] as? [[String: Any]] ?? [] }
            .filter { $0["t"] as? String == "cd" && $0["done"] != nil }.compactMap { $0["to"] as? Double }.filter { $0 > now }.min()
    }

    public override func widgets_native_live_start(json text: String) -> String {
        func answer(_ id: String, _ code: Int32, _ message: String) -> String { _ = result(code, message); return json(["id": id, "error": Int(code), "message": message]) }
        guard #available(iOS 16.2, *) else { return answer("", Code.notSupported, Self.needsIOS) }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            return answer("", Code.notAllowed, "Live Activities are off: the player turns them on in Settings, or this device has none")
        }
        let (c, o, code, why) = content(text)
        guard let c else { return answer("", code == 0 ? Code.invalid : code, why) }
        do {
            let a = try Activity.request(attributes: GMWidgetsAttributes(name: o["name"] as? String ?? "live"), content: c, pushType: nil)
            watch(a)
            return answer(a.id, Code.ok, "")
        } catch let e as ActivityAuthorizationError {
            let blocked: Bool
            switch e { case .denied, .visibility, .unsupported, .unentitled: blocked = true; default: blocked = false }
            return answer("", blocked ? Code.notAllowed : Code.failed, e.localizedDescription + " " + (e.failureReason ?? ""))
        } catch { return answer("", Code.failed, error.localizedDescription) }
    }

    public override func widgets_native_live_update(id: String, json text: String, callback: GMFunction) -> Int32 {
        guard #available(iOS 16.2, *) else { callback.call(reply(Code.notSupported, Self.needsIOS)); return result(Code.notSupported, Self.needsIOS) }
        return change(id, text, callback) { a, c, o in
            guard let c else { return }
            var alert: AlertConfiguration?
            if let al = o["alert"] as? [String: Any] {
                alert = AlertConfiguration(title: "\(al["title"] as? String ?? "")", body: "\(al["body"] as? String ?? "")", sound: .default)
            }
            await a.update(c, alertConfiguration: alert)
        }
    }
    public override func widgets_native_live_end(id: String, json text: String, callback: GMFunction) -> Int32 {
        guard #available(iOS 16.2, *) else { callback.call(reply(Code.notSupported, Self.needsIOS)); return result(Code.notSupported, Self.needsIOS) }
        return change(id, text, callback) { a, c, o in
            var when = ActivityUIDismissalPolicy.default
            if let at = o["dismiss_at"] as? Double { when = at <= Date().timeIntervalSince1970 ? .immediate : .after(Date(timeIntervalSince1970: at)) }
            await a.end(c, dismissalPolicy: when)
        }
    }

    @available(iOS 16.2, *)
    private func change(_ id: String, _ text: String, _ callback: GMFunction,
                        _ work: @escaping (Activity<GMWidgetsAttributes>, ActivityContent<GMWidgetsAttributes.ContentState>?, [String: Any]) async -> Void) -> Int32 {
        func no(_ code: Int32, _ why: String) -> Int32 { callback.call(reply(code, why)); return result(code, why) }
        guard let a = Activity<GMWidgetsAttributes>.activities.first(where: { $0.id == id }) else { return no(Code.notFound, "no Live Activity \"\(id)\"") }
        let (c, o, code, why) = content(text)
        if code != 0 { return no(code, why) }
        Task {
            await work(a, c, o)
            callback.call(reply(Code.ok))
        }
        return result(Code.ok)
    }

    @available(iOS 16.1, *)
    private static func state(_ s: ActivityState) -> Int {
        switch s {
        case .active: return 0
        case .ended: return 2
        case .dismissed: return 3
        default:
            if #available(iOS 16.2, *), s == .stale { return 1 }
            return 0
        }
    }

    public override func widgets_native_live_list() -> String {
        guard #available(iOS 16.2, *) else { return "[]" }
        return json(Activity<GMWidgetsAttributes>.activities.map { ["id": $0.id, "name": $0.attributes.name, "state": Self.state($0.activityState)] })
    }

    public override func widgets_native_live_listen(callback: GMFunction) -> Int32 {
        guard #available(iOS 16.2, *) else { return result(Code.notSupported, Self.needsIOS) }
        liveListener = callback
        for a in Activity<GMWidgetsAttributes>.activities { watch(a) }
        return result(Code.ok)
    }

    /// Tells the game about every change of state; one watcher for each activity
    @available(iOS 16.2, *)
    private func watch(_ a: Activity<GMWidgetsAttributes>) {
        lock.lock(); defer { lock.unlock() }
        guard watched.insert(a.id).inserted else { return }
        Task { [weak self] in
            var last = -1
            for await s in a.activityStateUpdates {
                let n = Self.state(s)
                if n != last && !(last == -1 && n == 0) { self?.liveListener?.call(json(["id": a.id, "state": n])) }
                last = n
            }
        }
    }
}
