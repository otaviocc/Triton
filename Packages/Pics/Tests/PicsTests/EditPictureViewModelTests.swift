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
@testable import Pics

@MainActor
struct EditPictureViewModelTests {

    @Test
    func `It should start from the picture it edits`() {
        // When
        let viewModel = makeViewModel(
            caption: "Sunset",
            altText: "An orange sun",
            tags: ["sunset", "bay"],
            pictureID: "pic-1"
        )

        // Then
        #expect(
            viewModel.caption == "Sunset" && viewModel.altText == "An orange sun",
            "It should prefill the caption and the alt text"
        )
        #expect(
            viewModel.tagsViewModel.tags == ["sunset", "bay"],
            "It should prefill the tags"
        )
        #expect(
            viewModel.pictureID == "pic-1",
            "It should keep the ID of the picture"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting a prefilled caption"
        )
        #expect(
            !viewModel.shouldShowProgress && !viewModel.shouldDismiss,
            "It should neither show progress nor dismiss"
        )
    }

    @Test(arguments: ["", "   ", "\n\t"])
    func `It should disable submitting without a caption`(
        caption: String
    ) {
        // When
        let viewModel = makeViewModel(caption: caption, altText: "An orange sun")

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should require a caption that is not only whitespace, whatever the alt text"
        )
    }

    @Test
    func `It should enable and disable submitting as the caption changes`() {
        // Given
        let viewModel = makeViewModel(caption: "")

        // When
        viewModel.caption = "Sunset"

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting once there is a caption"
        )

        // When
        viewModel.caption = "  "

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting again when the caption is cleared"
        )
    }
}

// MARK: - Builders

extension EditPictureViewModelTests {

    func makeViewModel(
        address: String = "alice",
        caption: String = "",
        altText: String = "",
        tags: [String] = [],
        pictureID: String = "pic-1",
        repository: PicsRepositoryProtocolMock = PicsRepositoryProtocolMock()
    ) -> EditPictureViewModel {
        EditPictureViewModel(
            address: address,
            caption: caption,
            altText: altText,
            tags: tags,
            pictureID: pictureID,
            repository: repository
        )
    }
}

// swiftlint:enable identifier_name
