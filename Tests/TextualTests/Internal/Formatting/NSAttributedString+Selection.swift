import Foundation
import Testing

extension NSAttributedString {
  /// The part of the string selected from the start of `first` through the end of `last`,
  /// as the text interaction views pass it to `Formatter`.
  func selection(from first: String, through last: String) throws -> NSAttributedString {
    let string = self.string as NSString
    let start = string.range(of: first)
    try #require(start.location != NSNotFound)

    let end = string.range(
      of: last, options: [], range: NSRange(start.location..<string.length))
    try #require(end.location != NSNotFound)

    return attributedSubstring(from: NSRange(start.location..<NSMaxRange(end)))
  }

  func selection(of text: String) throws -> NSAttributedString {
    try selection(from: text, through: text)
  }
}
