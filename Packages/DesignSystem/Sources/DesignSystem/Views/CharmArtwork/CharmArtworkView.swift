// MIT License
//
// Copyright (c) 2026 Otávio Cordeiro
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all
// copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
// SOFTWARE.

import SwiftUI

/// A decorative view that draws a charm from its SVG source, scaled to fit, or a neutral placeholder.
///
/// The view is hidden from accessibility, so callers provide the label.
public struct CharmArtworkView: View {

    // MARK: - Properties

    private let svg: String?

    @State private var cache = CharmArtworkCache()

    // MARK: - Lifecycle

    /// Initializes a charm artwork view.
    ///
    /// - Parameter svg: The charm's SVG source. The placeholder is shown when it is `nil` or cannot be parsed.
    public init(
        svg: String?
    ) {
        self.svg = svg
    }

    // MARK: - Public

    public var body: some View {
        let artwork = cache.artwork(for: svg) ?? .placeholder

        Canvas { context, size in
            context.scaleBy(
                x: size.width / artwork.size.width,
                y: size.height / artwork.size.height
            )

            for layer in artwork.layers {
                context.fill(layer.path, with: .color(layer.fill))
            }
        }
        .aspectRatio(artwork.size, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        HStack(spacing: 16) {
            CharmArtworkView(
                svg: """
                <svg viewBox="0 0 512 512" xmlns="http://www.w3.org/2000/svg"><path d="M 384 0 C 419.3 0 448 28.7 448 64 L 448 448 C 448 483.3 419.3 512 384 512 L 128 512 C 92.7 512 64 483.3 64 448 L 64 64 C 64 28.7 92.7 0 128 0 L 384 0 Z" fill="#faa2c1"/><svg x="106" y="106" width="300" height="300" viewBox="0 0 640 640"><path fill="#ffffff" d="M160 72C160 110.9 183.4 131.4 199.1 145.1L200.2 146.1C216.5 160.4 224 167.9 224 184C224 197.3 234.7 208 248 208C261.3 208 272 197.3 272 184C272 145.1 248.6 124.6 232.9 110.9L231.8 109.9C215.5 95.7 208 88.1 208 72C208 58.7 197.3 48 184 48C170.7 48 160 58.7 160 72zM272 72C272 110.9 295.4 131.4 311.1 145.1L312.2 146.1C328.5 160.4 336 167.9 336 184C336 197.3 346.7 208 360 208C373.3 208 384 197.3 384 184C384 145.1 360.6 124.6 344.9 110.9L343.8 109.9C327.5 95.7 320 88.1 320 72C320 58.7 309.3 48 296 48C282.7 48 272 58.7 272 72z"/><path fill="#76502d" d="M128 256C110.3 256 96 270.3 96 288L96 480C96 533 139 576 192 576L384 576C425.8 576 461.4 549.3 474.5 512L480 512C550.7 512 608 454.7 608 384C608 313.3 550.7 256 480 256L128 256zM480 320C515.3 320 544 348.7 544 384C544 419.3 515.3 448 480 448L480 320z"/></svg></svg>
                """
            )

            CharmArtworkView(
                svg: """
                <svg viewBox="0 0 512 512" xmlns="http://www.w3.org/2000/svg"><path d="M 384 0 C 419.3 0 448 28.7 448 64 L 448 448 C 448 483.3 419.3 512 384 512 L 128 512 C 92.7 512 64 483.3 64 448 L 64 64 C 64 28.7 92.7 0 128 0 L 384 0 Z" fill="#a9e34b"/><svg x="106" y="106" width="300" height="300" viewBox="0 0 640 640"><path fill="#fa5252" d="M224 160L224 163.6C224 179.3 236.7 192 252.4 192L387.5 192C403.2 192 415.9 179.3 415.9 163.6L415.9 160C415.9 107 372.9 64 319.9 64C266.9 64 223.9 107 223.9 160zM296 344L296 574.2C303.8 575.4 311.8 576 320 576C328.2 576 336.2 575.4 344 574.2L344 344C344 330.7 333.3 320 320 320C306.7 320 296 330.7 296 344z"/><path fill="#242525" d="M563.2 217.6C577.3 207 580.2 186.9 569.6 172.8C559 158.7 538.9 155.8 524.8 166.4L416 248C403.7 242.9 390.2 240 376 240L264 240C249.8 240 236.3 242.8 224 248L115.2 166.4C101.1 155.8 81 158.7 70.4 172.8C59.8 186.9 62.7 207 76.8 217.6L174.6 290.9C169.3 299.8 165.3 309.6 162.8 320L64 320C46.3 320 32 334.3 32 352C32 369.7 46.3 384 64 384L160 384L160 416C160 418.6 160.1 421.3 160.2 423.9L76.8 486.4C62.7 497 59.8 517.1 70.4 531.2C81 545.3 101.1 548.2 115.2 537.6L178.3 490.3C201.5 534.5 244.8 566.5 296 574.2L296 344C296 330.7 306.7 320 320 320C333.3 320 344 330.7 344 344L344 574.2C395.2 566.5 438.5 534.5 461.7 490.3L524.8 537.6C538.9 548.2 559 545.3 569.6 531.2C580.2 517.1 577.3 497 563.2 486.4L479.8 423.9C479.9 421.3 480 418.7 480 416L480 384L576 384C593.7 384 608 369.7 608 352C608 334.3 593.7 320 576 320L477.2 320C474.7 309.6 470.7 299.8 465.4 290.9L563.2 217.6z"/></svg></svg>
                """
            )

            CharmArtworkView(svg: nil)
        }
        .frame(height: 128)
        .padding()
    }

#endif
