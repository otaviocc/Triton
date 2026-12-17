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
import FoundationExtensions
import Observation

/// The tags being edited in a composer, with suggestions drawn from existing tags.
@MainActor
@Observable
public final class ComposerTagsViewModel {

    // MARK: - Nested types

    enum TagSelectionError: Error {

        case noSuggestions
    }

    // MARK: - Properties

    var tagInput = ""

    /// The tags added so far, as slugs.
    public private(set) var tags: [String]

    private(set) var suggestedTags: [String] = []

    // MARK: - Lifecycle

    /// Creates the view model with the tags the composer starts with.
    public init(
        tags: [String] = []
    ) {
        self.tags = tags
    }

    // MARK: - Public

    /// Adds the slug of a tag, unless it is empty or already added.
    public func addTag(
        _ tag: String
    ) {
        let trimmedTag = tag.slugified()

        guard !trimmedTag.isEmpty, !tags.contains(trimmedTag) else {
            tagInput = ""
            return
        }

        tags.append(trimmedTag)
        tagInput = ""
    }

    func removeTag(
        _ tag: String
    ) {
        tags.removeAll { $0 == tag }
    }

    func updateTagSuggestions(
        from existingTags: [String]
    ) {
        let trimmedInput = tagInput
            .slugified()
            .lowercased()

        guard !trimmedInput.isEmpty else {
            suggestedTags = []
            return
        }

        suggestedTags = existingTags
            .filter { tag in
                tag.localizedStandardContains(trimmedInput) && !tags.contains(tag)
            }
            .prefix(5)
            .map(\.self)
    }

    func selectFirstTagSuggestion() throws(TagSelectionError) {
        guard let tag = suggestedTags.first else {
            throw .noSuggestions
        }

        addTag(tag)
    }
}
