//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License. See LICENSE in the project root for license information.
//

@testable import SwiftStreamingMarkdown
import BeautifulMermaid
import SwiftUI
import XCTest

@MainActor
final class MermaidBlockViewSnapshotTests: SnapshotTestCase {
  func test_streaming_mermaid_source_uses_code_block_fallback() {
    let view = CanvasView {
      MermaidBlockView(code: "graph TD\n  A --> B\n")
        .environment(\.markdownConfig, MarkdownRenderConfig.default.withMermaidConfig(.init(isEnabled: true)))
        .frame(height: 240)
    }

    assert(view)
  }

  func test_settled_mermaid_source_renders_as_diagram() async throws {
    let source = "graph TD\n  A --> B\n"
    let theme = MermaidConfig.Theme.auto.diagramTheme(for: .light)
    let renderState = MermaidBlockRenderState()
    await renderState.prepare(code: source, theme: theme, debounce: .zero)
    XCTAssertNotNil(renderState.preparedDiagram)
    let view = CanvasView {
      MermaidBlockView(code: source, renderState: renderState)
        .environment(\.markdownConfig, MarkdownRenderConfig.default.withMermaidConfig(.init(isEnabled: true)))
        .frame(height: 240)
    }

    assert(view)
  }
}
