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
import WordwrapPersistenceService
@testable import Wordwrap

@MainActor
struct EntriesListViewModelTests {

    // MARK: - Properties

    private nonisolated static let noon: Double = 1_796_040_000
    private nonisolated static let hour: Double = 3600
    private nonisolated static let day: Double = 86400

    private nonisolated static let cases: [([Double], [Bool])] = [
        ([], []),
        ([noon], [true]),
        ([noon, noon + hour, noon + hour * 2], [true, false, false]),
        ([noon, noon + hour, noon + day, noon + day + hour], [true, false, true, false]),
        ([noon + day + hour, noon + day, noon + hour, noon], [true, false, true, false]),
        ([noon + hour * 11, noon + hour * 13], [true, true])
    ]

    // MARK: - Tests

    @Test(arguments: cases)
    func `It should mark only the first entry of each day`(
        timestamps: [Double],
        expected: [Bool]
    ) throws {
        // Given
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "UTC"))
        let viewModel = EntriesListViewModelMother.makeEntriesListViewModel()

        // When
        let dayStarts = viewModel.startsNewDay(
            for: timestamps,
            calendar: calendar
        )

        // Then
        #expect(
            dayStarts == expected,
            "It should compare each entry with the one before it"
        )
    }

    @Test
    func `It should fetch the entries from the repository`() async throws {
        // Given
        let repository = WordwrapRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        try await viewModel.fetchEntries()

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
            repository: WordwrapRepositoryProtocolMock(shouldFail: true)
        )

        // When
        let fetch = { try await viewModel.fetchEntries() }

        // Then
        await #expect(
            throws: WordwrapRepositoryProtocolMock.Failure.self,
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
            clipboardService.copiedStrings == ["https://wordwrap.lol/alice/2026-11-26_093015"],
            "It should copy the URL of the entry"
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
            clipboardService.copiedStrings == [
                "[2026-11-26_093015](https://wordwrap.lol/alice/2026-11-26_093015)"
            ],
            "It should copy a Markdown link titled with the entry identifier"
        )
    }

    @Test
    func `It should copy nothing when the entry has no URL`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)
        let entry = makeEntry(url: "")

        // When
        viewModel.copyEntryURLToClipboard(of: entry)
        viewModel.copyMarkdownLinkToClipboard(of: entry)

        // Then
        #expect(
            clipboardService.copiedStrings.isEmpty,
            "It should not copy a link without a URL"
        )
    }

    @Test
    func `It should copy the text`() {
        // Given
        let clipboardService = ClipboardServiceProtocolMock()
        let viewModel = makeViewModel(clipboardService: clipboardService)

        // When
        viewModel.copyTextToClipboard(of: makeEntry(url: ""))

        // Then
        #expect(
            clipboardService.copiedStrings == ["Hello, Wordwrap!"],
            "It should copy the text of the entry, even without a URL"
        )
    }

    @Test
    func `It should delete the entry with its address and identifier`() async {
        // Given
        let repository = WordwrapRepositoryProtocolMock()
        let viewModel = makeViewModel(repository: repository)

        // When
        viewModel.delete(makeEntry())
        await wait { !repository.calls.isEmpty }

        // Then
        #expect(
            repository.calls == [.deleteEntry(address: "alice", entry: "2026-11-26_093015")],
            "It should forward the address and identifier of the entry"
        )
    }

    // MARK: - Private

    private func makeViewModel(
        repository: WordwrapRepositoryProtocolMock = WordwrapRepositoryProtocolMock(),
        clipboardService: ClipboardServiceProtocolMock = ClipboardServiceProtocolMock()
    ) -> EntriesListViewModel {
        EntriesListViewModel(
            repository: repository,
            clipboardService: clipboardService
        )
    }

    private func makeEntry(
        url: String = "https://wordwrap.lol/alice/2026-11-26_093015"
    ) -> WordwrapEntry {
        WordwrapEntry(
            entry: "2026-11-26_093015",
            url: url,
            text: "Hello, Wordwrap!",
            created: 100,
            updatedAt: 100,
            address: "alice",
            published: true,
            allowReplies: false,
            mastodonURL: nil
        )
    }
}

// swiftlint:enable identifier_name
