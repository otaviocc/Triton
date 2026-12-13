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

struct EditEntryView: View {

    // MARK: - Properties

    @State private var viewModel: EditEntryViewModel
    @Environment(\.dismiss) private var dismiss

    // MARK: - Lifecycle

    init(
        viewModel: EditEntryViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    var body: some View {
        makeComposerView()
            .toolbar(id: "wordwrap.edit") {
                makeToolbarContent()
            }
            .navigationTitle(
                Text(viewModel.created, format: .dateTime.day().month().year().hour().minute())
            )
            .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
                if shouldDismiss {
                    dismiss()
                }
            }
    }

    // MARK: - Private

    private func makeComposerView() -> some View {
        EntryComposerView(
            text: $viewModel.text,
            crossPostsToMastodon: $viewModel.crossPostsToMastodon,
            allowsReplies: $viewModel.allowsReplies,
            isPublished: $viewModel.isPublished
        )
        .disabled(viewModel.isSubmitting)
    }

    @ToolbarContentBuilder
    private func makeToolbarContent() -> some CustomizableToolbarContent {
        if viewModel.isSubmitting {
            ToolbarItem(
                id: "wordwrap.edit.progress",
                placement: .automatic
            ) {
                ProgressToolbarItem()
            }
        }

        ToolbarItem(
            id: "wordwrap.edit.submit",
            placement: .automatic
        ) {
            SaveEntryButton(viewModel: viewModel)
        }
    }
}

// MARK: - Private

private struct SaveEntryButton: View {

    // MARK: - Properties

    let viewModel: EditEntryViewModel

    // MARK: - Public

    var body: some View {
        Button {
            viewModel.publishEntry()
        } label: {
            Label("Save", systemImage: viewModel.isSubmitDisabled ? "paperplane" : "paperplane.fill")
        }
        .help("Save changes to entry")
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(viewModel.isSubmitDisabled)
    }
}

// MARK: - PreviewProvider

#if DEBUG

    #Preview(traits: .sizeThatFitsLayout) {
        EditEntryView(
            viewModel: EditEntryViewMother.makeEditEntryViewModel()
        )
    }

#endif
