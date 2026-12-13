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
    @Environment(\.viewModelFactory) private var viewModelFactory

    // MARK: - Lifecycle

    init(
        address: SelectedAddress,
        sort: EntriesListSort
    ) {
        _entries = .init(.make(for: address, sortedBy: sort.sortOption))
    }

    // MARK: - Public

    var body: some View {
        let viewModel = viewModelFactory.makeEntriesListViewModel()

        Group {
            if entries.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.wordwrap)
            } else {
                makeListView(viewModel: viewModel)
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            try? await viewModel.fetchEntries()
        }
    }

    // MARK: - Private

    private func makeListView(
        viewModel: EntriesListViewModel
    ) -> some View {
        let dayStarts = viewModel.startsNewDay(
            for: entries.map(\.created)
        )

        return ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(Array(entries.enumerated()), id: \.element.id) { index, entry in
                    EntryContainer(
                        entry: entry,
                        showsDate: dayStarts[index]
                    )
                }
            }
            .padding(8)
        }
    }
}

// MARK: - Private

private struct EntryContainer: View {

    // MARK: - Properties

    let entry: WordwrapEntry
    let showsDate: Bool
    @Environment(\.viewModelFactory) private var viewModelFactory

    // MARK: - Public

    var body: some View {
        let viewModel = viewModelFactory.makeEntryViewModel(
            entry: entry
        )

        EntryView(
            viewModel: viewModel,
            showsDate: showsDate
        )
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("With Content") {
        let repository = WordwrapRepositoryMother.makeWordwrapRepository()
        let environment = WordwrapEnvironmentMother.makeWordwrapEnvironment()

        EntriesListView(
            address: "otaviocc",
            sort: .createdNewest
        )
        .environment(\.viewModelFactory, environment.viewModelFactory)
        .modelContainer(repository.wordwrapContainer)
        .frame(width: 420)
    }

    #Preview("Without Content") {
        let repository = WordwrapRepositoryMother.makeWordwrapRepository(count: 0)
        let environment = WordwrapEnvironmentMother.makeWordwrapEnvironment()

        EntriesListView(
            address: "otaviocc",
            sort: .createdNewest
        )
        .environment(\.viewModelFactory, environment.viewModelFactory)
        .modelContainer(repository.wordwrapContainer)
        .frame(width: 420)
    }

#endif
