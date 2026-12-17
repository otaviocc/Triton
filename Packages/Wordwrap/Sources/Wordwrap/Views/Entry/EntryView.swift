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
import WordwrapPersistenceService

struct EntryView: View {

    // MARK: - Properties

    let entry: WordwrapEntry
    let showsDate: Bool
    let viewModel: EntriesListViewModel

    @State private var showDeleteConfirmation = false
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            EntryDateColumn(
                date: entry.createdDate,
                showsDate: showsDate
            )

            VStack(alignment: .leading, spacing: 4) {
                EntryHeader(
                    date: entry.createdDate,
                    isCrossPostedToMastodon: entry.isCrossPostedToMastodon,
                    allowsReplies: entry.allowReplies,
                    isPublished: entry.published
                )

                Text(entry.text)
                    .truncationMode(.tail)
                    .lineLimit(10)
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
        .accessibilityElement(children: .combine)
    }

    // MARK: - Private

    @ViewBuilder
    private func makeContextualMenu() -> some View {
        makeEditEntryMenuItem()
        Divider()
        makeCopyTextMenuItem()

        if entry.isPublic, let url = entry.permanentURL {
            makeCopyEntryURLMenuItem()
            makeCopyMarkdownLinkMenuItem()
            Divider()
            makeOpenInBrowserMenuItem(url: url)
            makeShareMenuItem(url: url)
            makeShareOnStatuslogMenuItem(url: url)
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

    private func makeCopyTextMenuItem() -> some View {
        Button {
            viewModel.copyTextToClipboard(of: entry)
        } label: {
            Label("Copy Text", systemImage: "doc.on.doc")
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
            Label("Copy as Markdown Link", systemImage: "doc.text")
        }
    }

    private func makeOpenInBrowserMenuItem(
        url: URL
    ) -> some View {
        Button {
            openURL(url)
        } label: {
            Label("Open in Browser", systemImage: "safari")
        }
    }

    private func makeShareMenuItem(
        url: URL
    ) -> some View {
        ShareLink(item: url) {
            Label("Share", systemImage: "square.and.arrow.up")
        }
    }

    @ViewBuilder
    private func makeShareOnStatuslogMenuItem(
        url: URL
    ) -> some View {
        let message = "Check out this: [Wordwrap entry](\(url.absoluteString))"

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

    private func makeDeleteEntryMenuItem() -> some View {
        Button {
            showDeleteConfirmation = true
        } label: {
            Label("Delete Entry", systemImage: "trash")
        }
    }

    private func openEditor() {
        openWindow(
            id: EditWordwrapEntryWindow.id,
            value: EditWordwrapEntry(
                address: entry.address,
                entry: entry.entry,
                created: entry.createdDate,
                text: entry.text,
                isPublished: entry.published,
                allowsReplies: entry.allowReplies,
                isCrossPostedToMastodon: entry.isCrossPostedToMastodon
            )
        )
    }
}

// MARK: - EntryDateColumn

private struct EntryDateColumn: View {

    // MARK: - Properties

    let date: Date
    let showsDate: Bool

    // MARK: - Public

    var body: some View {
        VStack(spacing: 0) {
            if showsDate {
                Text(date, format: .dateTime.day())
                    .font(.largeTitle)
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .foregroundStyle(.primary)

                Text(date, format: .dateTime.month(.abbreviated))
                    .font(.caption)
                    .textCase(.uppercase)
                    .foregroundStyle(.secondary)

                Text(date, format: .dateTime.year())
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(width: 52, alignment: .top)
        .accessibilityHidden(true)
    }
}

// MARK: - EntryHeader

private struct EntryHeader: View {

    // MARK: - Properties

    let date: Date
    let isCrossPostedToMastodon: Bool
    let allowsReplies: Bool
    let isPublished: Bool

    // MARK: - Public

    var body: some View {
        HStack(alignment: .center) {
            Text(date, format: .dateTime.hour().minute())
                .textCase(.uppercase)
                .accessibilityLabel(
                    Text(date, format: .dateTime.day().month().year().hour().minute())
                )

            if isCrossPostedToMastodon {
                Image(systemName: "arrow.triangle.branch")
                    .help("Cross-posted to Mastodon")
                    .accessibilityLabel("Cross-posted to Mastodon")
            }

            if allowsReplies {
                Image(systemName: "bubble.left")
                    .help("Replies allowed")
                    .accessibilityLabel("Replies allowed")
            }

            if !isPublished {
                Spacer()

                Text("Draft")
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

    #Preview("Published") {
        EntryView(
            entry: WordwrapEntry.makeEntry(),
            showsDate: true,
            viewModel: EntriesListViewModelMother.makeEntriesListViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Draft") {
        EntryView(
            entry: WordwrapEntry.makeEntry(published: false),
            showsDate: true,
            viewModel: EntriesListViewModelMother.makeEntriesListViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Same Day") {
        EntryView(
            entry: WordwrapEntry.makeEntry(),
            showsDate: false,
            viewModel: EntriesListViewModelMother.makeEntriesListViewModel()
        )
        .frame(width: 420)
    }

#endif
