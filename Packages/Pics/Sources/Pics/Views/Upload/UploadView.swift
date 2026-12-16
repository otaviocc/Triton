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
import PhotosUI
import PicsPersistenceService
import SwiftData
import SwiftUI

struct UploadView: View {

    // MARK: - Properties

    @State private var viewModel: UploadViewModel
    @Environment(\.dismiss) private var dismiss

    // MARK: - Lifecycle

    init(
        viewModel: UploadViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            UploadSidebar(viewModel: viewModel)
                .frame(width: 200)
                .padding()

            Divider()

            UploadEditor(viewModel: viewModel)
        }
        .composerOptionsBar {
            Toggle(isOn: $viewModel.isHidden) {
                Label("Hidden", systemImage: viewModel.isHidden ? "eye.slash" : "eye")
            }
            .tint(.omg15)
            .help("Hide image from public gallery")
        }
        .toolbar(id: "pics.upload") {
            if viewModel.shouldShowProgress {
                ToolbarItem(
                    id: "pics.upload.progress",
                    placement: .automatic
                ) {
                    ProgressToolbarItem()
                }
            }

            if viewModel.showAddressesPicker {
                ToolbarItem(
                    id: "pics.upload.address",
                    placement: .automatic
                ) {
                    AddressPickerToolbarItem(
                        addresses: viewModel.addresses,
                        selection: $viewModel.selectedAddress,
                        helpText: "Select address for picture upload"
                    )
                }
            }

            ToolbarItem(
                id: "pics.upload.submit",
                placement: .automatic
            ) {
                UploadPictureButton(viewModel: viewModel)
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

// MARK: - UploadSidebar

private struct UploadSidebar: View {

    // MARK: - Properties

    let viewModel: UploadViewModel

    @State private var selectedItem: PhotosPickerItem?

    // MARK: - Public

    var body: some View {
        VStack {
            if viewModel.imageData != nil {
                UploadPicturePreview(image: viewModel.previewImage)

                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.imageData = nil
                        selectedItem = nil
                    }
                } label: {
                    Label("Remove", systemImage: "trash")
                }
                .help("Remove selected image")
                .buttonStyle(.bordered)
            } else {
                UploadDropZone(
                    viewModel: viewModel,
                    selectedItem: $selectedItem
                )
            }
        }
    }
}

// MARK: - UploadPicturePreview

private struct UploadPicturePreview: View {

    // MARK: - Properties

    let image: CGImage?

    // MARK: - Public

    var body: some View {
        if let image {
            Image(image, scale: 1.0, label: Text("Selected Image"))
                .resizable()
                .scaledToFit()
                .clipped()
                .clipShape(.rect(cornerRadius: 8))
        }
    }
}

// MARK: - UploadDropZone

private struct UploadDropZone: View {

    // MARK: - Properties

    @Bindable var viewModel: UploadViewModel
    @Binding var selectedItem: PhotosPickerItem?

    // MARK: - Public

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 8)
                .fill(
                    AnyShapeStyle(
                        viewModel.isDragging ? .accentColor.opacity(0.3) : .secondary.opacity(0.05)
                    )
                )
                .stroke(.secondary, style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
                .opacity(0.3)
                .frame(minHeight: 200)

            VStack(spacing: 12) {
                Image(systemName: viewModel.dropZoneImageName)
                    .font(.system(size: 48))
                    .foregroundStyle(viewModel.isDragging ? .accentColor : .secondary)
                    .accessibilityHidden(true)

                if !viewModel.isDragging {
                    Text("Drag your picture here or click the button to select one from your Photo Library")
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)

                    UploadPicturePicker(
                        viewModel: viewModel,
                        selectedItem: $selectedItem
                    )
                }
            }
            .padding(.vertical, 16)
        }
        .onDrop(of: [.image], isTargeted: $viewModel.isDragging) { providers in
            Task {
                await viewModel.handleImageDrop(providers: providers)
            }
            return true
        }
    }
}

// MARK: - UploadPicturePicker

private struct UploadPicturePicker: View {

    // MARK: - Properties

    let viewModel: UploadViewModel

    @Binding var selectedItem: PhotosPickerItem?

    // MARK: - Public

    var body: some View {
        PhotosPicker(
            selection: $selectedItem,
            matching: .images,
            photoLibrary: .shared()
        ) {
            Text("Select from Library")
        }
        .help("Choose an image from your photo library")
        .task(id: selectedItem) {
            guard let selectedItem else { return }

            viewModel.imageData = try? await selectedItem.loadTransferable(type: Data.self)
        }
        .buttonStyle(.borderedProminent)
    }
}

// MARK: - UploadEditor

private struct UploadEditor: View {

    // MARK: - Properties

    @Bindable var viewModel: UploadViewModel

    // MARK: - Public

    var body: some View {
        VStack(spacing: 0) {
            ComposerTextEditor("Caption", text: $viewModel.caption, prompt: "Caption")
                .font(.body.monospaced())
                .frame(minHeight: 80)
                .help("Add a caption for your image")

            Divider()

            ComposerTextEditor("Alt text", text: $viewModel.altText, prompt: "Alt text")
                .font(.body.monospaced())
                .frame(minHeight: 80)
                .help("Add descriptive alt text for accessibility")
                .safeAreaInset(edge: .trailing, alignment: .bottom, spacing: 0) {
                    if viewModel.canGenerateAltText {
                        GenerateAltTextButton(isGenerating: viewModel.isGeneratingAltText) {
                            viewModel.generateAltText()
                        }
                        .disabled(viewModel.isGenerateAltTextDisabled)
                    }
                }

            Divider()

            UploadTagsRow(viewModel: viewModel)
        }
    }
}

// MARK: - UploadTagsRow

private struct UploadTagsRow: View {

    // MARK: - Properties

    @Bindable var viewModel: UploadViewModel

    @Query(SomeTag.fetchDescriptor()) private var existingTags: [SomeTag]

    // MARK: - Public

    var body: some View {
        ComposerRow("Tags") {
            VStack(alignment: .leading, spacing: 8) {
                TextField("Add tag", text: $viewModel.tagInput)
                    .autocorrectionDisabled(true)
                    .textFieldStyle(.plain)
                    .font(.body.monospaced())
                    .help("Enter a tag and press the return key to add it, or press tab to select the first suggestion")
                    .onSubmit {
                        withAnimation(.easeInOut(duration: 0.2)) {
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
                            withAnimation(.easeInOut(duration: 0.2)) {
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
                            withAnimation(.easeInOut(duration: 0.2)) {
                                viewModel.removeTag(tag)
                            }
                        }
                    )
                }
            }
        }
    }
}

// MARK: - UploadPictureButton

private struct UploadPictureButton: View {

    // MARK: - Properties

    let viewModel: UploadViewModel

    // MARK: - Public

    var body: some View {
        Button {
            viewModel.uploadPicture()
        } label: {
            Label("Upload", systemImage: viewModel.isSubmitDisabled ? "paperplane" : "paperplane.fill")
        }
        .help("Upload picture")
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(viewModel.isSubmitDisabled)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Without Data") {
        UploadView(
            viewModel: UploadViewModelMother.makeUploadViewModel()
        )
    }

    #Preview("With Data") {
        UploadView(
            viewModel: UploadViewModelMother.makeUploadViewModel(
                caption: "This is the photo caption",
                altText: "This is a very long alt text for the image, describing the image.",
                isHidden: false,
                tags: ["foo", "bar"],
                imageData: DataMother.makeSquareImageData()
            )
        )
    }

    #Preview("Drag-And-Drop") {
        UploadView(
            viewModel: UploadViewModelMother.makeUploadViewModel(
                isDragging: true
            )
        )
    }

#endif
