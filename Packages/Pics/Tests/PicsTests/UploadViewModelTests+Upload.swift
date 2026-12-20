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
import Testing
import UniformTypeIdentifiers
@testable import Pics

extension UploadViewModelTests {

    @Test
    func `It should disable submitting until there is an image and a caption`() {
        // Given
        let viewModel = makeViewModel()

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting an empty form"
        )

        // When
        viewModel.caption = "Sunset"

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting without an image"
        )

        // When
        viewModel.imageData = Data([0x01])

        // Then
        #expect(
            !viewModel.isSubmitDisabled,
            "It should enable submitting an image with a caption"
        )

        // When
        viewModel.caption = " \n"

        // Then
        #expect(
            viewModel.isSubmitDisabled,
            "It should disable submitting a caption that is only whitespace"
        )
    }

    @Test(arguments: [(false, "photo.badge.plus"), (true, "photo.badge.plus.fill")])
    func `It should highlight the drop zone while dragging`(
        isDragging: Bool,
        expectedImageName: String
    ) {
        // Given
        let viewModel = makeViewModel()

        // When
        viewModel.isDragging = isDragging

        // Then
        #expect(
            viewModel.dropZoneImageName == expectedImageName,
            "It should fill the drop zone symbol only while dragging"
        )
    }

    @Test
    func `It should upload the picture to the selected address, refetch the pictures of that address and dismiss`(
    ) async {
        // Given
        let repository = PicsRepositoryProtocolMock(suspendsCalls: true)
        let viewModel = makeViewModel(
            repository: repository,
            sessionService: makeSessionService(addresses: ["alice", "bob"], selectedAddress: "bob")
        )
        viewModel.imageData = Data([0x01, 0x02])
        viewModel.caption = "Sunset"
        viewModel.altText = "An orange sun"
        viewModel.isHidden = true
        viewModel.tagsViewModel.addTag("sunset")

        // When
        viewModel.uploadPicture()

        // Then
        #expect(
            viewModel.isSubmitDisabled && viewModel.shouldShowProgress,
            "It should disable submitting and show progress while the picture is being uploaded"
        )

        await wait { !repository.calls.isEmpty }

        #expect(
            repository.calls == [
                .uploadPicture(
                    address: "bob",
                    data: Data([0x01, 0x02]),
                    caption: "Sunset",
                    alt: "An orange sun",
                    isHidden: true,
                    tags: ["sunset"]
                )
            ],
            "It should upload the image with the selected address and every field of the form"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss before the picture is uploaded"
        )

        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss }

        #expect(
            repository.calls.last == .fetchAddressPictures(address: "bob"),
            "It should refetch the pictures of the address it uploaded to"
        )
        #expect(
            !viewModel.isSubmitDisabled && !viewModel.shouldShowProgress,
            "It should stop submitting once the picture is uploaded"
        )
    }

    @Test
    func `It should not upload without an image`() {
        // Given
        let viewModel = makeViewModel()
        viewModel.caption = "Sunset"

        // When
        viewModel.uploadPicture()

        // Then
        #expect(
            !viewModel.shouldShowProgress,
            "It should return before it starts submitting"
        )
    }

    @Test
    func `It should stay open without refetching when uploading fails`() async {
        // Given
        let repository = PicsRepositoryProtocolMock(failingMethods: [.uploadPicture], suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)
        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"

        viewModel.uploadPicture()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitDisabled }

        // Then
        #expect(
            repository.calls.count == 1,
            "It should not refetch the pictures after a failed upload"
        )
        #expect(
            !viewModel.shouldDismiss,
            "It should not dismiss"
        )
        #expect(
            !viewModel.shouldShowProgress,
            "It should stop showing progress"
        )
        #expect(
            viewModel.caption == "Sunset" && viewModel.imageData == Data([0x01]),
            "It should keep what the user entered"
        )
    }

    @Test
    func `It should dismiss when refetching fails after a successful upload`() async {
        // Given
        let repository = PicsRepositoryProtocolMock(failingMethods: [.fetchAddressPictures], suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)
        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"

        viewModel.uploadPicture()
        await wait { !repository.calls.isEmpty }

        // When
        repository.resumeSuspendedCalls()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls.map(\.method) == [.uploadPicture, .fetchAddressPictures],
            "It should have uploaded the picture before the refetch failed"
        )
        #expect(
            viewModel.shouldDismiss,
            "It should dismiss because the picture was uploaded"
        )

        // When
        viewModel.uploadPicture()
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            repository.calls.map(\.method) == [.uploadPicture, .fetchAddressPictures],
            "It should not upload the picture again on a retry"
        )
    }

    @Test
    func `It should ignore a second submit while the picture is being uploaded`() async {
        // Given
        let repository = PicsRepositoryProtocolMock(failingMethods: [.uploadPicture], suspendsCalls: true)
        let viewModel = makeViewModel(repository: repository)
        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"

        viewModel.uploadPicture()
        await wait { !repository.calls.isEmpty }

        // When
        viewModel.uploadPicture()
        repository.resumeSuspendedCalls()
        await wait { !viewModel.isSubmitting }

        let firstCall = PicsRepositoryProtocolMock.Call.uploadPicture(
            address: "alice",
            data: Data([0x01]),
            caption: "Sunset",
            alt: "",
            isHidden: false,
            tags: []
        )
        let retryCall = PicsRepositoryProtocolMock.Call.uploadPicture(
            address: "alice",
            data: Data([0x01]),
            caption: "Sunset over the bay",
            alt: "",
            isHidden: false,
            tags: []
        )

        viewModel.caption = "Sunset over the bay"
        viewModel.uploadPicture()
        await wait { repository.calls.contains(retryCall) }

        // Then
        #expect(
            repository.calls == [firstCall, retryCall],
            "It should upload the picture once while it is in flight and accept the retry once the first attempt failed"
        )
    }

    @Test
    func `It should ignore a submit after the picture is uploaded`() async {
        // Given
        let repository = PicsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)
        viewModel.imageData = Data([0x01])
        viewModel.caption = "Sunset"

        viewModel.uploadPicture()
        await wait { viewModel.shouldDismiss && !viewModel.isSubmitting }

        // When
        viewModel.caption = "Sunset over the bay"
        viewModel.uploadPicture()
        let isSubmittingAgain = viewModel.isSubmitting
        await wait { !viewModel.isSubmitting }

        // Then
        #expect(
            !isSubmittingAgain,
            "It should not start submitting again"
        )
        #expect(
            repository.calls == [
                .uploadPicture(
                    address: "alice",
                    data: Data([0x01]),
                    caption: "Sunset",
                    alt: "",
                    isHidden: false,
                    tags: []
                ),
                .fetchAddressPictures(address: "alice")
            ],
            "It should upload the picture and refetch only once"
        )
    }

    @Test
    func `It should take the image data of a dropped image`() async {
        // Given
        let viewModel = makeViewModel()
        let imageData = DataMother.makeSquareImageData()
        let provider = NSItemProvider(item: imageData as NSData, typeIdentifier: UTType.png.identifier)

        // When
        let isHandled = await viewModel.handleImageDrop(providers: [provider])

        // Then
        #expect(
            isHandled,
            "It should accept the drop"
        )
        #expect(
            viewModel.imageData == imageData,
            "It should use the data of the dropped image"
        )
    }

    @Test
    func `It should reject a drop without an image`() async {
        // Given
        let viewModel = makeViewModel()
        let textProvider = NSItemProvider(object: "Sunset" as NSString)

        // When
        let isEmptyDropHandled = await viewModel.handleImageDrop(providers: [])
        let isTextDropHandled = await viewModel.handleImageDrop(providers: [textProvider])

        // Then
        #expect(
            !isEmptyDropHandled && !isTextDropHandled,
            "It should reject a drop with no item or with an item that is not an image"
        )
        #expect(
            viewModel.imageData == nil,
            "It should not set any image data"
        )
    }
}

// swiftlint:enable identifier_name
