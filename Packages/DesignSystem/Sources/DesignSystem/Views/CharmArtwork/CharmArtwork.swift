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

struct CharmArtwork: Equatable {

    // MARK: - Nested types

    struct Layer: Equatable {

        let path: Path
        let fill: Color
    }

    // MARK: - Properties

    static let placeholder = CharmArtwork(
        size: CGSize(width: 512, height: 512),
        layers: [
            Layer(
                path: Path(
                    roundedRect: CGRect(x: 64, y: 0, width: 384, height: 512),
                    cornerRadius: 64,
                    style: .circular
                ),
                fill: .secondary.opacity(0.2)
            )
        ]
    )

    let size: CGSize
    let layers: [Layer]
}

// MARK: - Parsing

extension CharmArtwork {

    init?(
        svg: String
    ) {
        let delegate = CharmSVGParserDelegate()
        let parser = XMLParser(data: Data(svg.utf8))
        parser.delegate = delegate

        guard
            parser.parse(),
            let size = delegate.size,
            !delegate.layers.isEmpty
        else {
            return nil
        }

        self.init(size: size, layers: delegate.layers)
    }
}
