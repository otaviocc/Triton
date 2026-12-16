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

import Foundation
import Observation

@MainActor
@Observable
final class EmojiPickerViewModel {

    // MARK: - Nested types

    private enum EmojiPickerError: Error {

        case missingFile
    }

    // MARK: - Properties

    var searchTerm = "" {
        didSet { updateSearchResults() }
    }

    private(set) var isSearching = false
    private(set) var filteredEmojis: [Emoji] = []
    private(set) var emojisByCategory: [Emoji.Category: [Emoji]] = [:]

    @ObservationIgnored private var emojis: [Emoji] = []

    // MARK: - Public

    func loadEmojis() async {
        guard emojis.isEmpty, let emojis = try? await Self.readEmojis() else { return }

        self.emojis = emojis
        emojisByCategory = Dictionary(grouping: emojis, by: \.category)
        updateSearchResults()
    }

    // MARK: - Private

    private func updateSearchResults() {
        isSearching = !searchTerm.isEmpty
        filteredEmojis = isSearching
            ? emojis.filter { $0.keywords.containsPartial(searchTerm) }
            : []
    }

    @concurrent
    private nonisolated static func readEmojis() async throws -> [Emoji] {
        let url = Bundle
            .designSystem
            .url(
                forResource: "Emojis",
                withExtension: "json"
            )

        guard let url else {
            throw EmojiPickerError.missingFile
        }

        return try JSONDecoder().decode(
            [Emoji].self,
            from: Data(contentsOf: url)
        )
    }
}
