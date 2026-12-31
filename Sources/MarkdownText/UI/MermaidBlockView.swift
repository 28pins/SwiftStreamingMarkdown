//
//  Copyright (c) Microsoft Corporation. All rights reserved.
//  Licensed under the MIT License. See LICENSE in the project root for license information.
//

import BeautifulMermaid
import Combine
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Renders a fenced ` ```mermaid ` code block as a diagram.
///
/// Streaming source stays in the standard code block until it has been quiet
/// for 300 milliseconds. Mermaid parsing and layout then run in the dependency's
/// asynchronous renderer, away from the main actor.
struct MermaidBlockView: View {
  @Environment(\.markdownConfig) private var config: MarkdownRenderConfig
  @Environment(\.colorScheme) private var colorScheme

  let code: String

  @StateObject private var renderState = MermaidBlockRenderState()
  private let shouldPrepare: Bool

  init(
    code: String,
    renderState: MermaidBlockRenderState? = nil,
    shouldPrepare: Bool = true
  ) {
    self.code = code
    self.shouldPrepare = shouldPrepare
    _renderState = StateObject(wrappedValue: renderState ?? MermaidBlockRenderState())
  }

  private var theme: DiagramTheme {
    config.mermaidConfig.theme.diagramTheme(for: colorScheme)
  }

  private var renderRequest: RenderRequest {
    RenderRequest(source: code, theme: config.mermaidConfig.theme, colorScheme: colorScheme)
  }

  var body: some View {
    Group {
      if let preparedDiagram = renderState.preparedDiagram,
        let preparedTheme = renderState.preparedTheme,
        renderState.parseError == nil {
        PreparedMermaidCanvas(diagram: preparedDiagram, theme: preparedTheme)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("Mermaid diagram")
          .accessibilityValue(code)
      } else {
        CodeBlockView(language: "mermaid", code: code)
      }
    }
    .task(id: renderRequest) {
      guard shouldPrepare else { return }
      await renderState.prepare(code: code, theme: theme)
    }
  }
}

@MainActor
final class MermaidBlockRenderState: ObservableObject {
  @Published private(set) var preparedDiagram: PreparedDiagram?
  @Published private(set) var preparedTheme: DiagramTheme?
  @Published private(set) var parseError: Error?
  private var requestID = UUID()
  private var preparedSource: String?

  func prepare(
    code: String,
    theme: DiagramTheme,
    debounce: Duration = .milliseconds(300)
  ) async {
    if preparedDiagram != nil, preparedSource == code, preparedTheme == theme {
      return
    }
    let currentRequestID = UUID()
    requestID = currentRequestID
    preparedDiagram = nil
    preparedTheme = nil
    preparedSource = nil
    parseError = nil
    guard !code.isEmpty else { return }

    do {
      try await Task.sleep(for: debounce)
      try Task.checkCancellation()
      let diagram = try await MermaidRenderer.prepareAsync(source: code, theme: theme)
      try Task.checkCancellation()
      guard requestID == currentRequestID else { return }
      preparedDiagram = diagram
      preparedTheme = theme
      preparedSource = code
    } catch is CancellationError {
      return
    } catch {
      guard requestID == currentRequestID, !Task.isCancelled else { return }
      parseError = error
    }
  }
}

private struct RenderRequest: Hashable {
  let source: String
  let theme: MermaidConfig.Theme
  let colorScheme: ColorScheme
}

struct PreparedMermaidCanvas: View {
  let diagram: PreparedDiagram
  let theme: DiagramTheme

  var body: some View {
    GeometryReader { geometry in
      Canvas { graphicsContext, size in
        let bounds = diagram.bounds
        guard bounds.width > 0, bounds.height > 0, size.width > 0, size.height > 0 else { return }
        let scale = min(size.width / bounds.width, size.height / bounds.height)
        let offsetX = (size.width - bounds.width * scale) / 2
        let offsetY = (size.height - bounds.height * scale) / 2

        // BeautifulMermaid's prepared renderer draws in a top-left coordinate system.
        graphicsContext.withCGContext { context in
          context.saveGState()
          if !theme.transparent {
            context.setFillColor(theme.background.cgColor)
            context.fill(CGRect(origin: .zero, size: size))
          }
          context.translateBy(x: offsetX, y: offsetY)
          context.scaleBy(x: scale, y: scale)
          context.translateBy(x: -bounds.minX, y: -bounds.minY)
          #if canImport(UIKit)
          UIGraphicsPushContext(context)
          #endif
          diagram.render(context, bounds)
          #if canImport(UIKit)
          UIGraphicsPopContext()
          #endif
          context.restoreGState()
        }
      }
      .frame(width: geometry.size.width, height: geometry.size.height)
    }
    .aspectRatio(diagram.bounds.width / max(diagram.bounds.height, 1), contentMode: .fit)
    .frame(maxWidth: .infinity)
  }
}
