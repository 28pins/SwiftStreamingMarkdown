//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License. See LICENSE in the project root for license information.
//

//
//  MarkdownParserTests.swift
//  MarkdownText
//
//  Created by Jun Yan on 6/13/25.
//
@testable import SwiftStreamingMarkdown
import Markdown
import SwiftUI
import XCTest

@MainActor
final class MarkdownParserTests: XCTestCase {

  let parser = MarkdownParserImpl()

  func test_rewrite() async {
    let text = """
    This is a paragraph

    ## This is a **title
    """
    var parsed = await parser.parse(text: text, option: .init(speculativeRewrite: false))
    XCTAssertFalse(parsed.speculativeRewritten)
    XCTAssertEqual(parsed.document.child(at: 1)?.childCount, 1)

    parsed = await parser.parse(text: text, option: .init(speculativeRewrite: true))
    XCTAssertTrue(parsed.speculativeRewritten)
    XCTAssertEqual(parsed.document.child(at: 1)?.childCount, 2)
  }

  func test_imageSupport_disabled_keeps_image_inline() async {
    let text = """
beforebeforebeforebeforebefore

middlemiddle![alt](https://example.com/img.png)middlemiddlemiddlemiddle

afterafterafterafterafterafter
"""

    let parsed = await parser.parse(text: text, option: .init(speculativeRewrite: false))
    XCTAssertEqual(parsed.document.childCount, 3)
    XCTAssertEqual(parsed.document.child(at: 1)?.childCount, 3)
  }

  func test_imageSupport_enabled_splits_image_into_block_paragraphs() async {
    let text = """
beforebeforebeforebeforebefore

middlemiddle![alt](https://example.com/img.png)middlemiddlemiddlemiddle

afterafterafterafterafterafter
"""

    let parsed = await parser.parse(
      text: text,
      option: .init(speculativeRewrite: false, imageSupport: true)
    )

    XCTAssertEqual(parsed.document.childCount, 5)
    XCTAssertFalse(parsed.speculativeRewritten)
  }

  /// GitHub alert markers are standalone first lines, and later paragraphs
  /// inherit the alert kind without retaining a leading break.
  func testBlockQuoteAlertParsing() async {
    let markdown = """
    > [!NOTE]
    > First paragraph.
    >
    > Second paragraph.
    """

    guard let blockQuote = await blockQuote(in: markdown) else {
      XCTFail("Expected to find a BlockQuote in the parsed markdown")
      return
    }

    XCTAssertEqual(
      blockQuote.quoteTypes,
      .nested([.text("First paragraph.", .note), .text("Second paragraph.", .note)], .note)
    )
  }

  func testBlockQuoteAlertHardBreakDoesNotPrefixBodyWithNewline() async {
    let markdown = "> [!NOTE]  \n> Body."

    guard let blockQuote = await blockQuote(in: markdown) else {
      XCTFail("Expected to find a BlockQuote in the parsed markdown")
      return
    }

    XCTAssertEqual(blockQuote.quoteTypes, .nested([.text("Body.", .note)], .note))
  }

  func testBlockQuoteAlertRequiresStandaloneLeadingTextNode() async {
    let examples = [
      "> Intro.\n>\n> [!NOTE]",
      "> [!NOTE] Tail",
      "> [!NOTE](https://example.com)",
      "> `[!NOTE]`",
      "> ![!NOTE](https://example.com/image.png)"
    ]

    for markdown in examples {
      guard let blockQuote = await blockQuote(in: markdown) else {
        XCTFail("Expected to find a BlockQuote for: \(markdown)")
        continue
      }
      XCTAssertNil(blockQuote.quoteTypes.alertKind, "Unexpected alert for: \(markdown)")
    }
  }

  func testAlertQuoteKeepsListsCodeAndTables() async {
    let markdown = """
    > [!WARNING]
    >
    > - Alert bullet
    >
    > ```swift
    > let value = 1
    > ```
    >
    > | First | Second |
    > | --- | --- |
    > | one | two |
    """

    guard let blockQuote = await blockQuote(in: markdown),
      case .nested(let children, .warning) = blockQuote.quoteTypes(config: .default)
    else {
      XCTFail("Expected a warning alert")
      return
    }

    XCTAssertTrue(children.contains { if case .block(.unorderedList) = $0 { true } else { false } })
    XCTAssertTrue(children.contains { if case .block(.codeBlock) = $0 { true } else { false } })
    XCTAssertTrue(children.contains { if case .block(.table) = $0 { true } else { false } })
  }

  /// Tests that a block quote without an alert marker renders as a plain quote.
  func testBlockQuoteWithoutAlertMarkerIsPlain() async {
    let markdown = """
    > Just a plain quote.
    """

    guard let blockQuote = await blockQuote(in: markdown) else {
      XCTFail("Expected to find a BlockQuote in the parsed markdown")
      return
    }

    XCTAssertNil(blockQuote.quoteTypes.alertKind)
  }

  private func blockQuote(in markdown: String) async -> BlockQuote? {
    let document = await parser.parse(text: markdown, option: .init(speculativeRewrite: false)).document
    return document.children.compactMap { $0 as? BlockQuote }.first
  }
}
