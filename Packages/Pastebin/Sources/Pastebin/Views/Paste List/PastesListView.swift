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
import SessionServiceInterface
import SwiftData
import SwiftUI

struct PastesListView: View {

    // MARK: - Properties

    @Query private var pastes: [Paste]

    private let viewModel: PastesListViewModel

    // MARK: - Lifecycle

    init(
        address: SelectedAddress,
        sort: PastesListSort,
        viewModel: PastesListViewModel
    ) {
        self.viewModel = viewModel

        _pastes = .init(.make(for: address, sortedBy: sort.sortOption))
    }

    // MARK: - Public

    var body: some View {
        Group {
            if pastes.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.pastebin)
            } else {
                PastesList(
                    pastes: pastes,
                    viewModel: viewModel
                )
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            try? await viewModel.fetchPastes()
        }
    }
}

// MARK: - PastesList

private struct PastesList: View {

    // MARK: - Properties

    let pastes: [Paste]
    let viewModel: PastesListViewModel

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(pastes) { paste in
                    PasteView(
                        paste: paste,
                        viewModel: viewModel
                    )
                }
            }
            .padding(8)
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("With Content") {
        let repository = PastebinRepositoryMother.makePastebinRepository()

        PastesListView(
            address: "otaviocc",
            sort: .titleAscending,
            viewModel: PastesListViewModelMother.makePastesListViewModel()
        )
        .modelContainer(repository.pastebinContainer)
        .frame(width: 420)
    }

    #Preview("Without Content") {
        let repository = PastebinRepositoryMother.makePastebinRepository(count: 0)

        PastesListView(
            address: "otaviocc",
            sort: .titleAscending,
            viewModel: PastesListViewModelMother.makePastesListViewModel()
        )
        .modelContainer(repository.pastebinContainer)
        .frame(width: 420)
    }

#endif
