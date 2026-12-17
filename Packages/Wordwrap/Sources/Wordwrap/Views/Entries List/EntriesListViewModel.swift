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
import WordwrapPersistenceService
import WordwrapRepository

@MainActor
final class EntriesListViewModel {

    // MARK: - Properties

    private let repository: any WordwrapRepositoryProtocol
    private let clipboardService: ClipboardServiceProtocol

    // MARK: - Lifecycle

    init(
        repository: any WordwrapRepositoryProtocol,
        clipboardService: ClipboardServiceProtocol
    ) {
        self.repository = repository
        self.clipboardService = clipboardService
    }

    // MARK: - Public

    func fetchEntries() async throws {
        try await repository.fetchEntries()
    }

    func startsNewDay(
        for timestamps: [Double],
        calendar: Calendar = .current
    ) -> [Bool] {
        let dates = timestamps.map(Date.init(timeIntervalSince1970:))

        return dates.indices.map { index in
            index == 0 || !calendar.isDate(dates[index], inSameDayAs: dates[index - 1])
        }
    }

    func copyEntryURLToClipboard(
        of entry: WordwrapEntry
    ) {
        guard let permanentURL = entry.permanentURL else { return }

        clipboardService.copy(permanentURL.absoluteString)
    }

    func copyMarkdownLinkToClipboard(
        of entry: WordwrapEntry
    ) {
        guard let permanentURL = entry.permanentURL else { return }

        let markdownLink = permanentURL.markdownFormatted(
            title: entry.entry
        )

        clipboardService.copy(markdownLink)
    }

    func copyTextToClipboard(
        of entry: WordwrapEntry
    ) {
        clipboardService.copy(entry.text)
    }

    func delete(
        _ entry: WordwrapEntry
    ) {
        let address = entry.address
        let identifier = entry.entry

        Task { [repository] in
            try? await repository.deleteEntry(
                address: address,
                entry: identifier
            )
        }
    }
}
