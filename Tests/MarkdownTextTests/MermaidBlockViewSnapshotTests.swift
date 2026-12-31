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
      MermaidBlockView(code: "graph TD\n  A --> B\n", shouldPrepare: false)
        .environment(\.markdownConfig, MarkdownRenderConfig.default.withMermaidConfig(.init(isEnabled: true)))
        .frame(height: 240)
    }

    assert(view)
  }

  func test_settled_mermaid_source_renders_as_diagram() async throws {
    let source = "graph TD\n  A --> B\n"
    let theme = MermaidConfig.Theme.auto.diagramTheme(for: .light)
    let diagram = try await MermaidRenderer.prepareAsync(source: source, theme: theme)
    let view = CanvasView {
      PreparedMermaidCanvas(diagram: diagram, theme: theme)
        .frame(height: 240)
    }

    assert(view)
  }
}
