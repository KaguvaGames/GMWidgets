// The widgets and the Live Activity. GMWidgetsKinds.swift, written by gmwidgets_xcode.rb from the extension options, has the
// @main bundle that lists them.

import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

// ---- home screen and lock screen -------------------------------------------------------------------------------------------

struct GMWidgetsEntry: TimelineEntry {
    let date: Date
    /// size name -> one size of the scene
    let families: [String: Any]?
}

struct GMWidgetsProvider: TimelineProvider {
    let kind: String

    func placeholder(in context: Context) -> GMWidgetsEntry { GMWidgetsEntry(date: Date(), families: nil) }
    func getSnapshot(in context: Context, completion: @escaping (GMWidgetsEntry) -> Void) { completion(entries()[0]) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<GMWidgetsEntry>) -> Void) {
        let list = entries()
        // the game asks for a new one with widgets_update; a widget without data also looks by itself now and then
        completion(Timeline(entries: list, policy: list[0].families == nil ? .after(Date().addingTimeInterval(900)) : .never))
    }

    /// Now, every schedule entry to come, and the end of every countdown
    private func entries() -> [GMWidgetsEntry] {
        let now = Date()
        guard let store = GMWidgetsStore(), let scene = store.scene(kind) else { return [GMWidgetsEntry(date: now, families: nil)] }
        let shown = store.shown(kind)
        if !shown.isEmpty, let s = (scene["states"] as? [String: Any])?[shown] as? [String: Any] {
            return withEnds([GMWidgetsEntry(date: now, families: s["fam"] as? [String: Any])])
        }
        var first: [String: Any]?
        var out: [GMWidgetsEntry] = []
        for (i, e) in (scene["entries"] as? [[String: Any]] ?? []).enumerated() {
            let at = (e["at"] as? NSNumber)?.doubleValue ?? 0, fam = e["fam"] as? [String: Any]
            if i == 0 || at <= now.timeIntervalSince1970 { first = fam } else { out.append(GMWidgetsEntry(date: Date(timeIntervalSince1970: at), families: fam)) }
        }
        return withEnds([GMWidgetsEntry(date: now, families: first)] + out)
    }
    /// A countdown that ends while an entry is shown needs one more entry, to show its done_text
    private func withEnds(_ list: [GMWidgetsEntry]) -> [GMWidgetsEntry] {
        var out: [GMWidgetsEntry] = []
        for (i, e) in list.enumerated() {
            out.append(e)
            let until = i + 1 < list.count ? list[i + 1].date : Date.distantFuture
            var ends = Set<Double>()
            for (_, f) in e.families ?? [:] {
                for el in (f as? [String: Any])?["els"] as? [[String: Any]] ?? [] where el["t"] as? String == "cd" {
                    if let to = (el["to"] as? NSNumber)?.doubleValue, to > e.date.timeIntervalSince1970, to < until.timeIntervalSince1970 { ends.insert(to) }
                }
            }
            for to in ends.sorted().prefix(4) { out.append(GMWidgetsEntry(date: Date(timeIntervalSince1970: to), families: e.families)) }
        }
        return out
    }
}

struct GMWidgetsEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: GMWidgetsEntry
    let kind: String
    let title: String

    var body: some View {
        let name = Self.name(family), f = GMWidgetsFamily(entry.families?[name] as? [String: Any])
        let place = GMWidgetsPlace(kind: kind, links: name == "medium" || name == "large", family: name)
        Group {
            if let f {
                if name == "lock_inline" { inline(f) }
                else { GMWidgetsSceneView(elements: f.front, w: f.w, h: f.h, now: entry.date, place: place) }
            } else { empty(name) }
        }
        .widgetURL(place.whole(f))
        .modifier(Background(elements: f?.back ?? [], w: f?.w ?? 1, h: f?.h ?? 1, now: entry.date, place: place, empty: f == nil && !name.hasPrefix("lock")))
    }

    /// The line above the clock shows one text and nothing else
    private func inline(_ f: GMWidgetsFamily) -> some View {
        let e = f.front.first { $0.t == "txt" || $0.t == "cd" }, to = Date(timeIntervalSince1970: e?.num("to") ?? 0)
        return e?.t == "cd" && to > entry.date ? Text(timerInterval: entry.date...to, countsDown: true) : Text(verbatim: e?.str("s") ?? title)
    }
    /// Nothing published yet (or the template doesn't have this size): a tap opens the game
    private func empty(_ name: String) -> some View {
        VStack(spacing: 6) {
            if !name.hasPrefix("lock") { Image(systemName: "gamecontroller.fill").font(.system(size: 28)).foregroundColor(.white.opacity(0.9)) }
            Text(verbatim: title).font(.system(size: 14, weight: .semibold)).foregroundColor(.white).minimumScaleFactor(0.5).lineLimit(2).multilineTextAlignment(.center)
        }.padding(8).frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private struct Background: ViewModifier {
        let elements: [GMWidgetsElement]
        let w: Double, h: Double
        let now: Date
        let place: GMWidgetsPlace
        let empty: Bool
        @ViewBuilder private var panel: some View {
            if empty { Color(red: 0.17, green: 0.23, blue: 0.4) }
            else { GMWidgetsSceneView(elements: elements, w: w, h: h, now: now, place: place) }
        }
        func body(content: Content) -> some View {
            if #available(iOS 17.0, *) { content.containerBackground(for: .widget) { panel } }
            else { content.background(panel) }
        }
    }

    static func name(_ f: WidgetFamily) -> String {
        switch f {
        case .systemMedium: return "medium"
        case .systemLarge, .systemExtraLarge: return "large"
        case .accessoryRectangular: return "lock_rect"
        case .accessoryCircular: return "lock_circle"
        case .accessoryInline: return "lock_inline"
        default: return "small"
        }
    }
}

func gmwidgetsConfiguration(kind: String, title: String, description: String, families: [WidgetFamily]) -> some WidgetConfiguration {
    StaticConfiguration(kind: kind, provider: GMWidgetsProvider(kind: kind)) { GMWidgetsEntryView(entry: $0, kind: kind, title: title) }
        .configurationDisplayName(title)
        .description(description)
        .supportedFamilies(families)
        .contentMarginsDisabled()
}

// ---- a button that works without opening the game (iOS 17) --------------------------------------------------------------------

@available(iOS 17.0, *)
struct GMWidgetsTapIntent: AppIntent {
    static var title: LocalizedStringResource = "Widget button"
    static var isDiscoverable = false
    @Parameter(title: "Source") var source: String
    @Parameter(title: "Widget") var kind: String
    @Parameter(title: "Action") var action: String
    @Parameter(title: "Data") var data: String
    @Parameter(title: "Look") var show: String

    init() {}
    init(source: String, kind: String, action: String, data: String, show: String) {
        self.source = source; self.kind = kind; self.action = action; self.data = data; self.show = show
    }
    /// WidgetKit draws the widget again when this returns
    func perform() async throws -> some IntentResult {
        if let s = GMWidgetsStore() {
            s.addTap(source: source, kind: kind, action: action, data: data, background: true)
            if !show.isEmpty, source == "widget" { _ = s.write(Data(show.utf8), to: s.shownFile(kind)) }
            CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), CFNotificationName(GMWidgetsStore.tapSignal as CFString), nil, nil, true)
        }
        return .result()
    }
}

// ---- Live Activity and Dynamic Island --------------------------------------------------------------------------------------------

struct GMWidgetsLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GMWidgetsAttributes.self) { context in
            let s = Scene(context)
            if let f = s.family("live") {
                ZStack {
                    GMWidgetsSceneView(elements: f.back, w: f.w, h: f.h, now: s.now, place: s.place("live"))
                    GMWidgetsSceneView(elements: f.front, w: f.w, h: f.h, now: s.now, place: s.place("live"))
                }
                .frame(height: f.h).widgetURL(s.place("live").whole(f)).activityBackgroundTint(f.back.isEmpty ? nil : .clear)
            } else { Text(verbatim: context.attributes.name).padding() }
        } dynamicIsland: { context in
            let s = Scene(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { s.part("expanded_leading") }
                DynamicIslandExpandedRegion(.trailing) { s.part("expanded_trailing") }
                DynamicIslandExpandedRegion(.center) { s.part("expanded_center") }
                DynamicIslandExpandedRegion(.bottom) { s.part("expanded_bottom") }
            } compactLeading: { s.part("compact_leading") } compactTrailing: { s.part("compact_trailing") } minimal: { s.part("minimal") }
                .keylineTint(s.tint).widgetURL(s.place("live").whole(s.family("live")))
        }
    }

    struct Scene {
        let o: [String: Any]?
        let name: String
        let now: Date
        init(_ c: ActivityViewContext<GMWidgetsAttributes>) {
            o = GMWidgetsPack.unpack(c.state.scene)
            name = c.attributes.name
            now = c.isStale ? Date().addingTimeInterval(1) : Date()   // "stale" comes at the end of the countdown: show it as finished
        }
        var tint: Color? { (o?["tint"] as? String).map { GMWidgetsElement.color($0) } }
        func family(_ n: String) -> GMWidgetsFamily? { GMWidgetsFamily((o?["fam"] as? [String: Any])?[n] as? [String: Any]) }
        func place(_ n: String) -> GMWidgetsPlace { GMWidgetsPlace(source: "live", kind: name, links: n == "live" || n.hasPrefix("expanded"), family: n) }
        @ViewBuilder func part(_ n: String) -> some View {
            if let f = family(n) { GMWidgetsSceneView(elements: f.back + f.front, w: f.w, h: f.h, now: now, place: place(n), fixed: true) }
        }
    }
}
