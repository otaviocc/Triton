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
struct ComposerTagsViewModelTests {

    @Test
    func `It should start with no tags, input or suggestions by default`() {
        // When
        let viewModel = ComposerTagsViewModel()

        // Then
        #expect(
            viewModel.tags.isEmpty,
            "It should have no tags"
        )
        #expect(
            viewModel.tagInput.isEmpty,
            "It should have no input"
        )
        #expect(
            viewModel.suggestedTags.isEmpty,
            "It should have no suggestions"
        )
    }

    @Test
    func `It should start with the tags it is given`() {
        // When
        let viewModel = makeViewModel(tags: ["swift", "macos"])

        // Then
        #expect(
            viewModel.tags == ["swift", "macos"],
            "It should keep the initial tags in their order"
        )
        #expect(
            viewModel.tagInput.isEmpty,
            "It should have no input"
        )
        #expect(
            viewModel.suggestedTags.isEmpty,
            "It should have no suggestions"
        )
    }

    @Test
    func `It should keep the initial tags without slugifying or deduplicating them`() {
        // When
        let viewModel = makeViewModel(tags: ["Swift UI", "Swift UI"])

        // Then
        #expect(
            viewModel.tags == ["Swift UI", "Swift UI"],
            "It should store the initial tags exactly as given"
        )
    }

    @Test(
        arguments: [
            ("swift", "swift"),
            ("  swift  ", "swift"),
            ("swift ui", "swift-ui"),
            ("Swift UI", "Swift-UI"),
            ("swift   ui", "swift-ui"),
            ("swift\tui\nkit", "swift-ui-kit"),
            ("swift,ios", "swift,ios"),
            ("swift_ui", "swift_ui"),
            ("#swift", "#swift")
        ]
    )
    func `It should add the slug of the typed tag and clear the input`(
        input: String,
        expectedTag: String
    ) {
        // Given
        let viewModel = makeViewModel(tagInput: input)

        // When
        viewModel.addTag(viewModel.tagInput)

        // Then
        #expect(
            viewModel.tags == [expectedTag],
            "It should trim the tag and join its words with hyphens, keeping case and punctuation"
        )
        #expect(
            viewModel.tagInput.isEmpty,
            "It should clear the input"
        )
    }

    @Test(
        arguments: ["", " ", "\t\n  "]
    )
    func `It should not add an empty tag but still clear the input`(
        input: String
    ) {
        // Given
        let viewModel = makeViewModel(tags: ["swift"], tagInput: input)

        // When
        viewModel.addTag(input)

        // Then
        #expect(
            viewModel.tags == ["swift"],
            "It should leave the tags unchanged"
        )
        #expect(
            viewModel.tagInput.isEmpty,
            "It should clear the input"
        )
    }

    @Test(
        arguments: ["swift-ui", "swift ui", "  swift   ui  "]
    )
    func `It should not add a tag whose slug is already added but still clear the input`(
        input: String
    ) {
        // Given
        let viewModel = makeViewModel(tags: ["swift-ui"], tagInput: input)

        // When
        viewModel.addTag(input)

        // Then
        #expect(
            viewModel.tags == ["swift-ui"],
            "It should not add the same slug twice"
        )
        #expect(
            viewModel.tagInput.isEmpty,
            "It should clear the input"
        )
    }

    @Test
    func `It should treat tags that differ only in case as different`() {
        // Given
        let viewModel = makeViewModel(tags: ["swift"])

        // When
        viewModel.addTag("Swift")

        // Then
        #expect(
            viewModel.tags == ["swift", "Swift"],
            "It should add the tag because the duplicate check is case sensitive"
        )
    }

    @Test
    func `It should append tags in the order they are added`() {
        // Given
        let viewModel = makeViewModel(tags: ["macos"])

        // When
        viewModel.addTag("swift")
        viewModel.addTag("ios")

        // Then
        #expect(
            viewModel.tags == ["macos", "swift", "ios"],
            "It should append each new tag after the existing ones"
        )
    }

    @Test
    func `It should not limit the number of tags`() {
        // Given
        let viewModel = makeViewModel()

        // When
        for index in 1...12 {
            viewModel.addTag("tag\(index)")
        }

        // Then
        #expect(
            viewModel.tags.count == 12,
            "It should keep every distinct tag"
        )
        #expect(
            viewModel.tags.last == "tag12",
            "It should keep the last tag added"
        )
    }

    @Test
    func `It should remove a tag`() {
        // Given
        let viewModel = makeViewModel(tags: ["swift", "ios", "macos"])

        // When
        viewModel.removeTag("ios")

        // Then
        #expect(
            viewModel.tags == ["swift", "macos"],
            "It should remove only the given tag and keep the order of the rest"
        )
    }

    @Test
    func `It should remove every copy of a tag`() {
        // Given
        let viewModel = makeViewModel(tags: ["swift", "ios", "swift"])

        // When
        viewModel.removeTag("swift")

        // Then
        #expect(
            viewModel.tags == ["ios"],
            "It should remove each tag equal to the given one"
        )
    }

    @Test(
        arguments: ["swift ui", "Swift-UI", "swift", "kotlin"]
    )
    func `It should remove only a tag that matches exactly`(
        tag: String
    ) {
        // Given
        let viewModel = makeViewModel(tags: ["swift-ui"])

        // When
        viewModel.removeTag(tag)

        // Then
        #expect(
            viewModel.tags == ["swift-ui"],
            "It should neither slugify nor ignore case when removing a tag"
        )
    }

    @Test
    func `It should leave the input alone when removing a tag`() {
        // Given
        let viewModel = makeViewModel(tags: ["swift"], tagInput: "io")

        // When
        viewModel.removeTag("swift")

        // Then
        #expect(
            viewModel.tagInput == "io",
            "It should keep what the user is typing"
        )
    }
}

// MARK: - Builders

extension ComposerTagsViewModelTests {

    func makeViewModel(
        tags: [String] = [],
        tagInput: String = ""
    ) -> ComposerTagsViewModel {
        let viewModel = ComposerTagsViewModel(tags: tags)
        viewModel.tagInput = tagInput
        return viewModel
    }
}

// swiftlint:enable identifier_name
