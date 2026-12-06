#if TEXTUAL_ENABLE_TEXT_SELECTION && os(iOS) && !targetEnvironment(macCatalyst)
  import SwiftUI
  import Testing

  @testable import Textual

  @MainActor
  struct SelectionGestureExclusionTests {
    @Test
    func excludedControlReceivesItsTouches() async throws {
      // given
      let host = try await CodeBlockButtonHost(excludesButton: true)
      defer { host.close() }

      // when
      let hitView = host.hitTestButton()

      // then
      #expect(hitView != nil)
      #expect(!host.isSelectionOverlay(hitView))
    }

    @Test
    func selectionOverlayTakesTouchesOnOtherControls() async throws {
      // given
      let host = try await CodeBlockButtonHost(excludesButton: false)
      defer { host.close() }

      // when
      let hitView = host.hitTestButton()

      // then
      #expect(host.isSelectionOverlay(hitView))
    }
  }

  /// Hosts selectable structured text whose code block has a button above its `Overflow`.
  @MainActor
  private final class CodeBlockButtonHost {
    private struct LayoutTimeout: Error {}

    private let window: UIWindow
    private let overlay: UITextInteractionView
    private let buttonFrame: CGRect

    init(excludesButton: Bool) async throws {
      let probe = ButtonFrameProbe()
      let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
      window.rootViewController = UIHostingController(
        rootView: StructuredText(
          markdown: """
            The sky above the port was the color of television, tuned to a dead channel.

            ```swift
            print("Hello, world!")
            ```

            It was a bright cold day in April, and the clocks were striking thirteen.
            """
        )
        .textual.codeBlockStyle(
          ButtonHeaderCodeBlockStyle(excludesButton: excludesButton, probe: probe)
        )
        .textual.textSelection(.enabled)
      )
      window.isHidden = false
      self.window = window
      // The document overlay excludes the code block's `Overflow`, plus the button when it is
      // excluded. The overlay inside the `Overflow` excludes nothing.
      let layout = try await Self.waitForLayout(
        in: window, probe: probe, exclusionCount: excludesButton ? 2 : 1)
      overlay = layout.overlay
      buttonFrame = layout.buttonFrame
    }

    func hitTestButton() -> UIView? {
      window.hitTest(CGPoint(x: buttonFrame.midX, y: buttonFrame.midY), with: nil)
    }

    /// Whether the view is the document's selection overlay or the view that hosts it.
    func isSelectionOverlay(_ view: UIView?) -> Bool {
      guard let view else { return false }
      return view === overlay || view.subviews.contains { $0 === overlay }
    }

    func close() {
      window.isHidden = true
      window.rootViewController = nil
    }

    private static func waitForLayout(
      in window: UIWindow, probe: ButtonFrameProbe, exclusionCount: Int
    ) async throws -> (overlay: UITextInteractionView, buttonFrame: CGRect) {
      let clock = ContinuousClock()
      let deadline = clock.now + .seconds(10)
      while clock.now < deadline {
        window.layoutIfNeeded()
        if let buttonFrame = probe.frame,
          let overlay = overlays(in: window).first(where: {
            $0.exclusionRects.count == exclusionCount
          })
        {
          return (overlay, buttonFrame)
        }
        try await Task.sleep(for: .milliseconds(10))
      }
      window.isHidden = true
      throw LayoutTimeout()
    }

    private static func overlays(in view: UIView) -> [UITextInteractionView] {
      let nested = view.subviews.flatMap { Self.overlays(in: $0) }
      guard let overlay = view as? UITextInteractionView else {
        return nested
      }
      return [overlay] + nested
    }
  }

  @MainActor
  private final class ButtonFrameProbe {
    var frame: CGRect?
  }

  private struct ButtonHeaderCodeBlockStyle: StructuredText.CodeBlockStyle {
    let excludesButton: Bool
    let probe: ButtonFrameProbe

    func makeBody(configuration: Configuration) -> some View {
      VStack(alignment: .leading, spacing: 0) {
        if excludesButton {
          button.textual.excludeFromSelectionGestures()
        } else {
          button
        }
        Overflow {
          configuration.label
        }
      }
    }

    @MainActor private var button: some View {
      Button("Copy") {}
        .frame(width: 44, height: 32)
        .contentShape(Rectangle())
        .onGeometryChange(for: CGRect.self) { geometry in
          geometry.frame(in: .global)
        } action: { frame in
          probe.frame = frame
        }
    }
  }
#endif
