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
import PURLsPersistenceService
import Testing
@testable import PURLs

@MainActor
struct PURLsListViewModelTests {

    @Test
    func `It should fetch the PURLs from the repository`() async throws {
        // Given
        let repository = PURLsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        try await viewModel.fetchPURLs()

        // Then
        #expect(
            repository.calls == [.fetchPURLs],
            "It should fetch the PURLs once"
        )
    }

    @Test
    func `It should rethrow when fetching fails`() async {
        // Given
        let viewModel = makeViewModel(
            repository: PURLsRepositoryProtocolMock(failingMethods: [.fetchPURLs])
        )

        // When
        let fetch = { try await viewModel.fetchPURLs() }

        // Then
        await #expect(
            throws: PURLsRepositoryProtocolMock.Failure.self,
            "It should let the caller handle the error"
        ) {
            try await fetch()
        }
    }

    @Test
    func `It should copy the permanent URL`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyPURLToClipboard(of: makePURL())

        // Then
        #expect(
            clipboardService.copiedStrings == ["https://alice.url.lol/blog"],
            "It should copy the url.lol address of the PURL"
        )
    }

    @Test
    func `It should copy the permanent URL as Markdown`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyMarkdownToClipboard(of: makePURL())

        // Then
        #expect(
            clipboardService.copiedStrings == ["[blog](https://alice.url.lol/blog)"],
            "It should copy a Markdown link titled with the PURL name"
        )
    }

    @Test
    func `It should delete the PURL with its address and name`() async {
        // Given
        let repository = PURLsRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.delete(makePURL())
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.deletePURL(address: "alice", name: "blog")],
            "It should forward the address and name of the PURL"
        )
    }

    @Test
    func `It should still fetch after a deletion fails`() async throws {
        // Given
        let repository = PURLsRepositoryProtocolMock(failingMethods: [.deletePURL])
        let viewModel = makeViewModel(repository: repository)

        viewModel.delete(makePURL())
        await wait { !repository.calls.isEmpty }

        // When
        try await viewModel.fetchPURLs()

        // Then
        #expect(
            repository.calls == [.deletePURL(address: "alice", name: "blog"), .fetchPURLs],
            "It should have tried the deletion and then fetched"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: PURLsRepositoryProtocolMock = PURLsRepositoryProtocolMock(),
        clipboardService: ClipboardServiceProtocolMock = ClipboardServiceProtocolMock()
    ) -> PURLsListViewModel {
        PURLsListViewModel(
            repository: repository,
            clipboardService: clipboardService
        )
    }

    private func makePURL() -> PURL {
        PURL(
            name: "blog",
            url: URL(string: "https://example.com/blog")!,
            address: "alice"
        )
    }
}

// swiftlint:enable identifier_name
