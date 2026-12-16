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
import SessionServiceInterface
import SwiftData
import SwiftUI

struct PURLsListView: View {

    // MARK: - Properties

    @Query private var purls: [PURL]

    private let viewModel: PURLsListViewModel

    // MARK: - Lifecycle

    init(
        address: SelectedAddress,
        sort: PURLsListSort,
        viewModel: PURLsListViewModel
    ) {
        self.viewModel = viewModel

        _purls = .init(.make(for: address, sortedBy: sort.sortOption))
    }

    // MARK: - Public

    var body: some View {
        Group {
            if purls.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.purls)
            } else {
                PURLsList(
                    purls: purls,
                    viewModel: viewModel
                )
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            try? await viewModel.fetchPURLs()
        }
    }
}

// MARK: - PURLsList

private struct PURLsList: View {

    // MARK: - Properties

    let purls: [PURL]
    let viewModel: PURLsListViewModel

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(purls) { purl in
                    PURLView(
                        purl: purl,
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
        let repository = PURLsRepositoryMother.makePURLsRepository()

        PURLsListView(
            address: "otaviocc",
            sort: .nameAscending,
            viewModel: PURLsListViewModelMother.makePURLsListViewModel()
        )
        .modelContext(repository.purlsContainer.mainContext)
        .frame(width: 420)
    }

    #Preview("Without Content") {
        let repository = PURLsRepositoryMother.makePURLsRepository(count: 0)

        PURLsListView(
            address: "otaviocc",
            sort: .nameAscending,
            viewModel: PURLsListViewModelMother.makePURLsListViewModel()
        )
        .modelContext(repository.purlsContainer.mainContext)
        .frame(width: 420)
    }

#endif
