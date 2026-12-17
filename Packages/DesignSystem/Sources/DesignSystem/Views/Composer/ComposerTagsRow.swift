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

import SwiftUI

/// A composer row for adding and removing tags, suggesting existing ones while typing.
public struct ComposerTagsRow: View {

    // MARK: - Properties

    @Bindable private var viewModel: ComposerTagsViewModel

    private let existingTags: [String]
    private let prompt: Text?

    // MARK: - Lifecycle

    /// Creates a tags row.
    ///
    /// - Parameters:
    ///   - viewModel: The tags being edited.
    ///   - existingTags: The tags offered as suggestions while typing.
    ///   - prompt: The text displayed while the field is empty.
    public init(
        viewModel: ComposerTagsViewModel,
        existingTags: [String],
        prompt: Text? = nil
    ) {
        self.viewModel = viewModel
        self.existingTags = existingTags
        self.prompt = prompt
    }

    // MARK: - Public

    public var body: some View {
        ComposerRow("Tags") {
            VStack(alignment: .leading, spacing: 8) {
                TextField("Add tag", text: $viewModel.tagInput, prompt: prompt)
                    .textFieldStyle(.plain)
                    .autocorrectionDisabled(true)
                    .font(.body.monospaced())
                    .help("Enter a tag and press the return key to add it, or press tab to select the first suggestion")
                    .onSubmit {
                        withAnimation {
                            viewModel.addTag(viewModel.tagInput)
                        }
                    }
                    .onChange(of: viewModel.tagInput) {
                        viewModel.updateTagSuggestions(from: existingTags)
                    }
                    .onKeyPress(.tab) {
                        do {
                            try viewModel.selectFirstTagSuggestion()
                            return .handled
                        } catch {
                            return .ignored
                        }
                    }

                if !viewModel.suggestedTags.isEmpty {
                    TagListView(
                        tags: viewModel.suggestedTags,
                        helpText: { "Add existing tag '\($0)'" },
                        action: { tag in
                            withAnimation {
                                viewModel.addTag(tag)
                            }
                        }
                    )
                }

                if !viewModel.tags.isEmpty {
                    TagListView(
                        tags: viewModel.tags,
                        style: .remove,
                        helpText: { "Remove tag '\($0)'" },
                        action: { tag in
                            withAnimation {
                                viewModel.removeTag(tag)
                            }
                        }
                    )
                }
            }
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        ComposerTagsRow(
            viewModel: .init(tags: ["swift", "macos"]),
            existingTags: ["swift", "swiftui", "ios"]
        )
        .frame(width: 400)
        .padding()
    }

#endif
