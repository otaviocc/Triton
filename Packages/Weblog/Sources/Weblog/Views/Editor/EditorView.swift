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
import FoundationExtensions
import SwiftData
import SwiftUI
import WeblogPersistenceService

struct EditorView: View {

    // MARK: - Properties

    @State private var viewModel: EditorViewModel
    @Environment(\.dismiss) private var dismiss

    // MARK: - Lifecycle

    init(
        viewModel: EditorViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    var body: some View {
        VStack(spacing: 0) {
            EditorScheduleRow(viewModel: viewModel)

            Divider()

            EditorTagsRow(viewModel: viewModel)

            Divider()

            ComposerTextEditor("Entry body", text: $viewModel.body)
                .disabled(viewModel.isTextEditorDisabled)
                .font(.body.monospaced())
                .frame(minHeight: 240)
        }
        .toolbar(id: "weblog.editor") {
            if viewModel.shouldShowProgress {
                ToolbarItem(
                    id: "weblog.editor.progress",
                    placement: .automatic
                ) {
                    ProgressToolbarItem()
                }
            }

            ToolbarItem(
                id: "weblog.editor.publish",
                placement: .automatic
            ) {
                EditorPublishButton(viewModel: viewModel)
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

// MARK: - EditorScheduleRow

private struct EditorScheduleRow: View {

    // MARK: - Properties

    @Bindable var viewModel: EditorViewModel

    // MARK: - Public

    var body: some View {
        ComposerRow("Date") {
            DatePicker(
                "Date",
                selection: $viewModel.date,
                displayedComponents: [.date]
            )
            .labelsHidden()
            .help("Select publication date")

            DatePicker(
                "Time",
                selection: $viewModel.date,
                displayedComponents: [.hourAndMinute]
            )
            .labelsHidden()
            .help("Select publication time")

            Spacer()

            Text("Status")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            Picker(
                selection: $viewModel.status,
                content: {
                    ForEach(WeblogEntryStatus.allCases) { status in
                        Text(status.displayName)
                    }
                },
                label: { Text("Status") }
            )
            .pickerStyle(.menu)
            .labelsHidden()
            .fixedSize()
            .help("Select publication visibility")
        }
    }
}

// MARK: - EditorTagsRow

private struct EditorTagsRow: View {

    // MARK: - Properties

    @Bindable var viewModel: EditorViewModel

    @Query(WeblogTag.fetchDescriptor()) private var existingTags: [WeblogTag]

    // MARK: - Public

    var body: some View {
        ComposerRow("Tags") {
            VStack(alignment: .leading, spacing: 8) {
                TextField("Add tag", text: $viewModel.tagInput, prompt: Text("Type a tag and press Return"))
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
                        viewModel.updateTagSuggestions(from: existingTags.map(\.title))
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

// MARK: - EditorPublishButton

private struct EditorPublishButton: View {

    // MARK: - Properties

    let viewModel: EditorViewModel

    // MARK: - Public

    var body: some View {
        Button {
            viewModel.publishWeblogEntry()
        } label: {
            Label("Publish", systemImage: viewModel.isSubmitDisabled ? "paperplane" : "paperplane.fill")
        }
        .help("Publish weblog entry")
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(viewModel.isSubmitDisabled)
    }
}

// MARK: - PreviewProvider

#if DEBUG

    #Preview("Draft", traits: .sizeThatFitsLayout) {
        EditorView(
            viewModel: EditorViewModelMother.makeEditorViewModel()
        )
    }

    #Preview("Live with Tags", traits: .sizeThatFitsLayout) {
        EditorView(
            viewModel: EditorViewModelMother.makeEditorViewModel(
                status: .live,
                tags: ["Foo", "Bar"]
            )
        )
    }

#endif
