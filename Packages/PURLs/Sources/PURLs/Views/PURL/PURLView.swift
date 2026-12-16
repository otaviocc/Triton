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
import PURLsPersistenceService
import Route
import SwiftUI

struct PURLView: View {

    // MARK: - Properties

    let purl: PURL
    let viewModel: PURLsListViewModel

    @State private var showDeleteConfirmation = false
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            FaviconView(url: purl.url)

            PURLDetails(
                name: purl.name,
                originalURL: purl.url,
                permanentURL: purl.permanentURL
            )
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .card(.omgBackground)
        .accessibilityElement(children: .combine)
        .contextMenu {
            makeContextualMenu()
        }
        .deleteConfirmation(isPresented: $showDeleteConfirmation) {
            viewModel.delete(purl)
        }
    }

    // MARK: - Private

    @ViewBuilder
    private func makeContextualMenu() -> some View {
        makeCopyPURLMenuItem()
        makeCopyMarkdownLinkMenuItem()
        Divider()
        makeOpenInBrowserMenuItem()
        makeShareMenuItem()
        makeShareOnStatuslogMenuItem()
        Divider()
        makeDeletePURLMenuItem()
    }

    private func makeCopyPURLMenuItem() -> some View {
        Button {
            viewModel.copyPURLToClipboard(of: purl)
        } label: {
            Label("Copy PURL", systemImage: "link")
        }
    }

    private func makeCopyMarkdownLinkMenuItem() -> some View {
        Button {
            viewModel.copyMarkdownToClipboard(of: purl)
        } label: {
            Label("Copy as Markdown URL", systemImage: "link")
        }
    }

    private func makeShareMenuItem() -> some View {
        ShareLink(item: purl.permanentURL) {
            Label("Share", systemImage: "square.and.arrow.up")
        }
    }

    @ViewBuilder
    private func makeShareOnStatuslogMenuItem() -> some View {
        let url = purl.permanentURL.absoluteString
        let message = "Check out this: [\(url)](\(url))"

        Button {
            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(
                    message: message,
                    emoji: "🔗"
                )
            )
        } label: {
            Label("Share on Statuslog", systemImage: "message")
        }
    }

    private func makeOpenInBrowserMenuItem() -> some View {
        Button {
            openURL(purl.permanentURL)
        } label: {
            Label("Open in Browser", systemImage: "safari")
        }
    }

    private func makeDeletePURLMenuItem() -> some View {
        Button {
            showDeleteConfirmation = true
        } label: {
            Label("Delete PURL", systemImage: "trash")
        }
    }
}

// MARK: - PURLDetails

private struct PURLDetails: View {

    // MARK: - Properties

    let name: String
    let originalURL: URL
    let permanentURL: URL

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .textCase(.uppercase)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(originalURL.absoluteString)
                .font(.title2)
                .lineLimit(1)
                .truncationMode(.tail)
                .foregroundStyle(.primary)

            Text(permanentURL.absoluteString)
                .font(.subheadline)
                .foregroundStyle(.accentColor)
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        PURLView(
            purl: PURL.makePURL(),
            viewModel: PURLsListViewModelMother.makePURLsListViewModel()
        )
        .frame(width: 420)
    }

#endif
