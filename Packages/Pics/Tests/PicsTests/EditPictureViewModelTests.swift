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

    @Test
    func `It should update the picture, refetch the pictures and dismiss`() async {
        // Given
        let repository = PicsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            caption: "Sunset",
            altText: "An orange sun",
            tags: ["sunset"],
            pictureID: "pic-1",
            repository: repository
        )
        viewModel.caption = "Sunset over the bay"
        viewModel.tagsViewModel.addTag("bay")

        // When
        viewModel.updatePicture()

        // Then
        #expect(
            viewModel.isSubmitDisabled && viewModel.shouldShowProgress,
            "It should disable submitting and show progress while the picture is being updated"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .updatePicture(
                    address: "alice",
                    pictureID: "pic-1",
                    caption: "Sunset over the bay",
                    alt: "An orange sun",
                    tags: ["sunset", "bay"]
                )
            ],
            "It should update the picture with its address, ID and the edited fields"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the picture is updated"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            repository.calls.last == .fetchPictures,
            "It should refetch the pictures after updating"
        )
        #expect(
            viewModel.shouldDismiss,
            "It should dismiss once the picture is updated and the pictures refetched"
        )

        await wait { !viewModel.shouldShowProgress }

        #expect(
            !viewModel.isSubmitDisabled && !viewModel.shouldShowProgress,
            "It should stop submitting"
        )
    }

    @Test
    func `It should stay open without refetching when updating fails`() async {
        // Given
        let repository = PicsRepositoryProtocolMock(failingMethods: [.updatePicture], suspendsCalls: true)
        let viewModel = makeViewModel(caption: "Sunset", repository: repository)

        viewModel.updatePicture()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitDisabled }

        // Then
        #expect(
            repository.calls.count == 1,
            "It should not refetch the pictures after a failed update"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
        #expect(
            !viewModel.isSubmitDisabled && !viewModel.shouldShowProgress,
            "It should enable submitting again so the user can retry"
        )
        #expect(
            viewModel.caption == "Sunset",
            "It should keep what the user typed"
        )
    }

    @Test
    func `It should stay open when refetching fails after a successful update`() async {
        // Given
        let repository = PicsRepositoryProtocolMock(failingMethods: [.fetchPictures], suspendsCalls: true)
        let viewModel = makeViewModel(caption: "Sunset", repository: repository)

        viewModel.updatePicture()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitDisabled }

        // Then
        #expect(
            repository.calls.map(\.method) == [.updatePicture, .fetchPictures],
            "It should have updated the picture before the refetch failed"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss even though the picture was updated"
        )
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting again"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        caption: String = "",
        altText: String = "",
        tags: [String] = [],
        pictureID: String = "pic-1",
        repository: PicsRepositoryProtocolMock = PicsRepositoryProtocolMock()
    ) -> EditPictureViewModel {
        EditPictureViewModel(
            address: "alice",
            caption: caption,
            altText: altText,
            tags: tags,
            pictureID: pictureID,
            repository: repository
        )
    }
}

// swiftlint:enable identifier_name
