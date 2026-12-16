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
import PastebinPersistenceService
import Route
import SwiftUI

struct PasteView: View {

    // MARK: - Properties

    let paste: Paste
    let viewModel: PastesListViewModel

    @State private var showDeleteConfirmation = false
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            PasteHeader(
                title: paste.title,
                isListed: paste.listed
            )

            PasteContent(content: paste.content)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .card(.omgBackground)
        .accessibilityElement(children: .combine)
        .onTapGesture(count: 2) {
            openEditor()
        }
        .contextMenu {
            makeContextualMenu()
        }
        .deleteConfirmation(isPresented: $showDeleteConfirmation) {
            viewModel.delete(paste)
        }
    }

    // MARK: - Private

    @ViewBuilder
    private func makeContextualMenu() -> some View {
        makeEditPasteMenuItem()
        Divider()

        if paste.listed {
            makeCopyPasteURLMenuItem()
            makeCopyMarkdownLinkMenuItem()
            makeCopyMarkdownCodeBlockMenuItem()
            Divider()
            makeOpenInBrowserMenuItem()
            makeShareMenuItem()
            makeShareOnStatuslogMenuItem()
            Divider()
        }

        makeDeletePasteMenuItem()
    }

    private func makeEditPasteMenuItem() -> some View {
        Button {
            openEditor()
        } label: {
            Label("Edit Paste", systemImage: "pencil")
        }
    }

    private func makeCopyPasteURLMenuItem() -> some View {
        Button {
            viewModel.copyURLToClipboard(of: paste)
        } label: {
            Label("Copy Paste URL", systemImage: "link")
        }
    }

    private func makeCopyMarkdownLinkMenuItem() -> some View {
        Button {
            viewModel.copyMarkdownLinkToClipboard(of: paste)
        } label: {
            Label("Copy as Markdown Link", systemImage: "doc.text")
        }
    }

    private func makeCopyMarkdownCodeBlockMenuItem() -> some View {
        Button {
            viewModel.copyMarkdownCodeBlockToClipboard(of: paste)
        } label: {
            Label("Copy as Markdown Code Block", systemImage: "apple.terminal")
        }
    }

    private func makeOpenInBrowserMenuItem() -> some View {
        Button {
            openURL(paste.permanentURL)
        } label: {
            Label("Open in Browser", systemImage: "safari")
        }
    }

    private func makeShareMenuItem() -> some View {
        ShareLink(item: paste.permanentURL) {
            Label("Share", systemImage: "square.and.arrow.up")
        }
    }

    @ViewBuilder
    private func makeShareOnStatuslogMenuItem() -> some View {
        let url = paste.permanentURL.absoluteString
        let message = "Check out this: [\(paste.title)](\(url))"

        Button {
            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(
                    message: message
                )
            )
        } label: {
            Label("Share on Statuslog", systemImage: "message")
        }
    }

    private func makeDeletePasteMenuItem() -> some View {
        Button {
            showDeleteConfirmation = true
        } label: {
            Label("Delete Paste", systemImage: "trash")
        }
    }

    private func openEditor() {
        openWindow(
            id: EditPasteWindow.id,
            value: EditPaste(
                address: paste.address,
                title: paste.title,
                content: paste.content,
                isListed: paste.listed
            )
        )
    }
}

// MARK: - PasteHeader

private struct PasteHeader: View {

    // MARK: - Properties

    let title: String
    let isListed: Bool

    // MARK: - Public

    var body: some View {
        HStack(alignment: .center) {
            Text(title)
                .textCase(.uppercase)
            if !isListed {
                Image(systemName: "eye.slash")
                    .help("Unlisted")
                    .accessibilityLabel("Unlisted")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

// MARK: - PasteContent

private struct PasteContent: View {

    // MARK: - Properties

    let content: String

    // MARK: - Public

    var body: some View {
        Text(content)
            .monospaced()
            .truncationMode(.tail)
            .lineLimit(5)
            .foregroundStyle(.primary)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Listed") {
        PasteView(
            paste: Paste.makePaste(),
            viewModel: PastesListViewModelMother.makePastesListViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Unlisted") {
        PasteView(
            paste: Paste.makePaste(listed: false),
            viewModel: PastesListViewModelMother.makePastesListViewModel()
        )
        .frame(width: 420)
    }

#endif
