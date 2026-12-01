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
import WordwrapRepository

@MainActor
@Observable
final class EditEntryViewModel {

    // MARK: - Properties

    var text: String
    var isPublished: Bool
    var allowsReplies: Bool
    var crossPostsToMastodon: Bool
    var shouldDismiss = false
    private(set) var isSubmitting = false

    let entry: String
    let created: Date

    private let address: String
    private let isCrossPostedToMastodon: Bool
    private let repository: any WordwrapRepositoryProtocol

    // MARK: - Computed Properties

    var isSubmitDisabled: Bool {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isSubmitting
    }

    // MARK: - Lifecycle

    init(
        address: String,
        entry: String,
        created: Date,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        isCrossPostedToMastodon: Bool,
        repository: any WordwrapRepositoryProtocol
    ) {
        self.address = address
        self.entry = entry
        self.created = created
        self.text = text
        self.isPublished = isPublished
        self.allowsReplies = allowsReplies
        self.isCrossPostedToMastodon = isCrossPostedToMastodon
        self.repository = repository

        crossPostsToMastodon = isCrossPostedToMastodon
    }

    // MARK: - Public

    func publishEntry() {
        isSubmitting = true

        // The Mastodon option is only sent when it changed, so that
        // saving an entry never touches an existing Mastodon post.
        let mastodon = crossPostsToMastodon == isCrossPostedToMastodon
            ? nil
            : crossPostsToMastodon

        Task {
            defer { isSubmitting = false }

            do {
                try await repository.updateEntry(
                    address: address,
                    entry: entry,
                    text: text,
                    isPublished: isPublished,
                    allowsReplies: allowsReplies,
                    crossPostsToMastodon: mastodon
                )
                shouldDismiss = true
            } catch {
                // Error handled by defer
            }
        }
    }
}
