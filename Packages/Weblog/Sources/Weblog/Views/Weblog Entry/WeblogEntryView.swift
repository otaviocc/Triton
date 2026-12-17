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
import Route
import SwiftUI
import WeblogPersistenceService

struct WeblogEntryView: View {

    // MARK: - Properties

    let entry: WeblogEntry
    let viewModel: WeblogEntriesListViewModel

    @State private var showDeleteConfirmation = false
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            WeblogEntryHeader(
                date: entry.publishedDate,
                status: entry.isLive ? nil : entry.status
            )

            Text(entry.title)
                .truncationMode(.tail)
                .lineLimit(2)
                .foregroundStyle(.primary)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .card(.omgBackground)
        .onTapGesture(count: 2) {
            openEditor()
        }
        .contextMenu {
            makeContextualMenu()
        }
        .deleteConfirmation(isPresented: $showDeleteConfirmation) {
            viewModel.delete(entry)
        }
    }

    // MARK: - Private

    @ViewBuilder
    private func makeContextualMenu() -> some View {
        makeEditEntryMenuItem()

        if !entry.isDraft {
            Divider()
            makeCopyEntryURLMenuItem()
            makeCopyMarkdownLinkMenuItem()
        }

        if !entry.isDraft {
            Divider()
            makeOpenInBrowserMenuItem()
            makeShareMenuItem()
            makeShareOnStatuslogMenuItem()
        }

        Divider()
        makeDeleteEntryMenuItem()
    }

    private func makeEditEntryMenuItem() -> some View {
        Button {
            openEditor()
        } label: {
            Label("Edit Entry", systemImage: "pencil")
        }
    }

    private func makeCopyEntryURLMenuItem() -> some View {
        Button {
            viewModel.copyEntryURLToClipboard(of: entry)
        } label: {
            Label("Copy Entry URL", systemImage: "link")
        }
    }

    private func makeCopyMarkdownLinkMenuItem() -> some View {
        Button {
            viewModel.copyMarkdownLinkToClipboard(of: entry)
        } label: {
            Label("Copy as Markdown Link", systemImage: "link")
        }
    }

    private func makeOpenInBrowserMenuItem() -> some View {
        Button {
            openURL(entry.permanentURL)
        } label: {
            Label("Open in Browser", systemImage: "safari")
        }
    }

    private func makeShareMenuItem() -> some View {
        ShareLink(item: entry.permanentURL) {
            Label("Share", systemImage: "square.and.arrow.up")
        }
    }

    @ViewBuilder
    private func makeShareOnStatuslogMenuItem() -> some View {
        let url = entry.permanentURL.absoluteString
        let message = "Check out my blog post: [\(entry.title)](\(url))"

        Button {
            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(
                    message: message,
                    emoji: "📝"
                )
            )
        } label: {
            Label("Share on Statuslog", systemImage: "message")
        }
    }

    private func makeDeleteEntryMenuItem() -> some View {
        Button {
            showDeleteConfirmation = true
        } label: {
            Label("Delete Entry", systemImage: "trash")
        }
    }

    private func openEditor() {
        openWindow(
            id: EditWeblogEntryWindow.id,
            value: EditWeblogEntry(
                address: entry.address,
                body: entry.body,
                date: entry.publishedDate,
                entryID: entry.id,
                status: entry.status,
                tags: entry.tags ?? []
            )
        )
    }
}

// MARK: - WeblogEntryHeader

private struct WeblogEntryHeader: View {

    // MARK: - Properties

    let date: Date
    let status: String?

    // MARK: - Public

    var body: some View {
        HStack(alignment: .center, spacing: 4) {
            Image(systemName: "clock")
                .accessibilityHidden(true)

            Text(date, format: Date.FormatStyle(date: .abbreviated, time: .omitted))
                .textCase(.uppercase)

            if let status {
                Spacer()

                Text(status)
                    .textCase(.uppercase)
                    .foregroundStyle(.accentColor)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Is Draft") {
        WeblogEntryView(
            entry: WeblogEntry.makeWeblogEntry(isDraft: true),
            viewModel: WeblogEntriesListViewModelMother.makeWeblogEntriesListViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Is Published") {
        WeblogEntryView(
            entry: WeblogEntry.makeWeblogEntry(isDraft: false),
            viewModel: WeblogEntriesListViewModelMother.makeWeblogEntriesListViewModel()
        )
        .frame(width: 420)
    }

#endif
