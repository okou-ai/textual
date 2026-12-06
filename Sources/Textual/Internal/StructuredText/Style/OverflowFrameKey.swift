import SwiftUI

// MARK: - Overview
//
// OverflowFrameKey collects frame rectangles from scrollable overflow regions (like code blocks)
// and from controls marked with `textual.excludeFromSelectionGestures()`, and propagates them
// via preferences to selection overlays.
//
// Text selection uses these frames to exclude those regions from hit-testing so embedded
// ScrollViews and controls can receive touch events while the parent selection interaction
// ignores them.

struct OverflowFrameKey: PreferenceKey {
  static let defaultValue: [CGRect] = []

  static func reduce(value: inout [CGRect], nextValue: () -> [CGRect]) {
    value.append(contentsOf: nextValue())
  }
}

/// Publishes the view's frame in the text container through `OverflowFrameKey`.
struct SelectionGestureExclusion: ViewModifier {
  func body(content: Content) -> some View {
    content.background(
      GeometryReader { geometry in
        Color.clear
          .preference(
            key: OverflowFrameKey.self,
            value: [geometry.frame(in: .textContainer)]
          )
      }
    )
  }
}
