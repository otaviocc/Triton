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
final class EntryViewModel: Identifiable {

    // MARK: - Properties

    let id = UUID()
    let entry: String
    let text: String
    let address: String
    let published: Bool
    let allowReplies: Bool
    let mastodonURL: URL?
    let created: Date

    var permanentURL: URL? {
        URL(string: url)
    }

    var isPublic: Bool {
        published && permanentURL != nil
    }

    var isCrossPostedToMastodon: Bool {
        mastodonURL != nil
    }

    private let url: String
    private let repository: any WordwrapRepositoryProtocol
    private let clipboardService: ClipboardServiceProtocol

    // MARK: - Lifecycle

    init(
        entry: String,
        url: String,
        text: String,
        created: Double,
        published: Bool,
        allowReplies: Bool,
        mastodonURL: String?,
        address: String,
        repository: any WordwrapRepositoryProtocol,
        clipboardService: ClipboardServiceProtocol
    ) {
        self.entry = entry
        self.url = url
        self.text = text
        self.created = Date(timeIntervalSince1970: created)
        self.published = published
        self.allowReplies = allowReplies
        self.mastodonURL = mastodonURL.flatMap(URL.init(string:))
        self.address = address
        self.repository = repository
        self.clipboardService = clipboardService
    }

    init(
        entry: WordwrapEntry,
        repository: any WordwrapRepositoryProtocol,
        clipboardService: ClipboardServiceProtocol
    ) {
        self.entry = entry.entry
        url = entry.url
        text = entry.text
        created = Date(timeIntervalSince1970: entry.created)
        published = entry.published
        allowReplies = entry.allowReplies
        mastodonURL = entry.mastodonURL.flatMap(URL.init(string:))
        address = entry.address

        self.repository = repository
        self.clipboardService = clipboardService
    }

    // MARK: - Public

    func copyEntryURLToClipboard() {
        guard let permanentURL else { return }

        clipboardService.copy(permanentURL.absoluteString)
    }

    func copyMarkdownLinkToClipboard() {
        guard let permanentURL else { return }

        let markdownLink = permanentURL.markdownFormatted(
            title: entry
        )

        clipboardService.copy(markdownLink)
    }

    func copyTextToClipboard() {
        clipboardService.copy(text)
    }

    func delete() {
        Task { [weak self] in
            guard let self else { return }
            try? await repository.deleteEntry(
                address: address,
                entry: entry
            )
        }
    }
}
