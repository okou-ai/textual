import SwiftUI

// MARK: - Overview
//
// Okou fork addition; not part of upstream Textual.
//
// `PlainInlineText` draws already parsed inline content as one `Text`, with the inline styling
// `WithInlineStyle` applies and the link tagging `TextFragment` applies, but without the rest of
// that pipeline: no attachment loading, no state seeded after the first render, no attachment
// or link overlays, no geometry observer and no selection interaction of its own.
//
// Its layout carries `TextFragmentAttribute`, so an enclosing selection interaction, such as the
// one `Overflow` installs, selects it character by character, copies it, and opens its links
// through that interaction's tap handling. Inline attachments are not drawn.

/// Displays parsed inline content as plain text that takes part in an enclosing text selection.
///
/// `PlainInlineText` applies the environment's ``InlineStyle`` and keeps links tappable, like
/// ``InlineText``, but renders a single `Text` with no per-fragment overlays, observers or state.
/// It suits many small fragments, such as table cells, inside an ``Overflow``:
///
/// ```swift
/// Overflow {
///   Grid {
///     GridRow {
///       PlainInlineText(name)
///       PlainInlineText(value)
///     }
///   }
/// }
/// ```
///
/// - Note: It installs no selection interaction; place it inside a view that has one, such as
///   ``Overflow``. It doesn't draw inline attachments (images, emoji or math); use ``InlineText``
///   for that content.
public struct PlainInlineText: View {
  @Environment(\.inlineStyle) private var style
  @Environment(\.textEnvironment) private var environment

  private let content: AttributedString

  /// Creates plain inline text from attributed content.
  ///
  /// - Parameter content: Parsed inline content. Spans are styled from their
  ///   `inlinePresentationIntent` and `link` attributes, as ``InlineText`` styles them.
  public init(_ content: AttributedString) {
    self.content = content
  }

  public var body: some View {
    Text(plainFragment: content.applyingInlineStyle(style, in: environment))
      .customAttribute(TextFragmentAttribute())
  }
}

extension Text {
  /// Builds the text, tagging each link run so the selection interaction can open it.
  fileprivate init(plainFragment content: AttributedString) {
    let linkRuns = content.runs[\.link]
    guard linkRuns.contains(where: { link, _ in link != nil }) else {
      self.init(content)
      return
    }
    self = linkRuns.reduce(Text(verbatim: "")) { partialResult, run in
      let (link, range) = run
      var text = Text(AttributedString(content[range]))
      if let link {
        text = text.customAttribute(LinkAttribute(link))
      }
      return partialResult + text
    }
  }
}

extension AttributedString {
  /// The styling `WithInlineStyle` applies, resolved synchronously.
  fileprivate func applyingInlineStyle(
    _ style: InlineStyle,
    in environment: TextEnvironmentValues
  ) -> AttributedString {
    var output = self

    for run in runs {
      var attributes = AttributeContainer()

      if let intent = run.inlinePresentationIntent {
        if intent.contains(.code) {
          style.code.apply(in: &attributes, environment: environment)
        }

        if intent.contains(.emphasized) {
          style.emphasis.apply(in: &attributes, environment: environment)
        }

        if intent.contains(.stronglyEmphasized) {
          style.strong.apply(in: &attributes, environment: environment)
        }

        if intent.contains(.strikethrough) {
          style.strikethrough.apply(in: &attributes, environment: environment)
        }
      }

      if run.link != nil {
        style.link.apply(in: &attributes, environment: environment)
      }

      output[run.range].mergeAttributes(attributes, mergePolicy: .keepNew)
    }

    return output
  }
}
