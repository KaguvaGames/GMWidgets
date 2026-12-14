// What a { type: "custom", name: "...", values: { .. } } node draws. To draw your own: add an included file gmwidgets_custom.swift
// to the game with a function of this name; gmwidgets_xcode.rb then leaves this file out. See docs/CUSTOM.md.

import SwiftUI

@ViewBuilder
func gmwidgetsCustomView(name: String, values: [String: Any], family: String) -> some View {
    Text(verbatim: name).font(.caption2).foregroundColor(.secondary)
}
