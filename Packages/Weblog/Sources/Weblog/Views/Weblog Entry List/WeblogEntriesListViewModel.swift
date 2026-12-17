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

import ClipboardService
import Foundation
import FoundationExtensions
import WeblogPersistenceService
import WeblogRepository

@MainActor
final class WeblogEntriesListViewModel {

    // MARK: - Properties

    private let repository: any WeblogRepositoryProtocol
    private let clipboardService: ClipboardServiceProtocol

    // MARK: - Lifecycle

    init(
        repository: any WeblogRepositoryProtocol,
        clipboardService: ClipboardServiceProtocol
    ) {
        self.repository = repository
        self.clipboardService = clipboardService
    }

    // MARK: - Public

    func fetchWeblogEntries() async throws {
        try await repository.fetchEntries()
    }

    func copyEntryURLToClipboard(
        of entry: WeblogEntry
    ) {
        clipboardService.copy(entry.permanentURL.absoluteString)
    }

    func copyMarkdownLinkToClipboard(
        of entry: WeblogEntry
    ) {
        let markdownLink = entry.permanentURL.markdownFormatted(
            title: entry.title
        )

        clipboardService.copy(markdownLink)
    }

    func delete(
        _ entry: WeblogEntry
    ) {
        let address = entry.address
        let entryID = entry.id

        Task { [repository] in
            try? await repository.deleteEntry(
                address: address,
                entryID: entryID
            )
        }
    }
}
