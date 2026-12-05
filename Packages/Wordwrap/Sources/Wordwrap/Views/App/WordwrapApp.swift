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
    @Environment(\.viewModelFactory) private var viewModelFactory
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openURL) private var openURL
    @State private var showComposer = false

    // MARK: - Lifecycle

    init(
        viewModel: WordwrapAppViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    public var body: some View {
        makeEntriesView()
            .toolbar {
                makeToolbarContent()
            }
            .focusedSceneValue(\.refreshAction, makeRefreshAction())
        #if os(iOS)
            .sheet(isPresented: $showComposer) {
                NavigationStack {
                    CreateEntryView(
                        viewModel: viewModelFactory.makeCreateEntryViewModel()
                    )
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") {
                                showComposer = false
                            }
                        }
                    }
                }
            }
        #endif
    }

    // MARK: - Private

    @ViewBuilder
    private func makeEntriesView() -> some View {
        switch viewModel.address {
        case .notSet:
            ContentUnavailableViewFactory.makeSignedOutFeature(.wordwrap)
        case let .address(current):
            makeEntriesListView(address: current)
        }
    }

    private func makeEntriesListView(
        address: SelectedAddress
    ) -> some View {
        EntriesListView(
            viewModel: viewModelFactory
                .makeEntriesListViewModel(
                    address: address,
                    sort: sort
                )
        )
        .id(sort)
    }

    private func makeRefreshAction() -> FeatureRefreshAction? {
        guard !viewModel.isLoading else { return nil }

        return FeatureRefreshAction { viewModel.fetchEntries() }
    }

    @ToolbarContentBuilder
    private func makeToolbarContent() -> some ToolbarContent {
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
                makeWordwrapToolbarItem()
                makeCreateNewEntryToolbarItem()
            } label: {
                Label("Wordwrap Actions", systemImage: "square.and.pencil")
            }
        }
    }

    @ViewBuilder
    private func makeWordwrapToolbarItem() -> some View {
        if case let .address(current) = viewModel.address {
            let wordwrapURL = URL(wordwrapFor: current)

            Button {
                openURL(wordwrapURL)
            } label: {
                Label("Open Wordwrap", systemImage: "safari")
            }
            .help("Open Wordwrap")
        }
    }

    private func makeCreateNewEntryToolbarItem() -> some View {
        Button {
            #if os(iOS)
                showComposer = true
            #else
                openWindow(id: CreateWordwrapEntryWindow.id)
            #endif
        } label: {
            Label("New Entry", systemImage: "plus")
        }
        .help("Create new entry")
        .keyboardShortcut("n", modifiers: .command)
        .disabled(viewModel.disableAddButton)
    }
}
