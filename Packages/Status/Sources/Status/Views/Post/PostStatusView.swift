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

struct PostStatusView: View {

    // MARK: - Properties

    @State private var viewModel: PostStatusViewModel
    @Environment(\.dismiss) private var dismiss

    // MARK: - Lifecycle

    init(
        viewModel: PostStatusViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            PostStatusEmojiButton(viewModel: viewModel)

            ComposerTextEditor("Status message", text: $viewModel.content)
                .frame(minHeight: 84, idealHeight: 84)
                .font(.body.monospaced())
        }
        .composerAccessoryBar {
            PostStatusCharacterCount(viewModel: viewModel)
        }
        .toolbar(id: "status.post") {
            if viewModel.isSubmitting {
                ToolbarItem(
                    id: "status.post.progress",
                    placement: .automatic
                ) {
                    ProgressToolbarItem()
                }
            } else if viewModel.showAddressesPicker {
                ToolbarItem(
                    id: "status.post.address",
                    placement: .automatic
                ) {
                    AddressPickerToolbarItem(
                        addresses: viewModel.addresses,
                        selection: $viewModel.selectedAddress,
                        helpText: "Select posting address"
                    )
                }
            }

            ToolbarItem(
                id: "status.post.submit",
                placement: .automatic
            ) {
                PostStatusButton(viewModel: viewModel)
            }
        }
        .navigationTitle("")
        .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
            if shouldDismiss {
                dismiss()
            }
        }
    }
}

// MARK: - PostStatusEmojiButton

private struct PostStatusEmojiButton: View {

    // MARK: - Properties

    @Bindable var viewModel: PostStatusViewModel

    @State private var isPopoverPresented = false

    // MARK: - Public

    var body: some View {
        Button {
            isPopoverPresented = true
        } label: {
            Text(viewModel.emoji)
                .font(.system(size: 56))
                .frame(width: 60, height: 60)
        }
        .buttonStyle(.plain)
        .padding([.top, .leading], 12)
        .help("Select emoji")
        .accessibilityLabel("Select emoji")
        .accessibilityValue(viewModel.emoji)
        .popover(
            isPresented: $isPopoverPresented,
            arrowEdge: .bottom
        ) {
            EmojiPickerView(
                binding: $viewModel.emoji,
                isPresented: $isPopoverPresented
            )
            .frame(width: 300, height: 300)
        }
    }
}

// MARK: - PostStatusCharacterCount

private struct PostStatusCharacterCount: View {

    // MARK: - Properties

    let viewModel: PostStatusViewModel

    // MARK: - Public

    var body: some View {
        ComposerCountView(viewModel.content.count, singular: "character", plural: "characters")
    }
}

// MARK: - PostStatusButton

private struct PostStatusButton: View {

    // MARK: - Properties

    let viewModel: PostStatusViewModel

    // MARK: - Public

    var body: some View {
        Button {
            viewModel.postStatus()
        } label: {
            Label("Post", systemImage: viewModel.isSubmitDisabled ? "paperplane" : "paperplane.fill")
        }
        .help("Post status update")
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(viewModel.isSubmitDisabled)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        PostStatusView(
            viewModel: PostStatusViewModelMother.makePostStatusViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Larger View") {
        PostStatusView(
            viewModel: PostStatusViewModelMother.makePostStatusViewModel()
        )
        .frame(width: 800, height: 600)
    }

#endif
