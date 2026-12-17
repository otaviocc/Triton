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
import SessionServiceInterface
import SwiftData
import SwiftUI
import WeblogPersistenceService

struct WeblogEntriesListView: View {

    // MARK: - Properties

    @Query private var entries: [WeblogEntry]

    private let viewModel: WeblogEntriesListViewModel

    // MARK: - Lifecycle

    init(
        address: SelectedAddress,
        sort: WeblogEntriesListSort,
        viewModel: WeblogEntriesListViewModel
    ) {
        self.viewModel = viewModel

        _entries = .init(.make(for: address, sortedBy: sort.sortOption))
    }

    // MARK: - Public

    var body: some View {
        Group {
            if entries.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.weblog)
            } else {
                WeblogEntriesList(
                    entries: entries,
                    viewModel: viewModel
                )
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            try? await viewModel.fetchWeblogEntries()
        }
    }
}

// MARK: - WeblogEntriesList

private struct WeblogEntriesList: View {

    // MARK: - Properties

    let entries: [WeblogEntry]
    let viewModel: WeblogEntriesListViewModel

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(entries) { entry in
                    WeblogEntryView(
                        entry: entry,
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

    #Preview("With Content (Date Descending)") {
        let repository = WeblogRepositoryMother.makeWeblogRepository()

        WeblogEntriesListView(
            address: "otaviocc",
            sort: .publishedDateDescending,
            viewModel: WeblogEntriesListViewModelMother.makeWeblogEntriesListViewModel()
        )
        .modelContext(repository.entriesContainer.mainContext)
    }

    #Preview("With Content (Date Ascending)") {
        let repository = WeblogRepositoryMother.makeWeblogRepository()

        WeblogEntriesListView(
            address: "otaviocc",
            sort: .publishedDateAscending,
            viewModel: WeblogEntriesListViewModelMother.makeWeblogEntriesListViewModel()
        )
        .modelContext(repository.entriesContainer.mainContext)
    }

    #Preview("Without Content") {
        let repository = WeblogRepositoryMother.makeWeblogRepository(count: 0)

        WeblogEntriesListView(
            address: "otaviocc",
            sort: .publishedDateAscending,
            viewModel: WeblogEntriesListViewModelMother.makeWeblogEntriesListViewModel()
        )
        .modelContext(repository.entriesContainer.mainContext)
    }

#endif
