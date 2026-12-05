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

struct CreateEntryView: View {

    // MARK: - Properties

    @State private var viewModel: CreateEntryViewModel
    @Environment(\.dismiss) private var dismiss

    // MARK: - Lifecycle

    init(
        viewModel: CreateEntryViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    var body: some View {
        makeComposerView()
            .toolbar(id: "wordwrap.create") {
                makeToolbarContent()
            }
            .navigationTitle("")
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
                id: "wordwrap.create.progress",
                placement: .automatic
            ) {
                ProgressToolbarItem()
            }
        }

        if viewModel.showAddressesPicker {
            ToolbarItem(
                id: "wordwrap.create.address",
                placement: .automatic
            ) {
                AddressPickerToolbarItem(
                    addresses: viewModel.addresses,
                    selection: $viewModel.selectedAddress,
                    helpText: "Select address for entry"
                )
            }
        }

        ToolbarItem(
            id: "wordwrap.create.submit",
            placement: submitPlacement
        ) {
            makeCreateEntryToolbarItem()
        }
    }

    private var submitPlacement: ToolbarItemPlacement {
        #if os(iOS)
            .confirmationAction
        #else
            .automatic
        #endif
    }

    private func makeCreateEntryToolbarItem() -> some View {
        Button {
            viewModel.postEntry()
        } label: {
            Label("Create", systemImage: viewModel.isSubmitDisabled ? "paperplane" : "paperplane.fill")
        }
        .help("Create entry")
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(viewModel.isSubmitDisabled)
    }
}

// MARK: - PreviewProvider

#if DEBUG

    #Preview(traits: .sizeThatFitsLayout) {
        CreateEntryView(
            viewModel: CreateEntryViewMother.makeCreateEntryViewModel()
        )
    }

#endif
