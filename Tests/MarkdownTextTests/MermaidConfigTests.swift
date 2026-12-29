//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License. See LICENSE in the project root for license information.
//

@testable import SwiftStreamingMarkdown
import SwiftUI
import XCTest

final class MermaidConfigTests: XCTestCase {

  func test_mermaid_is_disabled_by_default_with_auto_theme() {
    XCTAssertFalse(MermaidConfig.default.isEnabled)
    XCTAssertEqual(MermaidConfig.default.theme, .auto)
  }

  func test_disabled_config_opts_out_of_rendering() {
    XCTAssertFalse(MermaidConfig.disabled.isEnabled)
    XCTAssertEqual(MermaidConfig.disabled.theme, .auto)
  }

  func test_custom_theme_is_stored() {
    let config = MermaidConfig(theme: .dracula)
    XCTAssertEqual(config.theme, .dracula)
  }

  func test_auto_theme_follows_color_scheme() {
    let theme = MermaidConfig.Theme.auto
    XCTAssertNotEqual(theme.diagramTheme(for: .light), theme.diagramTheme(for: .dark))
  }

  func test_explicit_theme_ignores_color_scheme() {
    let theme = MermaidConfig.Theme.dracula
    XCTAssertEqual(theme.diagramTheme(for: .light), theme.diagramTheme(for: .dark))
  }

  func test_with_mermaid_config_preserves_other_fields() {
    let imageConfig = ImageConfig(enabled: true, allowedImageTypes: [.assetCatalog])
    let base = MarkdownRenderConfig.default
      .withShouldAnimateText(value: false)
      .withImageConfig(imageConfig)
    let updated = base.withMermaidConfig(.init(theme: .dracula, isEnabled: true))

    XCTAssertEqual(updated.mermaidConfig, .init(theme: .dracula, isEnabled: true))
    XCTAssertEqual(updated.imageConfig, imageConfig)
    XCTAssertEqual(updated.blockQuoteStyle, base.blockQuoteStyle)
    XCTAssertFalse(updated.shouldAnimateText)
  }

  func test_with_code_block_config_preserves_mermaid_config() {
    let mermaid = MermaidConfig(theme: .dracula, isEnabled: true)
    let updated = MarkdownRenderConfig.default
      .withMermaidConfig(mermaid)
      .withCodeBlockConfig(value: .default)

    XCTAssertEqual(updated.mermaidConfig, mermaid)
  }
}
