// The demo's own widget view, for { type: "custom", name: "wg_care", values: { .. } }. See docs/CUSTOM.md.
// The build moves this file out of the app and into the widget program.

import SwiftUI

@ViewBuilder
func gmwidgetsCustomView(name: String, values: [String: Any], family: String) -> some View {
    if name == "wg_care" {
        VStack(spacing: 10) {
            ForEach(["food", "sleep", "fun"], id: \.self) { key in
                HStack {
                    Text(verbatim: values["text_" + key] as? String ?? "").font(.subheadline).frame(width: 48, alignment: .leading)
                    ProgressView(value: min(1, max(0, (values["progress_" + key] as? NSNumber)?.doubleValue ?? 0))).tint(.orange)
                }
            }
        }
        .foregroundColor(.white)
    }
}
