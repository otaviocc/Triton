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
        VStack {
            makeEditorView()
            makeOptionsView()
        }
        .disabled(viewModel.isSubmitting)
        .toolbar(id: "wordwrap.create") {
            makeToolbarContent()
        }
        .navigationTitle("")
        .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
            if shouldDismiss {
                dismiss()
            }
        }
        .padding()
    }

    // MARK: - Private

    private func makeEditorView() -> some View {
        TextEditor(text: $viewModel.text)
            .font(.body)
            .frame(minHeight: 160)
            .accessibilityLabel("Entry text")
            .textEditorCard()
    }

    private func makeOptionsView() -> some View {
        HStack {
            Spacer()
            Toggle("Mastodon?", isOn: $viewModel.crossPostsToMastodon)
                .help("Cross-post entry to Mastodon")
            Toggle("Replies?", isOn: $viewModel.allowsReplies)
                .help("Allow replies to entry")
            Toggle("Published?", isOn: $viewModel.isPublished)
                .help("Publish entry instead of saving it as a draft")
        }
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
            placement: .automatic
        ) {
            makeCreateEntryToolbarItem()
        }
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
