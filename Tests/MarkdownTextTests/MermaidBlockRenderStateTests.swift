//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License. See LICENSE in the project root for license information.
//

import BeautifulMermaid
@testable import SwiftStreamingMarkdown
import SwiftUI
import XCTest
#if canImport(UIKit)
import UIKit
#endif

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

  #if canImport(UIKit)
  func test_view_task_prepares_diagram_after_debounce() async {
    let state = MermaidBlockRenderState()
    let view = MermaidBlockView(code: source, renderState: state)
    let prepared = expectation(description: "MermaidBlockView prepared its diagram")
    let observation = state.$preparedDiagram.sink { diagram in
      if diagram != nil {
        prepared.fulfill()
      }
    }

    let host = UIHostingController(rootView: view)
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    window.rootViewController = host
    window.makeKeyAndVisible()

    await fulfillment(of: [prepared], timeout: 5)
    XCTAssertNotNil(state.preparedTheme)
    XCTAssertNil(state.parseError)
    observation.cancel()
    window.isHidden = true
  }

  func test_view_task_keeps_invalid_diagram_as_code_fallback() async {
    let state = MermaidBlockRenderState()
    let view = MermaidBlockView(code: "not a Mermaid diagram", renderState: state)
      .environment(\.markdownConfig, MarkdownRenderConfig.default.withMermaidConfig(.init(isEnabled: true)))
    let failed = expectation(description: "MermaidBlockView reports a parse failure")
    let observation = state.$parseError.sink { error in
      if error != nil {
        failed.fulfill()
      }
    }

    let host = UIHostingController(rootView: view)
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
    window.rootViewController = host
    window.makeKeyAndVisible()

    await fulfillment(of: [failed], timeout: 5)
    XCTAssertNil(state.preparedDiagram)
    XCTAssertNotNil(state.parseError)
    observation.cancel()
    window.isHidden = true
  }

  #endif
}
