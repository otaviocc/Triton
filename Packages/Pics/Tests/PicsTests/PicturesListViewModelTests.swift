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

import ClipboardServiceTestSupport
import Foundation
import PicsPersistenceService
import Testing
@testable import Pics

@MainActor
struct PicturesListViewModelTests {

    @Test
    func `It should fetch the pictures from the repository`() async throws {
        // Given
        let repository = PicsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        try await viewModel.fetchPictures()

        // Then
        #expect(
            repository.calls == [.fetchPictures],
            "It should fetch the pictures once"
        )
    }

    @Test
    func `It should rethrow when fetching fails`() async {
        // Given
        let viewModel = makeViewModel(
            repository: PicsRepositoryProtocolMock(failingMethods: [.fetchPictures])
        )

        // When
        let fetch = { try await viewModel.fetchPictures() }

        // Then
        await #expect(
            throws: PicsRepositoryProtocolMock.Failure.self,
            "It should let the caller handle the error"
        ) {
            try await fetch()
        }
    }

    @Test
    func `It should copy the photo URL`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyPhotoURLToClipboard(of: makePicture())

        // Then
        #expect(
            clipboardService.copiedStrings == ["https://cdn.some.pics/alice/pic-1.jpg"],
            "It should copy the direct URL of the picture file"
        )
    }

    @Test
    func `It should copy the some.pics URL`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copySomePicsURLToClipboard(of: makePicture())

        // Then
        #expect(
            clipboardService.copiedStrings == ["https://some.pics/alice/pic-1"],
            "It should copy the some.pics page of the picture"
        )
    }

    @Test(
        arguments: [
            ("Sunset", "[Sunset](https://some.pics/alice/pic-1)"),
            (nil, "[https://some.pics/alice/pic-1](https://some.pics/alice/pic-1)")
        ]
    )
    func `It should copy a Markdown link to the some.pics page`(
        caption: String?,
        expectedLink: String
    ) {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyMarkdownLinkToClipboard(of: makePicture(caption: caption))

        // Then
        #expect(
            clipboardService.copiedStrings == [expectedLink],
            "It should title the link with the caption, or with the URL when there is no caption"
        )
    }

    @Test(
        arguments: [
            ("An orange sun", "![An orange sun](https://cdn.some.pics/alice/pic-1.jpg)"),
            (nil, "![https://cdn.some.pics/alice/pic-1.jpg](https://cdn.some.pics/alice/pic-1.jpg)")
        ]
    )
    func `It should copy a Markdown image of the photo`(
        alt: String?,
        expectedImage: String
    ) {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyMarkdownImageToClipboard(of: makePicture(alt: alt))

        // Then
        #expect(
            clipboardService.copiedStrings == [expectedImage],
            "It should describe the image with the alt text, or with the URL when there is no alt text"
        )
    }

    @Test
    func `It should copy nothing when the picture URLs are not valid`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)
        let picture = makePicture(url: "", somePicsURL: "")

        // When
        viewModel.copyPhotoURLToClipboard(of: picture)
        viewModel.copySomePicsURLToClipboard(of: picture)
        viewModel.copyMarkdownLinkToClipboard(of: picture)
        viewModel.copyMarkdownImageToClipboard(of: picture)

        // Then
        #expect(
            clipboardService.copiedStrings.isEmpty,
            "It should not copy anything without a URL"
        )
    }

    @Test
    func `It should delete the picture with its address and ID`() async {
        // Given
        let repository = PicsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.delete(makePicture())
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.deletePicture(address: "alice", pictureID: "pic-1")],
            "It should forward the address and ID of the picture"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: PicsRepositoryProtocolMock = PicsRepositoryProtocolMock(),
        clipboardService: ClipboardServiceProtocolMock = ClipboardServiceProtocolMock()
    ) -> PicturesListViewModel {
        PicturesListViewModel(
            repository: repository,
            clipboardService: clipboardService
        )
    }

    private func makePicture(
        url: String = "https://cdn.some.pics/alice/pic-1.jpg",
        somePicsURL: String = "https://some.pics/alice/pic-1",
        caption: String? = "Sunset",
        alt: String? = "An orange sun"
    ) -> SomePicture {
        SomePicture(
            id: "pic-1",
            address: "alice",
            created: 1_700_000_000,
            mime: "image/jpeg",
            size: 1024,
            url: url,
            somePicsURL: somePicsURL,
            caption: caption,
            alt: alt,
            tags: []
        )
    }
}

// swiftlint:enable identifier_name
