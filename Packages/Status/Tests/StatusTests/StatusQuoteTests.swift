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

import Foundation
import StatusPersistenceService
import Testing
@testable import Status

struct StatusQuoteTests {

    @Test
    func `It should quote a single-line status`() {
        // Given
        let status = Status(
            username: "otaviocc",
            statusID: "abc123",
            timestamp: 1.0,
            icon: "👨‍💻",
            content: "Coding."
        )

        // When
        let markdown = status.quoteMarkdown

        // Then
        #expect(
            markdown == "[@otaviocc](https://otaviocc.status.lol/abc123) wrote:\n\n> Coding.\n\n",
            "It should put the attribution before the quoted line"
        )
        #expect(
            markdown.hasSuffix("\n\n") && !markdown.hasSuffix("\n\n\n"),
            "It should end with exactly one blank line so the cursor lands on a fresh line"
        )
    }

    @Test
    func `It should quote every line of a multi-line status`() {
        // Given
        let status = Status(
            username: "otaviocc",
            statusID: "abc123",
            timestamp: 1.0,
            icon: "👨‍💻",
            content: "First line.\n\nThird line."
        )

        // When
        let markdown = status.quoteMarkdown

        // Then
        #expect(
            markdown == "[@otaviocc](https://otaviocc.status.lol/abc123) wrote:\n\n> First line.\n>\n> Third line.\n\n",
            "It should prefix every line and turn empty lines into a bare marker"
        )
    }

    @Test
    func `It should attribute the quote with a link to the status`() throws {
        // Given
        let status = Status(
            username: "someone",
            statusID: "xyz789",
            timestamp: 1.0,
            icon: "🤣",
            content: "Hello."
        )

        // When
        let attribution = try #require(
            status.quoteMarkdown.split(separator: "\n").first
        )

        // Then
        #expect(
            attribution == "[@someone](\(status.statusURL.absoluteString)) wrote:",
            "It should link the attribution to the status URL"
        )
        #expect(
            status.statusURL.absoluteString == "https://someone.status.lol/xyz789",
            "It should use the status URL for the address and status ID"
        )
    }
}

// swiftlint:enable identifier_name
