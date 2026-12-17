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

import DesignSystem
import SwiftUI

struct EntryComposerView: View {

    // MARK: - Properties

    @Binding private var text: String
    @Binding private var crossPostsToMastodon: Bool
    @Binding private var allowsReplies: Bool
    @Binding private var isPublished: Bool

    // MARK: - Lifecycle

    init(
        text: Binding<String>,
        crossPostsToMastodon: Binding<Bool>,
        allowsReplies: Binding<Bool>,
        isPublished: Binding<Bool>
    ) {
        _text = text
        _crossPostsToMastodon = crossPostsToMastodon
        _allowsReplies = allowsReplies
        _isPublished = isPublished
    }

    // MARK: - Public

    var body: some View {
        ComposerTextEditor(
            "Entry text",
            text: $text,
            prompt: "What's on your mind?"
        )
        .font(.body.monospaced())
        .frame(minHeight: 160)
        .composerOptionsBar {
            EntryComposerOptions(
                crossPostsToMastodon: $crossPostsToMastodon,
                allowsReplies: $allowsReplies,
                isPublished: $isPublished
            )
        } accessory: {
            WordCountView(text: text)
        }
    }
}

// MARK: - EntryComposerOptions

private struct EntryComposerOptions: View {

    // MARK: - Properties

    @Binding var crossPostsToMastodon: Bool
    @Binding var allowsReplies: Bool
    @Binding var isPublished: Bool

    // MARK: - Public

    var body: some View {
        Toggle(isOn: $crossPostsToMastodon) {
            Label("Mastodon", systemImage: "arrow.triangle.branch")
        }
        .tint(.omg0)
        .help("Cross-post entry to Mastodon")

        Toggle(isOn: $allowsReplies) {
            Label("Replies", systemImage: "bubble.left")
        }
        .tint(.omg2)
        .help("Allow replies to entry")

        Toggle(isOn: $isPublished) {
            Label("Published", systemImage: isPublished ? "eye" : "eye.slash")
        }
        .tint(.omg3)
        .help("Publish entry instead of keeping it as a draft")
    }
}

// MARK: - WordCountView

private struct WordCountView: View {

    // MARK: - Properties

    let text: String

    // MARK: - Computed Properties

    private var wordCount: Int {
        var count = 0

        text.enumerateSubstrings(
            in: text.startIndex...,
            options: [.byWords, .substringNotRequired]
        ) { _, _, _, _ in
            count += 1
        }

        return count
    }

    // MARK: - Public

    var body: some View {
        ComposerCountView(wordCount, singular: "word", plural: "words")
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Empty") {
        @Previewable @State var text = ""
        @Previewable @State var crossPostsToMastodon = false
        @Previewable @State var allowsReplies = false
        @Previewable @State var isPublished = true

        EntryComposerView(
            text: $text,
            crossPostsToMastodon: $crossPostsToMastodon,
            allowsReplies: $allowsReplies,
            isPublished: $isPublished
        )
        .frame(width: 420)
    }

    #Preview("With Content") {
        @Previewable @State var text = "A few words, wrapped."
        @Previewable @State var crossPostsToMastodon = true
        @Previewable @State var allowsReplies = true
        @Previewable @State var isPublished = false

        EntryComposerView(
            text: $text,
            crossPostsToMastodon: $crossPostsToMastodon,
            allowsReplies: $allowsReplies,
            isPublished: $isPublished
        )
        .frame(width: 420)
    }

#endif
