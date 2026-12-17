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

    // MARK: - Public

    var body: some View {
        PictureThumbnail(
            url: picture.photoURL?.imagePreviewURL,
            caption: picture.caption,
            altText: picture.alt
        )
        .onTapGesture(count: 2) {
            openWindow(id: EditPictureWindow.id, value: picture.editRoute)
        }
        .contextMenu {
            PictureContextMenu(
                picture: picture,
                viewModel: viewModel,
                showDeleteConfirmation: $showDeleteConfirmation
            )
        }
        .deleteConfirmation(isPresented: $showDeleteConfirmation) {
            viewModel.delete(picture)
        }
    }
}

// MARK: - PictureContextMenu

private struct PictureContextMenu: View {

    // MARK: - Properties

    let picture: SomePicture
    let viewModel: PicturesListViewModel

    @Binding var showDeleteConfirmation: Bool
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        Button {
            openWindow(id: EditPictureWindow.id, value: picture.editRoute)
        } label: {
            Label("Edit Picture Description", systemImage: "pencil")
        }

        Divider()

        Button {
            viewModel.copyPhotoURLToClipboard(of: picture)
        } label: {
            Label("Copy Picture URL", systemImage: "link")
        }

        Button {
            viewModel.copySomePicsURLToClipboard(of: picture)
        } label: {
            Label("Copy Some Pics URL", systemImage: "link")
        }

        Button {
            viewModel.copyMarkdownLinkToClipboard(of: picture)
        } label: {
            Label("Copy as Markdown Link", systemImage: "doc.text")
        }

        Button {
            viewModel.copyMarkdownImageToClipboard(of: picture)
        } label: {
            Label("Copy as Markdown Image", systemImage: "photo")
        }

        Divider()

        if let pageURL = picture.pageURL {
            Button {
                openURL(pageURL)
            } label: {
                Label("Open in Browser", systemImage: "safari")
            }

            ShareLink(item: pageURL) {
                Label("Share", systemImage: "square.and.arrow.up")
            }
        }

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

        Divider()

        Button {
            showDeleteConfirmation = true
        } label: {
            Label("Delete Picture", systemImage: "trash")
        }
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
