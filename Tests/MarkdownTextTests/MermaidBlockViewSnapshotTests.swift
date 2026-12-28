//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License. See LICENSE in the project root for license information.
//

@testable import SwiftStreamingMarkdown
import SwiftUI
import XCTest

@MainActor
final class MermaidBlockViewSnapshotTests: SnapshotTestCase {
  func test_settled_mermaid_source_renders_as_diagram() async throws {
    let view = CanvasView {
      MermaidBlockView(code: "graph TD\n  A --> B\n")
        .environment(\.markdownConfig, MarkdownRenderConfig.default.withMermaidConfig(.init(isEnabled: true)))
        .frame(height: 240)
    }

    try await Task.sleep(for: .milliseconds(500))
    assert(view)
  }
}
