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

import Route
import SwiftUI

struct EditWordwrapEntryScene: Scene {

    // MARK: - Properties

    private let environment: WordwrapEnvironment

    // MARK: - Lifecycle

    init(
        environment: WordwrapEnvironment
    ) {
        self.environment = environment
    }

    // MARK: - Public

    var body: some Scene {
        WindowGroup(
            EditWordwrapEntryWindow.name,
            id: EditWordwrapEntryWindow.id,
            for: EditWordwrapEntry.self
        ) { $entry in
            makeEditorView(
                address: entry?.address ?? "",
                entry: entry?.entry ?? "",
                created: entry?.created ?? .now,
                text: entry?.text ?? "",
                isPublished: entry?.isPublished ?? false,
                allowsReplies: entry?.allowsReplies ?? false,
                isCrossPostedToMastodon: entry?.isCrossPostedToMastodon ?? false
            )
        }
        .windowResizability(.contentSize)
        #if os(macOS)
            .commandsRemoved()
            .defaultPosition(.center)
        #endif
    }

    // MARK: - Private

    @ViewBuilder
    private func makeEditorView(
        address: String,
        entry: String,
        created: Date,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        isCrossPostedToMastodon: Bool
    ) -> some View {
        let viewModel = environment.viewModelFactory
            .makeEditorViewModel(
                address: address,
                entry: entry,
                created: created,
                text: text,
                isPublished: isPublished,
                allowsReplies: allowsReplies,
                isCrossPostedToMastodon: isCrossPostedToMastodon
            )

        EditEntryView(
            viewModel: viewModel
        )
        .frame(minWidth: 420, idealWidth: 420, maxWidth: 640)
    }
}
