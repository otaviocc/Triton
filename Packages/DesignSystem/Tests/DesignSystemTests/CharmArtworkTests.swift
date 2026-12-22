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

// swiftlint:disable identifier_name

import SwiftUI
import Testing
@testable import DesignSystem

struct CharmArtworkTests {

    @Test
    func `It should parse the background and the nested artwork in order`() throws {
        // Given
        let svg = makeSVG(
            """
            <path d="M 0 0 L 512 0 L 512 512 Z" fill="#faa2c1"/>
            <svg x="106" y="106" width="300" height="300" viewBox="0 0 640 640">
            <path fill="#ffffff" d="M0 0L640 0L640 640z"/>
            </svg>
            <path d="M 0 0 L 10 10" fill="#000000"/>
            """
        )

        // When
        let artwork = try #require(CharmArtwork(svg: svg), "It should parse the artwork")

        // Then
        #expect(
            artwork.size == CGSize(width: 512, height: 512),
            "It should take its size from the outer viewBox"
        )
        #expect(
            artwork.layers.map(\.fill) == [
                Color(.sRGB, red: 250 / 255, green: 162 / 255, blue: 193 / 255),
                Color(.sRGB, red: 1, green: 1, blue: 1),
                Color(.sRGB, red: 0, green: 0, blue: 0)
            ],
            "It should keep the fills in document order"
        )
        #expect(
            artwork.layers.map(\.path.boundingRect) == [
                CGRect(x: 0, y: 0, width: 512, height: 512),
                CGRect(x: 106, y: 106, width: 300, height: 300),
                CGRect(x: 0, y: 0, width: 10, height: 10)
            ],
            "It should apply the nested transform only inside the nested element"
        )
    }

    @Test(
        arguments: [
            ("0 0 200 100", CGRect(x: 10, y: 45, width: 100, height: 50)),
            ("0 0 100 200", CGRect(x: 35, y: 20, width: 50, height: 100)),
            ("-50,-50,100,100", CGRect(x: 60, y: 70, width: 100, height: 100))
        ]
    )
    func `It should fit and centre the nested viewBox`(
        viewBox: String,
        expected: CGRect
    ) throws {
        // Given
        let numbers = viewBox.split { " ,".contains($0) }
        let svg = makeSVG(
            """
            <svg x="10" y="20" width="100" height="100" viewBox="\(viewBox)">
            <path fill="#ffffff" d="M0 0H\(numbers[2])V\(numbers[3])z"/>
            </svg>
            """
        )

        // When
        let artwork = try #require(CharmArtwork(svg: svg), "It should parse the artwork")

        // Then
        #expect(
            artwork.layers.first?.path.boundingRect == expected,
            "It should scale uniformly and centre the artwork"
        )
    }

    @Test(
        arguments: [
            ("0.4", 0.4),
            (".4", 0.4),
            ("2", 1),
            ("-1", 0)
        ]
    )
    func `It should apply the opacity to the fill`(
        opacity: String,
        expected: Double
    ) throws {
        // Given
        let svg = makeSVG("<path d=\"M0 0L1 1\" fill=\"#ff0000\" opacity=\"\(opacity)\"/>")

        // When
        let artwork = try #require(CharmArtwork(svg: svg), "It should parse the artwork")

        // Then
        #expect(
            artwork.layers.first?.fill == Color(.sRGB, red: 1, green: 0, blue: 0, opacity: expected),
            "It should clamp the opacity between zero and one"
        )
    }

    @Test(
        arguments: [
            "",
            "not an svg",
            "<svg viewBox=\"0 0 512 512\"></svg>",
            "<svg viewBox=\"0 0 512 512\"><path d=\"M0 0L1 1\" fill=\"#ffffff\"/>",
            "<svg><path d=\"M0 0L1 1\" fill=\"#ffffff\"/></svg>",
            "<svg viewBox=\"0 0 0 0\"><path d=\"M0 0L1 1\" fill=\"#ffffff\"/></svg>",
            "<svg viewBox=\"0 0 512\"><path d=\"M0 0L1 1\" fill=\"#ffffff\"/></svg>",
            "<path d=\"M0 0L1 1\" fill=\"#ffffff\"/>",
            "<svg viewBox=\"0 0 512 512\"><path fill=\"#ffffff\"/></svg>",
            "<svg viewBox=\"0 0 512 512\"><path d=\"M0 0L1\" fill=\"#ffffff\"/></svg>",
            "<svg viewBox=\"0 0 512 512\"><path d=\"M0 0L1 1\"/></svg>",
            "<svg viewBox=\"0 0 512 512\"><path d=\"M0 0L1 1\" fill=\"#+fffff\"/></svg>",
            "<svg viewBox=\"0 0 512 512\"><path d=\"M0 0L1 1\" fill=\"red\"/></svg>",
            "<svg viewBox=\"0 0 512 512\"><svg viewBox=\"0 0 1 1\"><path d=\"M0 0L1 1\" fill=\"#ffffff\"/></svg></svg>",
            "<svg viewBox=\"0 0 512 512\"><path d=\"M0 0L1 1\" fill=\"#ffffff\"/><circle r=\"1\"/></svg>"
        ]
    )
    func `It should reject a malformed SVG`(
        svg: String
    ) {
        // Then
        #expect(
            CharmArtwork(svg: svg) == nil,
            "It should not return a partial artwork"
        )
    }

    @Test
    @MainActor
    func `It should parse the SVG only when it changes`() {
        // Given
        let first = makeSVG("<path d=\"M0 0L1 1\" fill=\"#ffffff\"/>")
        let second = makeSVG("<path d=\"M0 0L2 2\" fill=\"#000000\"/>")
        var parsed: [String] = []
        let cache = CharmArtworkCache { svg in
            parsed.append(svg)
            return CharmArtwork(svg: svg)
        }

        // When
        let artworks = [first, first, second, second].map { cache.artwork(for: $0) }

        // Then
        #expect(
            parsed == [first, second],
            "It should parse each SVG once"
        )
        #expect(
            artworks == [first, first, second, second].map { CharmArtwork(svg: $0) },
            "It should return the artwork of the SVG it was asked for"
        )
    }

    @Test
    @MainActor
    func `It should parse an unparseable SVG only once`() {
        // Given
        var parsed: [String] = []
        let cache = CharmArtworkCache { svg in
            parsed.append(svg)
            return CharmArtwork(svg: svg)
        }

        // When
        let artworks = ["<svg", "<svg"].map { cache.artwork(for: $0) }

        // Then
        #expect(
            parsed == ["<svg"],
            "It should remember that the SVG could not be parsed"
        )
        #expect(
            artworks == [nil, nil],
            "It should have no artwork"
        )
    }

    @Test
    @MainActor
    func `It should drop the artwork without parsing when there is no SVG`() {
        // Given
        let svg = makeSVG("<path d=\"M0 0L1 1\" fill=\"#ffffff\"/>")
        var parsed: [String] = []
        let cache = CharmArtworkCache { svg in
            parsed.append(svg)
            return CharmArtwork(svg: svg)
        }

        // When
        let artworks = [nil, nil, svg, nil, nil].map { cache.artwork(for: $0) }

        // Then
        #expect(
            parsed == [svg],
            "It should parse only the SVG"
        )
        #expect(
            artworks == [nil, nil, CharmArtwork(svg: svg), nil, nil],
            "It should have artwork only for the SVG"
        )
    }

    // MARK: - Private

    private func makeSVG(
        _ content: String
    ) -> String {
        "<svg viewBox=\"0 0 512 512\" xmlns=\"http://www.w3.org/2000/svg\">\(content)</svg>"
    }
}

// swiftlint:enable identifier_name
