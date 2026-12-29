//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License. See LICENSE in the project root for license information.
//

import BeautifulMermaid
@testable import SwiftStreamingMarkdown
import XCTest

@MainActor
final class MermaidBlockRenderStateTests: XCTestCase {
  private let source = "graph TD\n  A --> B\n"

  func test_prepare_renders_diagram_with_selected_theme() async {
    let state = MermaidBlockRenderState()
    let theme = MermaidConfig.Theme.dracula.diagramTheme(for: .dark)

    await state.prepare(code: source, theme: theme, debounce: .zero)

    XCTAssertNotNil(state.preparedDiagram)
    XCTAssertEqual(state.preparedTheme, theme)
    XCTAssertNil(state.parseError)
  }

  func test_cancellation_during_debounce_keeps_code_fallback_state() async {
    let state = MermaidBlockRenderState()
    let theme = MermaidConfig.Theme.auto.diagramTheme(for: .light)
    let task = Task { await state.prepare(code: source, theme: theme, debounce: .seconds(1)) }

    try? await Task.sleep(for: .milliseconds(20))
    task.cancel()
    await task.value

    XCTAssertNil(state.preparedDiagram)
    XCTAssertNil(state.preparedTheme)
    XCTAssertNil(state.parseError)
  }

  func test_parse_failure_keeps_code_fallback_state() async {
    let state = MermaidBlockRenderState()
    let theme = MermaidConfig.Theme.auto.diagramTheme(for: .light)

    await state.prepare(code: "not a Mermaid diagram", theme: theme, debounce: .zero)

    XCTAssertNil(state.preparedDiagram)
    XCTAssertNil(state.preparedTheme)
    XCTAssertNotNil(state.parseError)
  }

  func test_new_theme_replaces_prepared_diagram_theme() async {
    let state = MermaidBlockRenderState()
    let light = MermaidConfig.Theme.auto.diagramTheme(for: .light)
    let dark = MermaidConfig.Theme.auto.diagramTheme(for: .dark)

    await state.prepare(code: source, theme: light, debounce: .zero)
    await state.prepare(code: source, theme: dark, debounce: .zero)

    XCTAssertNotNil(state.preparedDiagram)
    XCTAssertEqual(state.preparedTheme, dark)
    XCTAssertNil(state.parseError)
  }
}
