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

extension ComposerTagsViewModelTests {

    @Test(
        arguments: [
            ("swift", ["swift", "swiftui", "SwiftData"]),
            ("SWIFT", ["swift", "swiftui", "SwiftData"]),
            ("  ios  ", ["ios"]),
            ("os", ["ios", "macos"]),
            ("data", ["SwiftData"]),
            ("swift ui", []),
            ("kotlin", [])
        ]
    )
    func `It should suggest the existing tags that contain the slug of the input`(
        input: String,
        expectedSuggestions: [String]
    ) {
        // Given
        let viewModel = makeViewModel(tagInput: input)

        // When
        viewModel.updateTagSuggestions(from: ["swift", "swiftui", "ios", "macos", "SwiftData"])

        // Then
        #expect(
            viewModel.suggestedTags == expectedSuggestions,
            "It should match case-insensitively, in the order of the existing tags"
        )
    }

    @Test
    func `It should ignore diacritics when suggesting tags`() {
        // Given
        let viewModel = makeViewModel(tagInput: "cafe")

        // When
        viewModel.updateTagSuggestions(from: ["café", "tea"])

        // Then
        #expect(
            viewModel.suggestedTags == ["café"],
            "It should match an existing tag that differs only in accents"
        )
    }

    @Test(
        arguments: ["", "   ", "\n\t"]
    )
    func `It should clear the suggestions when the input is empty`(
        input: String
    ) {
        // Given
        let viewModel = makeViewModel(tagInput: "sw")
        viewModel.updateTagSuggestions(from: ["swift"])
        viewModel.tagInput = input

        // When
        viewModel.updateTagSuggestions(from: ["swift"])

        // Then
        #expect(
            viewModel.suggestedTags.isEmpty,
            "It should suggest nothing for an empty or blank input"
        )
    }

    @Test
    func `It should not suggest tags that are already added`() {
        // Given
        let viewModel = makeViewModel(tags: ["swiftui"], tagInput: "swift")

        // When
        viewModel.updateTagSuggestions(from: ["swift", "swiftui", "swiftdata"])

        // Then
        #expect(
            viewModel.suggestedTags == ["swift", "swiftdata"],
            "It should leave out the tag that is already added"
        )
    }

    @Test
    func `It should suggest an added tag that differs in case`() {
        // Given
        let viewModel = makeViewModel(tags: ["Swift"], tagInput: "swift")

        // When
        viewModel.updateTagSuggestions(from: ["swift"])

        // Then
        #expect(
            viewModel.suggestedTags == ["swift"],
            "It should compare added tags case-sensitively"
        )
    }

    @Test
    func `It should suggest at most five tags`() {
        // Given
        let viewModel = makeViewModel(tagInput: "tag")

        // When
        viewModel.updateTagSuggestions(from: ["tag-g", "tag-f", "tag-e", "tag-d", "tag-c", "tag-b", "tag-a"])

        // Then
        #expect(
            viewModel.suggestedTags == ["tag-g", "tag-f", "tag-e", "tag-d", "tag-c"],
            "It should keep the first five matches in their original order"
        )
    }

    @Test
    func `It should repeat an existing tag that appears twice`() {
        // Given
        let viewModel = makeViewModel(tagInput: "sw")

        // When
        viewModel.updateTagSuggestions(from: ["swift", "swift"])

        // Then
        #expect(
            viewModel.suggestedTags == ["swift", "swift"],
            "It should not deduplicate the existing tags"
        )
    }

    @Test
    func `It should keep the suggestions when a tag is removed`() {
        // Given
        let viewModel = makeViewModel(tags: ["swift"], tagInput: "sw")
        viewModel.updateTagSuggestions(from: ["swift", "swiftui"])

        // When
        viewModel.removeTag("swift")

        // Then
        #expect(
            viewModel.suggestedTags == ["swiftui"],
            "It should not refresh the suggestions until they are updated again"
        )
    }

    @Test
    func `It should add the first suggestion and clear the input`() throws {
        // Given
        let viewModel = makeViewModel(tags: ["ios"], tagInput: "swift")
        viewModel.updateTagSuggestions(from: ["swiftui", "swift"])

        // When
        try viewModel.selectFirstTagSuggestion()

        // Then
        #expect(
            viewModel.tags == ["ios", "swiftui"],
            "It should add the first suggestion after the existing tags"
        )
        #expect(
            viewModel.tagInput.isEmpty,
            "It should clear the input"
        )
        #expect(
            viewModel.suggestedTags == ["swiftui", "swift"],
            "It should not refresh the suggestions until they are updated again"
        )
    }

    @Test
    func `It should add the slug of a suggestion that is not a slug`() throws {
        // Given
        let viewModel = makeViewModel(tagInput: "data")
        viewModel.updateTagSuggestions(from: ["Swift Data"])

        // When
        try viewModel.selectFirstTagSuggestion()

        // Then
        #expect(
            viewModel.tags == ["Swift-Data"],
            "It should slugify the suggestion like a typed tag"
        )
    }

    @Test
    func `It should throw when selecting a suggestion before any are made`() {
        // Given
        let viewModel = makeViewModel(tags: ["ios"], tagInput: "swift")

        // Then
        #expect(
            throws: ComposerTagsViewModel.TagSelectionError.noSuggestions,
            "It should report that there are no suggestions"
        ) {
            try viewModel.selectFirstTagSuggestion()
        }
        #expect(
            viewModel.tags == ["ios"],
            "It should leave the tags unchanged"
        )
        #expect(
            viewModel.tagInput == "swift",
            "It should keep the input"
        )
    }

    @Test
    func `It should throw when no existing tag matches the input`() {
        // Given
        let viewModel = makeViewModel(tagInput: "kotlin")
        viewModel.updateTagSuggestions(from: ["swift", "ios"])

        // Then
        #expect(
            throws: ComposerTagsViewModel.TagSelectionError.noSuggestions,
            "It should report that there are no suggestions"
        ) {
            try viewModel.selectFirstTagSuggestion()
        }
        #expect(
            viewModel.tags.isEmpty,
            "It should not add a tag"
        )
        #expect(
            viewModel.tagInput == "kotlin",
            "It should keep the input"
        )
    }
}

// swiftlint:enable identifier_name
