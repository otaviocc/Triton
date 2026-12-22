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

struct SVGPathParserTests {

    @Test(
        arguments: [
            ("M 1 2 L 3 4", "1 2 m 3 4 l"),
            ("m 1 2 l 3 4", "1 2 m 4 6 l"),
            ("M 1 2 H 5", "1 2 m 5 2 l"),
            ("M 1 2 h 5", "1 2 m 6 2 l"),
            ("M 1 2 V 5", "1 2 m 1 5 l"),
            ("M 1 2 v 5", "1 2 m 1 7 l"),
            ("M 1 2 C 3 4 5 6 7 8", "1 2 m 3 4 5 6 7 8 c"),
            ("M 1 2 c 3 4 5 6 7 8", "1 2 m 4 6 6 8 8 10 c"),
            ("M 1 2 L 3 4 Z", "1 2 m 3 4 l h"),
            ("M 1 2 L 3 4 z", "1 2 m 3 4 l h")
        ]
    )
    func `It should parse each command`(
        data: String,
        expected: String
    ) throws {
        // When
        let path = try #require(parse(data), "It should parse the path")

        // Then
        #expect(
            path.description == makePath(expected).description,
            "It should draw the command from the right origin"
        )
    }

    @Test(
        arguments: [
            ("M 1 2 3 4 5 6", "1 2 m 3 4 l 5 6 l"),
            ("m 1 2 3 4 5 6", "1 2 m 4 6 l 9 12 l"),
            ("M 1 2 L 3 4 5 6", "1 2 m 3 4 l 5 6 l"),
            ("M 1 2 l 3 4 5 6", "1 2 m 4 6 l 9 12 l"),
            ("M 1 2 h 3 4", "1 2 m 4 2 l 8 2 l"),
            ("M 0 0 C 1 1 2 2 3 3 4 4 5 5 6 6", "0 0 m 1 1 2 2 3 3 c 4 4 5 5 6 6 c"),
            ("M 0 0 c 1 1 2 2 3 3 4 4 5 5 6 6", "0 0 m 1 1 2 2 3 3 c 7 7 8 8 9 9 c")
        ]
    )
    func `It should repeat a command for extra arguments`(
        data: String,
        expected: String
    ) throws {
        // When
        let path = try #require(parse(data), "It should parse the path")

        // Then
        #expect(
            path.description == makePath(expected).description,
            "It should add one segment for each group of arguments"
        )
    }

    @Test(
        arguments: [
            ("M 0 0 C 1 2 3 4 5 5 S 8 9 10 10", "0 0 m 1 2 3 4 5 5 c 7 6 8 9 10 10 c"),
            ("M 0 0 c 1 2 3 4 5 5 s 3 4 5 5", "0 0 m 1 2 3 4 5 5 c 7 6 8 9 10 10 c"),
            ("M 0 0 C 1 2 3 4 5 5 S 8 9 10 10 14 15 16 16", "0 0 m 1 2 3 4 5 5 c 7 6 8 9 10 10 c 12 11 14 15 16 16 c"),
            ("M 1 2 S 3 4 5 6", "1 2 m 1 2 3 4 5 6 c"),
            ("M 0 0 C 1 2 3 4 5 5 L 6 6 S 8 9 10 10", "0 0 m 1 2 3 4 5 5 c 6 6 l 6 6 8 9 10 10 c"),
            ("M 1 1 C 1 2 3 4 5 5 Z S 8 9 10 10", "1 1 m 1 2 3 4 5 5 c h 1 1 8 9 10 10 c")
        ]
    )
    func `It should reflect the previous control point in a smooth curve`(
        data: String,
        expected: String
    ) throws {
        // When
        let path = try #require(parse(data), "It should parse the path")

        // Then
        #expect(
            path.description == makePath(expected).description,
            "It should reflect only the control point of a preceding curve"
        )
    }

    @Test(
        arguments: [
            "M1,2L-3,-4",
            "M1 2L-3-4",
            "M 1,2 L -3 , -4",
            "M1 2\n\tL-3-4",
            "M+1 2L-3-4",
            "M1e0 2L-.3e1-4"
        ]
    )
    func `It should accept every separator`(
        data: String
    ) throws {
        // When
        let path = try #require(parse(data), "It should parse the path")

        // Then
        #expect(
            path.description == makePath("1 2 m -3 -4 l").description,
            "It should read the same numbers"
        )
    }

    @Test
    func `It should split numbers at a second decimal point`() throws {
        // When
        let path = try #require(parse("M.5.25L1.5.75"), "It should parse the path")

        // Then
        #expect(
            path.description == makePath("0.5 0.25 m 1.5 0.75 l").description,
            "It should start a new number at the second decimal point"
        )
    }

    @Test
    func `It should continue from the start of a closed subpath`() throws {
        // When
        let path = try #require(parse("M 1 2 L 5 6 Z m 10 10 l 1 1"), "It should parse the path")

        // Then
        #expect(
            path.description == makePath("1 2 m 5 6 l h 11 12 m 12 13 l").description,
            "It should resolve relative coordinates against the start of the subpath"
        )
    }

    @Test(
        arguments: [
            "",
            "L 1 2",
            "1 2",
            "M",
            "M 1",
            "M 1 2 L 3",
            "M 1 2 C 3 4 5 6 7",
            "M 1 2 L 3 four",
            "M 1 2 Z 3",
            "M 1 2 A 1 1 0 0 0 3 4",
            "M 1 2 L 3 4 #"
        ]
    )
    func `It should reject malformed path data`(
        data: String
    ) {
        // Then
        #expect(
            parse(data) == nil,
            "It should not return a partial path"
        )
    }

    // MARK: - Private

    private func parse(
        _ data: String
    ) -> Path? {
        var parser = SVGPathParser(data)

        return parser.parse()
    }

    private func makePath(
        _ description: String
    ) -> Path {
        Path(description) ?? Path()
    }
}

// swiftlint:enable identifier_name
