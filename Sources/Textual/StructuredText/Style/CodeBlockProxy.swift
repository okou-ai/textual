import SwiftUI

extension StructuredText {
  /// A proxy for a rendered code block that custom code block styles can use.
  public struct CodeBlockProxy {
    private let content: AttributedSubstring

    internal init(_ content: AttributedSubstring) {
      self.content = content
    }

    /// Copies the code block contents to the system pasteboard.
    ///
    /// UIKit copies the literal code as plain text. AppKit also provides HTML.
    @available(tvOS, unavailable)
    @available(watchOS, unavailable)
    public func copyToPasteboard() {
      #if TEXTUAL_ENABLE_TEXT_SELECTION && canImport(AppKit) && !targetEnvironment(macCatalyst)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()

        let formatter = Formatter(AttributedString(content))
        pasteboard.setString(formatter.plainText(), forType: .string)
        pasteboard.setString(formatter.html(), forType: .html)
      #elseif TEXTUAL_ENABLE_TEXT_SELECTION && canImport(UIKit)
        copy(to: .general)
      #endif
    }

    #if TEXTUAL_ENABLE_TEXT_SELECTION && canImport(UIKit)
      func copy(to pasteboard: UIPasteboard) {
        pasteboard.string = String(content.characters)
      }
    #endif
  }
}
