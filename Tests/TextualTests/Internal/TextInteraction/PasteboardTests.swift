#if TEXTUAL_ENABLE_TEXT_SELECTION && os(iOS) && !targetEnvironment(macCatalyst)
  import SwiftUI
  import Testing
  import UniformTypeIdentifiers

  @testable import Textual

  @MainActor
  struct PasteboardTests {
    @Test func copyCodePreservesLiteralText() {
      let pasteboard = UIPasteboard.general
      let previous = pasteboard.items
      defer { pasteboard.items = previous }
      let code = "请用 Okou 检索中文\n  **保留格式** <tag> 🚀"
      let content = AttributedString(code)

      let block = StructuredText.CodeBlockProxy(content[content.startIndex..<content.endIndex])
      block.copyToPasteboard()

      #expect(pasteboard.string == code)
      #expect(!pasteboard.types.contains(UTType.html.identifier))
    }

    @Test func copySelectionWritesUTF8TextAndHTML() throws {
      let pasteboard = UIPasteboard.general
      let previous = pasteboard.items
      defer { pasteboard.items = previous }
      let text = try NSAttributedString(markdown: "**请用 Okou** 🚀")
      let slice = CodableTextRunSlice(typographicBounds: .zero, characterRange: 0..<text.length)
      let run = CodableTextRun(
        isRightToLeft: false, typographicBounds: .zero, url: nil, _slices: [slice])
      let line = CodableTextLine(origin: .zero, typographicBounds: .zero, _runs: [run])
      let layout = CodableTextLayout(
        attributedString: text, origin: .zero, bounds: .zero, _lines: [line])
      let model = TextSelectionModel(
        layoutCollection: CodableTextLayoutCollection(_layouts: [layout]))
      let input = UITextInteractionView(
        model: model, exclusionRects: [], openURL: OpenURLAction { _ in .handled })
      model.selectedRange = TextRange(start: model.startPosition, end: model.endPosition)

      input.copy(nil)

      #expect(pasteboard.string == "请用 Okou 🚀")
      let plain = pasteboard.data(forPasteboardType: UTType.utf8PlainText.identifier)
      #expect(plain == Data("请用 Okou 🚀".utf8))
      let html = try #require(pasteboard.data(forPasteboardType: UTType.html.identifier))
      let markup = try #require(String(data: html, encoding: .utf8))
      #expect(markup.hasPrefix("<meta charset=\"utf-8\">"))
      #expect(markup.contains("<strong>请用 Okou</strong> 🚀"))
    }
  }
#endif
