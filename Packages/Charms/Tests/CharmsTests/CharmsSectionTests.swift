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

import CharmsPersistenceService
import Testing
@testable import Charms

@MainActor
struct CharmsSectionTests {

    // MARK: - Properties

    private let charms: [Charm] = [
        .make("cafe", name: "The Café Charm", details: "For regulars.", categoryName: "Words"),
        .make("tea", name: "The Tea Charm", details: "For those who skip the cafe.", categoryName: "Character"),
        .make("zine", name: "The Zine Charm", details: "For self-publishers.", categoryName: "Words"),
        .make("early", name: "The Early Charm", details: "For early birds.", categoryName: "omg.lol Milestones")
    ]

    // MARK: - Tests

    @Test(arguments: ["", "  \n"])
    func `It should group every charm by category name without a search`(
        searchText: String
    ) {
        // When
        let sections = CharmsSection.makeSections(of: charms.map(CharmItem.init), matching: searchText)

        // Then
        #expect(
            sections.map(\.title) == ["Character", "omg.lol Milestones", "Words"],
            "It should sort the categories by name, ignoring case"
        )
        #expect(
            sections.map { $0.charms.map(\.id) } == [["tea"], ["early"], ["cafe", "zine"]],
            "It should keep the order of the charms in each category"
        )
    }

    @Test(
        arguments: [
            ("CAFE", ["tea", "cafe"]),
            (" zine ", ["zine"]),
            ("birds", ["early"]),
            ("Words", []),
            ("nothing", [])
        ]
    )
    func `It should search the names and descriptions`(
        searchText: String,
        expected: [String]
    ) {
        // When
        let sections = CharmsSection.makeSections(of: charms.map(CharmItem.init), matching: searchText)

        // Then
        #expect(
            sections.flatMap(\.charms).map(\.id) == expected,
            "It should ignore case, accents and surrounding spaces, and leave out empty categories"
        )
    }

    @Test(
        arguments: [
            ("antisub", ["badge"]),
            ("Antisub lifetime", ["badge"]),
            ("neatnik", []),
            ("https", []),
            ("](", [])
        ]
    )
    func `It should search the visible text of a description with a Markdown link`(
        searchText: String,
        expected: [String]
    ) {
        // Given
        let charm = Charm.make(
            "badge",
            details: "For [Antisub](https://www.neatnik.net/antisub) lifetime members."
        )

        // When
        let sections = CharmsSection.makeSections(of: [CharmItem(charm: charm)], matching: searchText)

        // Then
        #expect(
            sections.flatMap(\.charms).map(\.id) == expected,
            "It should find the words of the link, but not its address or its Markdown syntax"
        )
    }
}

// swiftlint:enable identifier_name
