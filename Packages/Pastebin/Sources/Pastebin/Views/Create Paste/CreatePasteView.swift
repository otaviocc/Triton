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

struct CreatePasteView: View {

    // MARK: - Properties

    @State private var viewModel: CreatePasteViewModel
    @FocusState private var isEditorFocused: Bool
    @Environment(\.dismiss) private var dismiss

    // MARK: - Lifecycle

    init(
        viewModel: CreatePasteViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    var body: some View {
        makeEditorView()
            .composerOptionsBar {
                Toggle(isOn: $viewModel.isListed) {
                    Label("Listed", systemImage: viewModel.isListed ? "eye" : "eye.slash")
                }
                .tint(.green)
                .help("Make paste publicly visible in directory")
            }
            .disabled(viewModel.isSubmitting)
            .toolbar(id: "pastebin.create") {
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

    private func makeEditorView() -> some View {
        VStack(spacing: 0) {
            ComposerRow("Filename") {
                TextField("Filename", text: $viewModel.title, prompt: Text(verbatim: "paste.txt"))
                    .textFieldStyle(.plain)
                    .font(.body.monospaced())
                    .help("Filename for the paste")
                    .onSubmit {
                        isEditorFocused = true
                    }
            }

            Divider()

            ComposerTextEditor("Paste content", text: $viewModel.content)
                .font(.body.monospaced())
                .focused($isEditorFocused)
        }
    }

    @ToolbarContentBuilder
    private func makeToolbarContent() -> some CustomizableToolbarContent {
        if viewModel.isSubmitting {
            ToolbarItem(
                id: "pastebin.create.progress",
                placement: .automatic
            ) {
                ProgressToolbarItem()
            }
        }

        if viewModel.showAddressesPicker {
            ToolbarItem(
                id: "pastebin.create.address",
                placement: .automatic
            ) {
                AddressPickerToolbarItem(
                    addresses: viewModel.addresses,
                    selection: $viewModel.selectedAddress,
                    helpText: "Select address for paste"
                )
            }
        }

        ToolbarItem(
            id: "pastebin.create.submit",
            placement: .automatic
        ) {
            makeCreatePasteToolbarItem()
        }
    }

    private func makeCreatePasteToolbarItem() -> some View {
        Button {
            viewModel.postPaste()
        } label: {
            Label("Create", systemImage: viewModel.isSubmitDisabled ? "paperplane" : "paperplane.fill")
        }
        .help("Create paste")
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(viewModel.isSubmitDisabled)
    }
}

// MARK: - PreviewProvider

#if DEBUG

    #Preview(traits: .sizeThatFitsLayout) {
        CreatePasteView(
            viewModel: CreatePasteViewMother.makeCreatePasteViewModel()
        )
    }

#endif
