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
import Testing
import WeblogPersistenceService
@testable import Weblog

@MainActor
struct WeblogEntriesListViewModelTests {

    @Test
    func `It should fetch the entries from the repository`() async throws {
        // Given
        let repository = WeblogRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        try await viewModel.fetchWeblogEntries()

        // Then
        #expect(
            repository.calls == [.fetchEntries],
            "It should fetch the entries once"
        )
    }

    @Test
    func `It should rethrow when fetching fails`() async {
        // Given
        let viewModel = makeViewModel(
            repository: WeblogRepositoryProtocolMock(shouldFail: true)
        )

        // When
        let fetch = { try await viewModel.fetchWeblogEntries() }

        // Then
        await #expect(
            throws: WeblogRepositoryProtocolMock.Failure.self,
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
        viewModel.copyEntryURLToClipboard(of: makeEntry())

        // Then
        #expect(
            clipboardService.copiedStrings == ["https://alice.weblog.lol/2026/12/hello"],
            "It should copy the weblog.lol address of the entry"
        )
    }

    @Test
    func `It should copy the permanent URL as Markdown`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyMarkdownLinkToClipboard(of: makeEntry())

        // Then
        #expect(
            clipboardService.copiedStrings == ["[Hello, world](https://alice.weblog.lol/2026/12/hello)"],
            "It should copy a Markdown link titled with the entry title"
        )
    }

    @Test
    func `It should delete the entry with its address and ID`() async {
        // Given
        let repository = WeblogRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.delete(makeEntry())
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.deleteEntry(address: "alice", entryID: "hello")],
            "It should forward the address and ID of the entry"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: WeblogRepositoryProtocolMock = WeblogRepositoryProtocolMock(),
        clipboardService: ClipboardServiceProtocolMock = ClipboardServiceProtocolMock()
    ) -> WeblogEntriesListViewModel {
        WeblogEntriesListViewModel(
            repository: repository,
            clipboardService: clipboardService
        )
    }

    private func makeEntry() -> WeblogEntry {
        WeblogEntry(
            id: "hello",
            title: "Hello, world",
            body: "Body",
            date: 1_700_000_000,
            status: "Live",
            location: "/2026/12/hello",
            address: "alice"
        )
    }
}

// swiftlint:enable identifier_name
