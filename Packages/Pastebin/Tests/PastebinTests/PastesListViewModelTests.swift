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
import PastebinPersistenceService
import Testing
@testable import Pastebin

@MainActor
struct PastesListViewModelTests {

    @Test
    func `It should fetch the pastes from the repository`() async throws {
        // Given
        let repository = PastebinRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        try await viewModel.fetchPastes()

        // Then
        #expect(
            repository.calls == [.fetchPastes],
            "It should fetch the pastes once"
        )
    }

    @Test
    func `It should rethrow when fetching fails`() async {
        // Given
        let viewModel = makeViewModel(
            repository: PastebinRepositoryProtocolMock(shouldFail: true)
        )

        // When
        let fetch = { try await viewModel.fetchPastes() }

        // Then
        await #expect(
            throws: PastebinRepositoryProtocolMock.Failure.self,
            "It should let the caller handle the error"
        ) {
            try await fetch()
        }
    }

    @Test
    func `It should copy the paste URL`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyURLToClipboard(of: makePaste())

        // Then
        #expect(
            clipboardService.copiedStrings == ["https://alice.paste.lol/notes"],
            "It should copy the paste.lol address of the paste"
        )
    }

    @Test
    func `It should copy the paste URL as a Markdown link`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyMarkdownLinkToClipboard(of: makePaste())

        // Then
        #expect(
            clipboardService.copiedStrings == ["[notes](https://alice.paste.lol/notes)"],
            "It should copy a Markdown link titled with the paste title"
        )
    }

    @Test
    func `It should copy the paste content as a Markdown code block`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyMarkdownCodeBlockToClipboard(of: makePaste())

        // Then
        #expect(
            clipboardService.copiedStrings == ["```\nlet answer = 42\n```"],
            "It should wrap the paste content in a fenced code block"
        )
    }

    @Test
    func `It should delete the paste with its address and title`() async {
        // Given
        let repository = PastebinRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.delete(makePaste())
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.deletePaste(address: "alice", title: "notes")],
            "It should forward the address and title of the paste"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: PastebinRepositoryProtocolMock = PastebinRepositoryProtocolMock(),
        clipboardService: ClipboardServiceProtocolMock = ClipboardServiceProtocolMock()
    ) -> PastesListViewModel {
        PastesListViewModel(
            repository: repository,
            clipboardService: clipboardService
        )
    }

    private func makePaste() -> Paste {
        Paste(
            title: "notes",
            content: "let answer = 42",
            timestamp: 0,
            address: "alice",
            listed: true
        )
    }
}

// swiftlint:enable identifier_name
