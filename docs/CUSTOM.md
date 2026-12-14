# Your own native views

A `custom` node shows something the templates can't draw: `{ type: "custom", name: "my_chart", values: { title: "Week", progress_a: 0.4 } }`.
The values go through the data like everything else. The in-game preview shows a labelled box in its place.

The demo has one of each, drawing the same node `wg_care` (its *Pet care* widget): `wg_care.xml` for Android and `gmwidgets_custom.swift` for iOS.

## Android: an XML layout

Add `my_chart.xml` to the extension's `AndroidSource/res/layout`. Only views that Android allows in widgets work (`TextView`, `ImageView`,
`ProgressBar`, `LinearLayout`, `FrameLayout`, ...). Give a view the id of a value:

| Name of the value | What it does |
|---|---|
| `image_...` | an `ImageView` shows this picture (a name from `widgets_image_set_sprite`) |
| `progress_...` | a `ProgressBar`, 0 to 1 |
| `show_...` | shows or hides the view |
| anything else | the text of a `TextView` |

A missing layout or id is written to the log ("custom widget: no ...").

## iOS: a SwiftUI view

Add an included file `gmwidgets_custom.swift` (the name must start with `gmwidgets_`) with this function. The build moves it into the widget
program, where it replaces the empty one:

```swift
import SwiftUI

@ViewBuilder
func gmwidgetsCustomView(name: String, values: [String: Any], family: String) -> some View {
    switch name {
    case "my_chart": VStack { Text(values["title"] as? String ?? ""); ProgressView(value: (values["progress_a"] as? NSNumber)?.doubleValue ?? 0) }
    default: EmptyView()
    }
}
```

More files named `gmwidgets_*.swift` are added too.
