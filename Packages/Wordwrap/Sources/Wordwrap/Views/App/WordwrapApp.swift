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

/// Main view for the Wordwrap feature.
///
/// `WordwrapApp` is the root view that displays the list of entries with sorting
/// capabilities. It provides access to creating new entries, editing existing ones,
/// and choosing whether entries are published or kept as drafts.
public struct WordwrapApp: View {

    // MARK: - Properties

    @AppStorage(EntriesListSort.key) private var sort: EntriesListSort = .createdNewest
    @State private var viewModel: WordwrapAppViewModel
    @State private var listViewModel: EntriesListViewModel

    // MARK: - Lifecycle

    init(
        viewModel: WordwrapAppViewModel,
        listViewModel: EntriesListViewModel
    ) {
        self.viewModel = viewModel
        self.listViewModel = listViewModel
    }

    // MARK: - Public

    public var body: some View {
        Group {
            switch viewModel.address {
            case .notSet:
                ContentUnavailableViewFactory.makeSignedOutFeature(.wordwrap)
            case let .address(current):
                EntriesListView(
                    address: current,
                    sort: sort,
                    viewModel: listViewModel
                )
            }
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                SelectionToolbarItem(
                    options: EntriesListSort.allCases,
                    selection: $sort,
                    itemLabel: { $0.localizedTitle },
                    style: SortSelectionToolbarItemStyle(),
                    helpText: "Sort entries"
                )
            }

            ToolbarItem(placement: .automatic) {
                ControlGroup {
                    if case let .address(current) = viewModel.address {
                        OpenWordwrapButton(address: current)
                    }

                    NewEntryButton(isDisabled: viewModel.disableAddButton)
                } label: {
                    Label("Wordwrap Actions", systemImage: "square.and.pencil")
                }
            }
        }
        .focusedSceneValue(\.refreshAction, makeRefreshAction())
    }

    // MARK: - Private

    private func makeRefreshAction() -> FeatureRefreshAction? {
        guard !viewModel.isLoading else { return nil }

        return FeatureRefreshAction(viewModel)
    }
}

// MARK: - OpenWordwrapButton

private struct OpenWordwrapButton: View {

    // MARK: - Properties

    let address: SelectedAddress

    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        Button {
            openURL(URL(wordwrapFor: address))
        } label: {
            Label("Open Wordwrap", systemImage: "safari")
        }
        .help("Open Wordwrap")
    }
}

// MARK: - NewEntryButton

private struct NewEntryButton: View {

    // MARK: - Properties

    let isDisabled: Bool

    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            openWindow(id: CreateWordwrapEntryWindow.id)
        } label: {
            Label("New Entry", systemImage: "plus")
        }
        .help("Create new entry")
        .keyboardShortcut("n", modifiers: .command)
        .disabled(isDisabled)
    }
}
