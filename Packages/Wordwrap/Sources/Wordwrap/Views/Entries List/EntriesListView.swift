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
import WordwrapPersistenceService

struct EntriesListView: View {

    // MARK: - Properties

    @Query private var entries: [WordwrapEntry]

    private let viewModel: EntriesListViewModel

    // MARK: - Lifecycle

    init(
        address: SelectedAddress,
        sort: EntriesListSort,
        viewModel: EntriesListViewModel
    ) {
        self.viewModel = viewModel

        _entries = .init(.make(for: address, sortedBy: sort.sortOption))
    }

    // MARK: - Public

    var body: some View {
        Group {
            if entries.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.wordwrap)
            } else {
                EntriesList(
                    entries: entries,
                    viewModel: viewModel
                )
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            try? await viewModel.fetchEntries()
        }
    }
}

// MARK: - EntriesList

private struct EntriesList: View {

    // MARK: - Properties

    let entries: [WordwrapEntry]
    let viewModel: EntriesListViewModel

    @State private var stats = EntriesStats(timestamps: [])

    // MARK: - Public

    var body: some View {
        let dayStarts = viewModel.startsNewDay(
            for: entries.map(\.created)
        )

        ScrollView {
            LazyVStack(spacing: 8) {
                EntriesStatsHeader(stats: stats)

                ForEach(Array(zip(entries, dayStarts)), id: \.0.id) { entry, showsDate in
                    EntryView(
                        entry: entry,
                        showsDate: showsDate,
                        viewModel: viewModel
                    )
                }
            }
            .padding(8)
        }
        .onChange(of: entries, initial: true) {
            stats = EntriesStats(timestamps: entries.map(\.created))
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("With Content") {
        let repository = WordwrapRepositoryMother.makeWordwrapRepository()

        EntriesListView(
            address: "otaviocc",
            sort: .createdNewest,
            viewModel: EntriesListViewModelMother.makeEntriesListViewModel()
        )
        .modelContainer(repository.wordwrapContainer)
        .frame(width: 420)
    }

    #Preview("Without Content") {
        let repository = WordwrapRepositoryMother.makeWordwrapRepository(count: 0)

        EntriesListView(
            address: "otaviocc",
            sort: .createdNewest,
            viewModel: EntriesListViewModelMother.makeEntriesListViewModel()
        )
        .modelContainer(repository.wordwrapContainer)
        .frame(width: 420)
    }

#endif
