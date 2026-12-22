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

import CharmsPersistenceService
import DesignSystem
import Route
import SwiftUI

struct GivenCharmView: View {

    // MARK: - Properties

    let charm: GivenCharm
    let svg: String?
    let refreshCount: Int
    let viewModel: GivenCharmsListViewModel

    @State private var showDeleteConfirmation = false

    // MARK: - Public

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            CharmArtworkView(svg: svg)
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 4) {
                GivenCharmHeader(
                    date: charm.givenDate,
                    isNotePrivate: charm.showsPrivateNoteIndicator,
                    isNoteHidden: charm.showsHiddenNoteIndicator
                )

                GivenCharmTitle(
                    name: charm.name,
                    personDescription: charm.personDescription
                )

                if let note = charm.visibleNote {
                    Text(note)
                        .foregroundStyle(.primary)
                }
            }
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
        .card(.omgBackground)
        .accessibilityElement(children: .combine)
        .contextMenu {
            GivenCharmContextMenu(
                charm: charm,
                viewModel: viewModel,
                showDeleteConfirmation: $showDeleteConfirmation
            )
        }
        .deleteConfirmation(
            isPresented: $showDeleteConfirmation,
            title: "Delete this note?",
            message: "The charm stays in your Charm Case, but the note can’t be recovered."
        ) {
            viewModel.deleteNote(of: charm)
        }
        .task(id: ArtworkRequest(charmID: charm.charmID, refreshCount: refreshCount)) {
            await viewModel.fetchArtwork(of: charm)
        }
    }
}

// MARK: - GivenCharmContextMenu

private struct GivenCharmContextMenu: View {

    // MARK: - Properties

    let charm: GivenCharm
    let viewModel: GivenCharmsListViewModel

    @Binding var showDeleteConfirmation: Bool
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        let giveBackRoute = charm.giveBackRoute

        if let giveBackRoute {
            Button {
                openWindow(id: GiveCharmWindow.id, value: giveBackRoute)
            } label: {
                Label("Give One Back", systemImage: "gift")
            }
        }

        if charm.canToggleNoteVisibility {
            Button {
                viewModel.toggleNoteVisibility(of: charm)
            } label: {
                if charm.isNoteHidden {
                    Label("Show Note", systemImage: "eye")
                } else {
                    Label("Hide Note", systemImage: "eye.slash")
                }
            }
        }

        if giveBackRoute != nil || charm.canToggleNoteVisibility {
            Divider()
        }

        Button {
            viewModel.copyCharmURLToClipboard(of: charm)
        } label: {
            Label("Copy Charm URL", systemImage: "link")
        }

        Button {
            viewModel.copyMarkdownLinkToClipboard(of: charm)
        } label: {
            Label("Copy as Markdown Link", systemImage: "doc.text")
        }

        Divider()

        Button {
            openURL(charm.charmodexURL)
        } label: {
            Label("Open in Browser", systemImage: "safari")
        }

        ShareLink(item: charm.charmodexURL) {
            Label("Share", systemImage: "square.and.arrow.up")
        }

        Button {
            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(message: charm.statuslogMessage)
            )
        } label: {
            Label("Share on Statuslog", systemImage: "message")
        }

        if charm.canDeleteNote {
            Divider()

            Button {
                showDeleteConfirmation = true
            } label: {
                Label("Delete Note", systemImage: "trash")
            }
        }
    }
}

// MARK: - GivenCharmHeader

private struct GivenCharmHeader: View {

    // MARK: - Properties

    let date: Date
    let isNotePrivate: Bool
    let isNoteHidden: Bool

    // MARK: - Public

    var body: some View {
        HStack(alignment: .center) {
            Text(date, format: .dateTime.day().month().year())
                .textCase(.uppercase)

            Spacer()

            if isNotePrivate {
                Image(systemName: "lock")
                    .help("Private note")
                    .accessibilityLabel("Private note")
            }

            if isNoteHidden {
                Image(systemName: "eye.slash")
                    .help("Hidden note")
                    .accessibilityLabel("Hidden note")
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}

// MARK: - GivenCharmTitle

private struct GivenCharmTitle: View {

    // MARK: - Properties

    let name: String
    let personDescription: String?

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(name)
                .font(.headline)
                .foregroundStyle(.primary)

            if let personDescription {
                Text(personDescription)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Received") {
        GivenCharmView(
            charm: GivenCharm.makeGivenCharm(),
            svg: CharmArtwork.makeSVG(),
            refreshCount: 0,
            viewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Hidden Private Note") {
        GivenCharmView(
            charm: GivenCharm.makeGivenCharm(isNotePrivate: true, isNoteHidden: true),
            svg: CharmArtwork.makeSVG(),
            refreshCount: 0,
            viewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Sent, Without Note or Artwork") {
        GivenCharmView(
            charm: GivenCharm.makeGivenCharm(direction: .sent, note: nil),
            svg: nil,
            refreshCount: 0,
            viewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel()
        )
        .frame(width: 420)
    }

#endif
