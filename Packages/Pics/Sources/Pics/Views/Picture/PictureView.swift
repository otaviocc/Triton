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
import PicsPersistenceService
import Route
import SwiftUI

struct PictureView: View {

    // MARK: - Properties

    let picture: SomePicture
    let viewModel: PicturesListViewModel

    @State private var showDeleteConfirmation = false
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        PictureThumbnail(
            url: picture.photoURL?.imagePreviewURL,
            caption: picture.caption,
            altText: picture.alt
        )
        .onTapGesture(count: 2) {
            openEditor()
        }
        .contextMenu {
            makeContextualMenu()
        }
        .deleteConfirmation(isPresented: $showDeleteConfirmation) {
            viewModel.delete(picture)
        }
    }

    // MARK: - Private

    @ViewBuilder
    private func makeContextualMenu() -> some View {
        makeEditPictureMenuItem()
        Divider()
        makeCopyPhotoURLMenuItem()
        makeCopySomePicsURLMenuItem()
        makeCopyMarkdownLinkMenuItem()
        makeCopyMarkdownImageMenuItem()
        Divider()
        makeOpenInBrowserMenuItem()
        makeShareMenuItem()
        makeShareOnStatuslogMenuItem()
        Divider()
        makeDeletePictureMenuItem()
    }

    private func makeEditPictureMenuItem() -> some View {
        Button {
            openEditor()
        } label: {
            Label("Edit Picture Description", systemImage: "pencil")
        }
    }

    private func makeCopyPhotoURLMenuItem() -> some View {
        Button {
            viewModel.copyPhotoURLToClipboard(of: picture)
        } label: {
            Label("Copy Picture URL", systemImage: "link")
        }
    }

    private func makeCopySomePicsURLMenuItem() -> some View {
        Button {
            viewModel.copySomePicsURLToClipboard(of: picture)
        } label: {
            Label("Copy Some Pics URL", systemImage: "link")
        }
    }

    private func makeCopyMarkdownLinkMenuItem() -> some View {
        Button {
            viewModel.copyMarkdownLinkToClipboard(of: picture)
        } label: {
            Label("Copy as Markdown Link", systemImage: "doc.text")
        }
    }

    private func makeCopyMarkdownImageMenuItem() -> some View {
        Button {
            viewModel.copyMarkdownImageToClipboard(of: picture)
        } label: {
            Label("Copy as Markdown Image", systemImage: "photo")
        }
    }

    @ViewBuilder
    private func makeOpenInBrowserMenuItem() -> some View {
        if let pageURL = picture.pageURL {
            Button {
                openURL(pageURL)
            } label: {
                Label("Open in Browser", systemImage: "safari")
            }
        }
    }

    @ViewBuilder
    private func makeShareMenuItem() -> some View {
        if let pageURL = picture.pageURL {
            ShareLink(item: pageURL) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        }
    }

    private func makeShareOnStatuslogMenuItem() -> some View {
        Button {
            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(
                    message: picture.markdownLink ?? "",
                    emoji: "📷"
                )
            )
        } label: {
            Label("Share on Statuslog", systemImage: "message")
        }
    }

    private func makeDeletePictureMenuItem() -> some View {
        Button {
            showDeleteConfirmation = true
        } label: {
            Label("Delete Picture", systemImage: "trash")
        }
    }

    private func openEditor() {
        openWindow(
            id: EditPictureWindow.id,
            value: EditPicture(
                address: picture.address,
                pictureID: picture.id,
                caption: picture.caption,
                altText: picture.alt,
                tags: picture.tags
            )
        )
    }
}

// MARK: - PictureThumbnail

private struct PictureThumbnail: View {

    // MARK: - Properties

    let url: URL?
    let caption: String?
    let altText: String?

    // MARK: - Computed Properties

    private var accessibilityDescription: String {
        [altText, caption]
            .compactMap(\.self)
            .first { !$0.isEmpty } ?? "Picture"
    }

    // MARK: - Public

    var body: some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case let .success(image):
                        image
                            .resizable()
                            .scaledToFill()
                    case .failure:
                        Image(systemName: "photo")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                    default:
                        ProgressView()
                    }
                }
            }
            .clipShape(.rect(cornerRadius: 8))
            .contentShape(.rect(cornerRadius: 8))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityDescription)
            .accessibilityAddTraits(.isImage)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview() {
        PictureView(
            picture: SomePicture.makePicture(),
            viewModel: PicturesListViewModelMother.makePicturesListViewModel()
        )
        .frame(width: 200, height: 200)
    }

#endif
