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

import StatusPersistenceService
import StatusRepository
import SwiftData
import SwiftUI

struct StatusListView: View {

    // MARK: - Properties

    @Query private var statuses: [Status]
    @Query private var mutedAddresses: [MutedAddress]
    @Query private var mutedKeywords: [MutedKeyword]
    @State private var visibleStatuses: [Status] = []

    private let viewModel: StatusListViewModel

    // MARK: - Lifecycle

    init(
        filter: StatusListFilter,
        viewModel: StatusListViewModel
    ) {
        self.viewModel = viewModel

        _statuses = .init(.makeFiltered(by: filter.dateFilter))
    }

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(visibleStatuses) { status in
                    StatusView(
                        status: status,
                        viewModel: viewModel
                    )
                }
            }
            .padding(8)
        }
        .onChange(of: statuses, initial: true) {
            updateVisibleStatuses()
        }
        .onChange(of: mutedAddresses) {
            updateVisibleStatuses()
        }
        .onChange(of: mutedKeywords) {
            updateVisibleStatuses()
        }
    }

    // MARK: - Private

    private func updateVisibleStatuses() {
        let addressSet = Set(mutedAddresses.map(\.address))
        let keywords = mutedKeywords.map(\.keyword)

        visibleStatuses = statuses.filter {
            !$0.shouldFilter(
                mutedAddresses: addressSet,
                mutedKeywords: keywords
            )
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        let repository = StatusRepositoryMother.makeStatusRepository()

        StatusListView(
            filter: .all,
            viewModel: StatusListViewModelMother.makeStatusListViewModel()
        )
        .modelContainer(repository.statusesContainer)
        .frame(width: 360)
    }

#endif
