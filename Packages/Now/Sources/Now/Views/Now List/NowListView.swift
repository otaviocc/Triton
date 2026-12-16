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
import NowPersistenceService
import SessionServiceInterface
import SwiftData
import SwiftUI

struct NowListView: View {

    // MARK: - Properties

    @Query private var nowPages: [Now]
    @Environment(\.viewModelFactory) private var viewModelFactory

    // MARK: - Lifecycle

    init(
        address: SelectedAddress
    ) {
        _nowPages = .init(.make(for: address, limit: 3))
    }

    // MARK: - Public

    var body: some View {
        let viewModel = viewModelFactory.makeNowListViewModel()

        Group {
            if nowPages.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.nowPage)
            } else {
                NowPagesList(nowPages: nowPages)
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            try? await viewModel.fetchNowPage()
        }
    }
}

// MARK: - NowPagesList

private struct NowPagesList: View {

    // MARK: - Properties

    let nowPages: [Now]

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(nowPages) { nowPage in
                    NowView(
                        nowPage: nowPage,
                        isCurrent: nowPage == nowPages.first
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
        let repository = NowRepositoryMother.makeNowRepository()
        let environment = NowEnvironmentMother.makeNowEnvironment()

        NowListView(
            address: "otaviocc"
        )
        .environment(\.viewModelFactory, environment.viewModelFactory)
        .modelContainer(repository.nowContainer)
    }

    #Preview("Without Content") {
        let repository = NowRepositoryMother.makeNowRepository(count: 0)
        let environment = NowEnvironmentMother.makeNowEnvironment()

        NowListView(
            address: "otaviocc"
        )
        .environment(\.viewModelFactory, environment.viewModelFactory)
        .modelContainer(repository.nowContainer)
    }

#endif
