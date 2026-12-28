//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License. See LICENSE in the project root for license information.
//

import Foundation
import Markdown
import SwiftUI

extension BlockQuote: BlockConvertible {
  var quoteTypes: BlockQuoteType {
    quoteTypes(config: .default)
  }

  func quoteTypes(config: MarkdownRenderConfig) -> BlockQuoteType {
    var finalQuoteTypes = [BlockQuoteType]()
    var alertKind: BlockQuoteAlertKind?

    for (index, child) in children.enumerated() {
      if let inlineContainer = child as? InlineContainer {
        if index == 0, let marker = Self.parseAlertMarker(in: inlineContainer) {
          let text = marker.content
            .map { $0.extractPlainText(removeHeading: false) }
            .joined()
          alertKind = marker.kind
          if !text.isEmpty {
            finalQuoteTypes.append(.text(text, marker.kind))
          }
        } else {
          finalQuoteTypes.append(.text(inlineContainer.extractPlainText(removeHeading: false), alertKind))
        }
      } else if let blockQuoteContainer = child as? BlockQuote {
        finalQuoteTypes.append(blockQuoteContainer.quoteTypes(config: config))
      } else if let block = child as? BlockConvertible {
        finalQuoteTypes.append(.block(block.convert(attributeContainer: NSAttributeContainer(), config: config)))
      }
    }

    return .nested(finalQuoteTypes, alertKind)
  }

  /// Recognizes a GitHub alert marker only when it is a standalone text node
  /// at the beginning of the quote. A following line break is consumed so the
  /// alert body doesn't start with an extra newline.
  static func parseAlertMarker(in inlineContainer: InlineContainer) -> (kind: BlockQuoteAlertKind, content: [Markup])? {
    let children = Array(inlineContainer.children)
    guard let text = children.first as? Markdown.Text,
      let kind = parseAlertTag(text.string)
    else {
      return nil
    }

    let remainder = Array(children.dropFirst())
    if remainder.isEmpty {
      return (kind, [])
    }
    guard remainder.first is Markdown.SoftBreak || remainder.first is Markdown.LineBreak else {
      return nil
    }
    return (kind, Array(remainder.dropFirst()))
  }

  private static func parseAlertTag(_ text: String) -> BlockQuoteAlertKind? {
    guard text.hasPrefix("[!"), text.last == "]",
      let kind = BlockQuoteAlertKind(rawValue: String(text.dropFirst(2).dropLast()).lowercased())
    else {
      return nil
    }
    return kind
  }

  func convert(attributeContainer: NSAttributeContainer, config: MarkdownRenderConfig) -> MarkdownRenderable {
    .blockQuote(id: id, item: .init(quoteType: quoteTypes(config: config)))
  }
}

struct BlockQuoteRenderable: Equatable {
  let quoteType: BlockQuoteType
}
