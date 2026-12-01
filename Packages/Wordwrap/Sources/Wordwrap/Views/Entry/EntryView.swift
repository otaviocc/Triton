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

struct EntryView: View {

    // MARK: - Properties

    @State private var showDeleteConfirmation = false
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    private let viewModel: EntryViewModel

    // MARK: - Lifecycle

    init(
        viewModel: EntryViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            makeHeaderView()
            makeContentView()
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
            viewModel.delete()
        }
    }

    // MARK: - Private

    private func makeHeaderView() -> some View {
        HStack(alignment: .center) {
            Text(viewModel.created, format: .dateTime.day().month().year().hour().minute())
                .textCase(.uppercase)
            if !viewModel.published {
                Text("Draft")
                    .textCase(.uppercase)
                Image(systemName: "eye.slash")
                    .accessibilityHidden(true)
            }

            if viewModel.isCrossPostedToMastodon {
                Image(systemName: "arrow.triangle.branch")
                    .help("Cross-posted to Mastodon")
                    .accessibilityLabel("Cross-posted to Mastodon")
            }

            if viewModel.allowReplies {
                Image(systemName: "bubble.left")
                    .help("Replies allowed")
                    .accessibilityLabel("Replies allowed")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private func makeContentView() -> some View {
        Text(viewModel.text)
            .truncationMode(.tail)
            .lineLimit(10)
            .foregroundStyle(.primary)
    }

    @ViewBuilder
    private func makeContextualMenu() -> some View {
        makeEditEntryMenuItem()
        Divider()
        makeCopyTextMenuItem()

        if viewModel.isPublic, let url = viewModel.permanentURL {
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
            viewModel.copyTextToClipboard()
        } label: {
            Label("Copy Text", systemImage: "doc.on.doc")
        }
    }

    private func makeCopyEntryURLMenuItem() -> some View {
        Button {
            viewModel.copyEntryURLToClipboard()
        } label: {
            Label("Copy Entry URL", systemImage: "link")
        }
    }

    private func makeCopyMarkdownLinkMenuItem() -> some View {
        Button {
            viewModel.copyMarkdownLinkToClipboard()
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
                address: viewModel.address,
                entry: viewModel.entry,
                created: viewModel.created,
                text: viewModel.text,
                isPublished: viewModel.published,
                allowsReplies: viewModel.allowReplies,
                isCrossPostedToMastodon: viewModel.isCrossPostedToMastodon
            )
        )
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Published") {
        EntryView(
            viewModel: EntryViewModelMother.makeEntryViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Draft") {
        EntryView(
            viewModel: EntryViewModelMother.makeEntryViewModel(
                published: false
            )
        )
        .frame(width: 420)
    }

#endif
