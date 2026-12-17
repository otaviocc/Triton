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
import Route
import SessionServiceInterface
import SwiftUI

/// Main view for the Weblog feature.
///
/// `WeblogApp` is the root view that displays the list of weblog entries with
/// sorting capabilities. It provides access to creating new blog posts, editing
/// existing entries, and managing the weblog timeline.
struct WeblogApp: View {

    // MARK: - Properties

    @AppStorage(WeblogEntriesListSort.key) private var sort: WeblogEntriesListSort = .publishedDateDescending
    @State private var viewModel: WeblogAppViewModel
    @State private var listViewModel: WeblogEntriesListViewModel

    // MARK: - Lifecycle

    init(
        viewModel: WeblogAppViewModel,
        listViewModel: WeblogEntriesListViewModel
    ) {
        self.viewModel = viewModel
        self.listViewModel = listViewModel
    }

    // MARK: - Public

    var body: some View {
        switch viewModel.address {
        case .notSet:
            ContentUnavailableViewFactory.makeSignedOutFeature(.weblog)
        case let .address(current):
            WeblogEntriesListView(
                address: current,
                sort: sort,
                viewModel: listViewModel
            )
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    WeblogConfigurationButton(address: current)
                }

                ToolbarItem(placement: .automatic) {
                    SelectionToolbarItem(
                        options: WeblogEntriesListSort.allCases,
                        selection: $sort,
                        itemLabel: { $0.localizedTitle },
                        style: SortSelectionToolbarItemStyle(),
                        helpText: "Sort entries"
                    )
                }

                ToolbarItem(placement: .automatic) {
                    ControlGroup {
                        OpenWeblogButton(address: current)
                        NewWeblogEntryButton(address: current)
                    } label: {
                        Label("Weblog Actions", systemImage: "square.and.pencil")
                    }
                }
            }
            .focusedSceneValue(\.refreshAction, makeRefreshAction())
        }
    }

    // MARK: - Private

    private func makeRefreshAction() -> FeatureRefreshAction? {
        guard !viewModel.isLoading else { return nil }

        return FeatureRefreshAction(viewModel)
    }
}

// MARK: - WeblogConfigurationButton

private struct WeblogConfigurationButton: View {

    // MARK: - Properties

    let address: SelectedAddress

    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        Button {
            openURL(URL(weblogConfigurationFor: address))
        } label: {
            Label("Configuration", systemImage: "gearshape")
        }
        .help("Open Weblog configuration")
    }
}

// MARK: - OpenWeblogButton

private struct OpenWeblogButton: View {

    // MARK: - Properties

    let address: SelectedAddress

    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        Button {
            openURL(URL(weblogFor: address))
        } label: {
            Label("Open Weblog", systemImage: "safari")
        }
        .help("Open Weblog")
    }
}

// MARK: - NewWeblogEntryButton

private struct NewWeblogEntryButton: View {

    // MARK: - Properties

    let address: SelectedAddress

    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            openWindow(
                id: EditWeblogEntryWindow.id,
                value: EditWeblogEntry(
                    address: address,
                    body: "# Title of your post\n\nThis is the body of your post...",
                    date: .init(),
                    entryID: nil,
                    status: nil,
                    tags: .init()
                )
            )
        } label: {
            Label("New Entry", systemImage: "plus")
        }
        .help("Create new weblog entry")
        .keyboardShortcut("n", modifiers: .command)
    }
}
