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
import SessionServiceInterface
import SwiftUI

/// Main view for the Pastebin feature.
///
/// `PastebinApp` is the root view that displays the list of pastes with sorting
/// capabilities. It provides access to creating new pastes, editing existing ones,
/// and managing paste visibility in the public directory.
public struct PastebinApp: View {

    // MARK: - Properties

    @AppStorage(PastesListSort.key) private var sort: PastesListSort = .titleAscending
    @State private var viewModel: PastebinAppViewModel
    @State private var listViewModel: PastesListViewModel

    // MARK: - Lifecycle

    init(
        viewModel: PastebinAppViewModel,
        listViewModel: PastesListViewModel
    ) {
        self.viewModel = viewModel
        self.listViewModel = listViewModel
    }

    // MARK: - Public

    public var body: some View {
        Group {
            switch viewModel.address {
            case .notSet:
                ContentUnavailableViewFactory.makeSignedOutFeature(.pastebin)
            case let .address(current):
                PastesListView(
                    address: current,
                    sort: sort,
                    viewModel: listViewModel
                )
            }
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                SelectionToolbarItem(
                    options: PastesListSort.allCases,
                    selection: $sort,
                    itemLabel: { $0.localizedTitle },
                    style: SortSelectionToolbarItemStyle(),
                    helpText: "Sort pastes"
                )
            }

            ToolbarItem(placement: .automatic) {
                NewPasteButton(isDisabled: viewModel.disableAddButton)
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

// MARK: - NewPasteButton

private struct NewPasteButton: View {

    // MARK: - Properties

    let isDisabled: Bool

    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            openWindow(id: CreatePasteWindow.id)
        } label: {
            Label("New Paste", systemImage: "plus")
        }
        .help("Create new paste")
        .keyboardShortcut("n", modifiers: .command)
        .disabled(isDisabled)
    }
}
