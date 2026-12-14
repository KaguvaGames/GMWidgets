// Draws one size of a scene (the element list is described in scripts/GMWidgets_layout). The in-game preview and Android's
// GMWidgetsRenderer.java draw the same list: a change here belongs in all three.

import SwiftUI
import UIKit
import WidgetKit

struct GMWidgetsElement: Identifiable {
    let id: Int
    let o: [String: Any]
    var t: String { o["t"] as? String ?? "" }
    func num(_ k: String, _ d: Double = 0) -> Double { (o[k] as? NSNumber)?.doubleValue ?? d }
    func str(_ k: String, _ d: String = "") -> String { o[k] as? String ?? d }
    func flag(_ k: String) -> Bool { (o[k] as? NSNumber)?.boolValue ?? false }
    func has(_ k: String) -> Bool { o[k] != nil }
    func color(_ k: String) -> Color { GMWidgetsElement.color(str(k, "#FFFFFFFF")) }
    static func color(_ s: String) -> Color {
        let v = UInt32(s.dropFirst(), radix: 16) ?? 0xFFFF_FFFF
        return Color(.sRGB, red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255, opacity: Double(v >> 24) / 255)
    }
}

/// One size of a scene
struct GMWidgetsFamily {
    let w: Double, h: Double
    let back: [GMWidgetsElement], front: [GMWidgetsElement]
    let action: String, data: String
    init?(_ o: [String: Any]?) {
        guard let o, let els = o["els"] as? [[String: Any]] else { return nil }
        w = max(1, (o["w"] as? NSNumber)?.doubleValue ?? 158)
        h = max(1, (o["h"] as? NSNumber)?.doubleValue ?? 158)
        let all = els.enumerated().map { GMWidgetsElement(id: $0.offset, o: $0.element) }
        let n = min(all.count, (o["bg"] as? NSNumber)?.intValue ?? 0)
        back = Array(all.prefix(n))
        front = Array(all.dropFirst(n))
        let tap = o["tap"] as? [String: Any]
        action = tap?["a"] as? String ?? ""
        data = tap?["d"] as? String ?? ""
    }
}

/// Where a scene is shown: what its taps say, and what the place allows
struct GMWidgetsPlace {
    var source = "widget"
    var kind = ""
    /// Small and lock screen widgets can't hold links: the whole widget is one
    var links = true
    var family = ""

    func url(_ action: String, _ data: String) -> URL? {
        var c = URLComponents()
        c.scheme = GMWidgetsStore.scheme
        c.host = "tap"
        c.queryItems = [URLQueryItem(name: "src", value: source), URLQueryItem(name: "kind", value: kind), URLQueryItem(name: "a", value: action), URLQueryItem(name: "d", value: data)]
        return c.url
    }
    /// What a tap outside the buttons does
    func whole(_ f: GMWidgetsFamily?) -> URL? {
        guard let f else { return nil }
        if !f.action.isEmpty { return url(f.action, f.data) }
        if !links, let e = f.front.first(where: { $0.t == "tap" && !$0.flag("bg") }) { return url(e.str("a"), e.str("d")) }
        return nil
    }
}

struct GMWidgetsSceneView: View {
    let elements: [GMWidgetsElement]
    let w: Double, h: Double
    let now: Date
    let place: GMWidgetsPlace
    /// Draws at its own size (Dynamic Island) instead of filling the room there is
    var fixed = false

    var body: some View {
        if fixed { layer(1, 1).frame(width: w, height: h) }
        else { GeometryReader { g in layer(g.size.width / w, g.size.height / h) } }
    }

    private func layer(_ sx: Double, _ sy: Double) -> some View {
        ZStack(alignment: .topLeading) {
            Color.clear
            ForEach(elements) { e in
                element(e, min(sx, sy), e.num("w") * sx, e.num("h") * sy)
                    .frame(width: max(0, e.num("w") * sx), height: max(0, e.num("h") * sy))
                    .offset(x: e.num("x") * sx, y: e.num("y") * sy)
            }
        }
    }

    @ViewBuilder
    private func element(_ e: GMWidgetsElement, _ k: Double, _ w: Double, _ h: Double) -> some View {
        switch e.t {
        case "rect": rect(e, k, w, h)
        case "img": GMWidgetsImage(name: e.str("n"), fit: e.str("fit", "fit"), radius: e.num("r") * k, pixel: e.flag("px"), w: w, h: h)
        case "txt": text(Text(verbatim: e.str("s")), e, k)
        case "cd": countdown(e, k)
        case "bar": bar(e, k, w, h)
        case "ring": ring(e, k)
        case "cus": gmwidgetsCustomView(name: e.str("n"), values: e.o["d"] as? [String: Any] ?? [:], family: place.family)
        case "tap": tap(e)
        default: EmptyView()
        }
    }

    // ---- elements ------------------------------------------------------------------------------------------------------

    private func rect(_ e: GMWidgetsElement, _ k: Double, _ w: Double, _ h: Double) -> some View {
        let shape = RoundedRectangle(cornerRadius: min(e.num("r") * k, min(w, h) / 2), style: .continuous)
        guard e.has("c2") else { return AnyView(shape.fill(e.color("c"))) }
        // the angle is in real pixels, the points of a gradient are parts of the box
        let a = e.num("an", 90) * .pi / 180, dx = cos(a), dy = sin(a), half = (abs(dx) * w + abs(dy) * h) / 2
        let from = UnitPoint(x: 0.5 - dx * half / max(1, w), y: 0.5 - dy * half / max(1, h)), to = UnitPoint(x: 0.5 + dx * half / max(1, w), y: 0.5 + dy * half / max(1, h))
        return AnyView(shape.fill(LinearGradient(colors: [e.color("c"), e.color("c2")], startPoint: from, endPoint: to)))
    }

    private func font(_ e: GMWidgetsElement, _ k: Double) -> Font {
        let d: Font.Design
        switch e.str("f") { case "rounded": d = .rounded; case "serif": d = .serif; case "mono": d = .monospaced; default: d = .default }
        return .system(size: e.num("z", 14) * k, weight: e.num("wt") == 1 ? .bold : .regular, design: d)
    }
    private func text(_ t: Text, _ e: GMWidgetsElement, _ k: Double) -> some View {
        let h: [HorizontalAlignment] = [.leading, .center, .trailing], v: [VerticalAlignment] = [.top, .center, .bottom], m: [TextAlignment] = [.leading, .center, .trailing]
        let al = min(2, max(0, Int(e.num("al")))), va = min(2, max(0, Int(e.num("va", 1))))
        return t.font(font(e, k)).foregroundColor(e.color("c"))
            .lineLimit(max(1, Int(e.num("ln", 1)))).minimumScaleFactor(0.5).multilineTextAlignment(m[al])
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: Alignment(horizontal: h[al], vertical: v[va]))
    }
    /// iOS runs the clock itself. It stops at 0:00; done_text comes with the next timeline entry.
    @ViewBuilder
    private func countdown(_ e: GMWidgetsElement, _ k: Double) -> some View {
        let to = Date(timeIntervalSince1970: e.num("to"))
        if e.flag("up") { text(to <= now ? Text(timerInterval: to...to.addingTimeInterval(360_000), countsDown: false) : Text(verbatim: "0:00"), e, k).monospacedDigit() }
        else if to > now { text(Text(timerInterval: now...to, countsDown: true), e, k).monospacedDigit() }
        else { text(Text(verbatim: e.has("done") ? e.str("done") : "0:00"), e, k) }
    }

    private func range(_ e: GMWidgetsElement) -> ClosedRange<Date>? {
        guard e.has("from"), e.num("to") > e.num("from") else { return nil }
        return Date(timeIntervalSince1970: e.num("from"))...Date(timeIntervalSince1970: e.num("to"))
    }
    @ViewBuilder
    private func bar(_ e: GMWidgetsElement, _ k: Double, _ w: Double, _ h: Double) -> some View {
        let r = min(e.num("r") * k, h / 2)
        if let t = range(e) {
            // the only bar iOS fills by itself is its own, 4 points high: stretched to the height of the template
            ProgressView(timerInterval: t, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() })
                .progressViewStyle(.linear).tint(e.color("c"))
                .scaleEffect(x: 1, y: h / 4, anchor: .center)
                .background(RoundedRectangle(cornerRadius: r, style: .continuous).fill(e.color("tc")).frame(height: h))
        } else {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: r, style: .continuous).fill(e.color("tc"))
                if e.num("v") > 0 { RoundedRectangle(cornerRadius: r, style: .continuous).fill(e.color("c")).frame(width: max(w * e.num("v"), min(r * 2, w))) }
            }
        }
    }
    @ViewBuilder
    private func ring(_ e: GMWidgetsElement, _ k: Double) -> some View {
        let th = e.num("k", 6) * k
        if let t = range(e) {
            ProgressView(timerInterval: t, countsDown: false, label: { EmptyView() }, currentValueLabel: { EmptyView() })
                .progressViewStyle(.circular).tint(e.color("c"))
        } else {
            ZStack {
                Circle().strokeBorder(e.color("tc"), lineWidth: th)
                Circle().inset(by: th / 2).trim(from: 0, to: e.num("v")).stroke(e.color("c"), style: StrokeStyle(lineWidth: th)).rotationEffect(.degrees(-90))
            }
        }
    }

    @ViewBuilder
    private func tap(_ e: GMWidgetsElement) -> some View {
        let area = Rectangle().fill(Color.white.opacity(0.001)), label = e.str("l").isEmpty ? e.str("a") : e.str("l")
        if e.flag("bg"), #available(iOS 17.0, *) {
            Button(intent: GMWidgetsTapIntent(source: place.source, kind: place.kind, action: e.str("a"), data: e.str("d"), show: e.str("show"))) { area }.buttonStyle(.plain).accessibilityLabel(Text(label))
        } else if place.links, let u = place.url(e.str("a"), e.str("d")) {
            Link(destination: u) { area }.accessibilityLabel(Text(label))
        }
    }
}

/// A picture from the app group, made as small as it is shown: WidgetKit refuses large ones
struct GMWidgetsImage: View {
    let name: String, fit: String
    let radius: Double
    let pixel: Bool
    let w: Double, h: Double

    var body: some View {
        if let i = load() {
            if fit == "fit" {
                Image(uiImage: i).resizable().interpolation(pixel ? .none : .medium).aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous)).frame(width: w, height: h)
            } else if fit == "fill" {
                Image(uiImage: i).resizable().interpolation(pixel ? .none : .medium).aspectRatio(contentMode: .fill)
                    .frame(width: w, height: h).clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            } else {
                Image(uiImage: i).resizable().interpolation(pixel ? .none : .medium).frame(width: w, height: h)
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            }
        }
    }
    private func load() -> UIImage? {
        guard w > 0, h > 0, let f = GMWidgetsStore()?.imageFile(name), let i = UIImage(contentsOfFile: f.path), i.size.width > 0, i.size.height > 0 else { return nil }
        if pixel { return i }
        let px = i.size.width * i.scale, py = i.size.height * i.scale
        let scale = (fit == "fill" ? max(w / px, h / py) : min(w / px, h / py)) * 3
        guard scale < 0.95 else { return i }
        let z = CGSize(width: max(1, (px * scale).rounded()), height: max(1, (py * scale).rounded()))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: z, format: format).image { _ in i.draw(in: CGRect(origin: .zero, size: z)) }
    }
}
