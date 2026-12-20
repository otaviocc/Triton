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

extension EditPictureViewModelTests {

    @Test
    func `It should update the picture, refetch the pictures of its address and dismiss`() async {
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
            repository.calls.last == .fetchAddressPictures(address: "alice"),
            "It should refetch the pictures of the address of the picture after updating"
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
    func `It should refetch the address of the picture it updated`() async {
        // Given
        let repository = PicsRepositoryProtocolMock()
        let viewModel = makeViewModel(address: "bob", caption: "Sunset", pictureID: "pic-9", repository: repository)

        // When
        viewModel.updatePicture()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls == [
                .updatePicture(address: "bob", pictureID: "pic-9", caption: "Sunset", alt: "", tags: []),
                .fetchAddressPictures(address: "bob")
            ],
            "It should update the picture of bob and refetch bob, whatever the address in the session"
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
    func `It should dismiss when refetching fails after a successful update`() async {
        // Given
        let repository = PicsRepositoryProtocolMock(failingMethods: [.fetchAddressPictures], suspendsCalls: true)
        let viewModel = makeViewModel(caption: "Sunset", repository: repository)

        viewModel.updatePicture()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls.map(\.method) == [.updatePicture, .fetchAddressPictures],
            "It should have updated the picture before the refetch failed"
        )
        #expect(
            viewModel.shouldDismiss,
            "It should dismiss because the picture was updated"
        )

        // When
        viewModel.updatePicture()
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls.map(\.method) == [.updatePicture, .fetchAddressPictures],
            "It should not update the picture again on a retry"
        )
    }

    @Test
    func `It should ignore a second submit while the picture is being updated`() async {
        // Given
        let repository = PicsRepositoryProtocolMock(failingMethods: [.updatePicture], suspendsCalls: true)
        let viewModel = makeViewModel(caption: "Sunset", repository: repository)

        viewModel.updatePicture()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.updatePicture()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        let firstCall = PicsRepositoryProtocolMock.Call.updatePicture(
            address: "alice",
            pictureID: "pic-1",
            caption: "Sunset",
            alt: "",
            tags: []
        )
        let retryCall = PicsRepositoryProtocolMock.Call.updatePicture(
            address: "alice",
            pictureID: "pic-1",
            caption: "Sunset over the bay",
            alt: "",
            tags: []
        )

        viewModel.caption = "Sunset over the bay"
        viewModel.updatePicture()
        await wait { repository.calls.contains(retryCall) }

        // Then
        #expect(
            repository.calls == [firstCall, retryCall],
            "It should update the picture once while it is in flight and accept the retry once the first attempt failed"
        )
    }

    @Test
    func `It should ignore a submit after the picture is updated`() async {
        // Given
        let repository = PicsRepositoryProtocolMock()
        let viewModel = makeViewModel(caption: "Sunset", repository: repository)

        viewModel.updatePicture()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.caption = "Sunset over the bay"
        viewModel.updatePicture()
        let isSubmittingAgain = viewModel.isSubmitting
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [
                .updatePicture(address: "alice", pictureID: "pic-1", caption: "Sunset", alt: "", tags: []),
                .fetchAddressPictures(address: "alice")
            ],
            "It should update the picture and refetch only once"
        )
    }
}

// swiftlint:enable identifier_name
