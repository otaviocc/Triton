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
import WebpagePersistenceService

struct WebpageListView: View {

    // MARK: - Properties

    @Query private var webpages: [Webpage]

    private let viewModel: WebpageListViewModel

    // MARK: - Lifecycle

    init(
        address: SelectedAddress,
        viewModel: WebpageListViewModel
    ) {
        self.viewModel = viewModel

        _webpages = .init(.make(for: address, limit: 3))
    }

    // MARK: - Public

    var body: some View {
        Group {
            if webpages.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.webpage)
            } else {
                WebpagesList(webpages: webpages)
            }
        }
        .task {
            try? await viewModel.fetchWebpages()
        }
    }
}

// MARK: - WebpagesList

private struct WebpagesList: View {

    // MARK: - Properties

    let webpages: [Webpage]

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(webpages) { webpage in
                    WebpageView(
                        webpage: webpage,
                        isCurrent: webpage == webpages.first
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
        let repository = WebpageRepositoryMother.makeWebpageRepository()

        WebpageListView(
            address: "otaviocc",
            viewModel: WebpageListViewModelMother.makeWebpageListViewModel()
        )
        .modelContext(repository.webpageContainer.mainContext)
    }

    #Preview("Without Content") {
        let repository = WebpageRepositoryMother.makeWebpageRepository(count: 0)

        WebpageListView(
            address: "otaviocc",
            viewModel: WebpageListViewModelMother.makeWebpageListViewModel()
        )
        .modelContext(repository.webpageContainer.mainContext)
    }

#endif
