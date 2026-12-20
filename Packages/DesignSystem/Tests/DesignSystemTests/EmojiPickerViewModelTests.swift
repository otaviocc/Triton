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

import Testing
@testable import DesignSystem

@MainActor
struct EmojiPickerViewModelTests {

    @Test
    func `It should start empty and not searching`() {
        // When
        let viewModel = EmojiPickerViewModel()

        // Then
        #expect(
            viewModel.searchTerm.isEmpty,
            "It should have no search term"
        )
        #expect(
            !viewModel.isSearching,
            "It should not be searching"
        )
        #expect(
            viewModel.filteredEmojis.isEmpty,
            "It should have no search results"
        )
        #expect(
            viewModel.emojisByCategory.isEmpty,
            "It should have no emojis before loading"
        )
    }

    @Test
    func `It should group the bundled emojis by category`() async {
        // Given
        let viewModel = EmojiPickerViewModel()

        // When
        await viewModel.loadEmojis()

        // Then
        #expect(
            viewModel.emojisByCategory.mapValues(\.count) == [
                .smile: 163,
                .people: 361,
                .animal: 144,
                .food: 132,
                .travel: 218,
                .activities: 86,
                .objects: 255,
                .symbols: 221,
                .flags: 269
            ],
            "It should load every bundled emoji into its category"
        )
        #expect(
            viewModel.emojisByCategory[.smile]?.prefix(3).map(\.emoji) == ["😀", "😃", "😄"],
            "It should keep the emojis of a category in the order of the file"
        )
        #expect(
            viewModel.emojisByCategory[.flags]?.first?.emoji == "🏁",
            "It should put the flags in their own category"
        )
    }

    @Test
    func `It should not search when loading without a search term`() async {
        // Given
        let viewModel = EmojiPickerViewModel()

        // When
        await viewModel.loadEmojis()

        // Then
        #expect(
            !viewModel.isSearching,
            "It should not be searching"
        )
        #expect(
            viewModel.filteredEmojis.isEmpty,
            "It should have no search results"
        )
    }

    @Test
    func `It should have the same emojis and search results after loading again`() async {
        // Given
        let viewModel = EmojiPickerViewModel()
        await viewModel.loadEmojis()
        viewModel.searchTerm = "tada"

        // When
        await viewModel.loadEmojis()

        // Then
        #expect(
            viewModel.emojisByCategory[.activities]?.count == 86,
            "It should still have the 86 activities emojis"
        )
        #expect(
            viewModel.filteredEmojis.map(\.emoji) == ["🎉"],
            "It should still find only 🎉 for the search term"
        )
    }

    @Test(
        arguments: [
            ("tada", ["🎉"]),
            ("hooray", ["🙌", "🎉"]),
            ("grin", ["😀", "😁"]),
            ("GRIN", ["😀", "😁"]),
            ("Digital Garden", ["🌱", "🪴"]),
            ("popper", []),
            ("qqqq", [])
        ]
    )
    func `It should find the emojis whose tags or aliases contain the search term`(
        searchTerm: String,
        expectedEmojis: [String]
    ) async {
        // Given
        let viewModel = EmojiPickerViewModel()
        await viewModel.loadEmojis()

        // When
        viewModel.searchTerm = searchTerm

        // Then
        #expect(
            viewModel.isSearching,
            "It should be searching"
        )
        #expect(
            viewModel.filteredEmojis.map(\.emoji) == expectedEmojis,
            "It should match tags and aliases case-insensitively, not descriptions, in the order of the file"
        )
    }

    @Test
    func `It should search for a blank search term without trimming it`() async {
        // Given
        let viewModel = EmojiPickerViewModel()
        await viewModel.loadEmojis()

        // When
        viewModel.searchTerm = " "

        // Then
        #expect(
            viewModel.isSearching,
            "It should treat a space as a search"
        )
        #expect(
            viewModel.filteredEmojis.map(\.emoji) == ["🌱", "🪴", "🛟"],
            "It should match the keywords that contain a space"
        )
    }

    @Test
    func `It should stop searching when the search term is cleared`() async {
        // Given
        let viewModel = EmojiPickerViewModel()
        await viewModel.loadEmojis()
        viewModel.searchTerm = "grin"

        // When
        viewModel.searchTerm = ""

        // Then
        #expect(
            !viewModel.isSearching,
            "It should not be searching"
        )
        #expect(
            viewModel.filteredEmojis.isEmpty,
            "It should clear the search results"
        )
        #expect(
            viewModel.emojisByCategory[.smile]?.count == 163,
            "It should keep the emojis by category"
        )
    }

    @Test
    func `It should search with no results before the emojis are loaded`() {
        // Given
        let viewModel = EmojiPickerViewModel()

        // When
        viewModel.searchTerm = "tada"

        // Then
        #expect(
            viewModel.isSearching,
            "It should be searching"
        )
        #expect(
            viewModel.filteredEmojis.isEmpty,
            "It should have nothing to search yet"
        )
    }

    @Test
    func `It should apply the search term once the emojis are loaded`() async {
        // Given
        let viewModel = EmojiPickerViewModel()
        viewModel.searchTerm = "tada"

        // When
        await viewModel.loadEmojis()

        // Then
        #expect(
            viewModel.filteredEmojis.map(\.emoji) == ["🎉"],
            "It should search the emojis it has just loaded"
        )
    }
}

// swiftlint:enable identifier_name
