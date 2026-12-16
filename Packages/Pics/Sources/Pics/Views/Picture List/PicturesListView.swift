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
import PicsPersistenceService
import SessionServiceInterface
import SwiftData
import SwiftUI

struct PicturesListView: View {

    // MARK: - Properties

    @Query private var pictures: [SomePicture]

    private let viewModel: PicturesListViewModel

    // MARK: - Lifecycle

    init(
        address: SelectedAddress,
        viewModel: PicturesListViewModel
    ) {
        self.viewModel = viewModel

        _pictures = .init(.make(for: address))
    }

    // MARK: - Public

    var body: some View {
        Group {
            if pictures.isEmpty {
                ContentUnavailableViewFactory.makeEmptyFeature(.somePics)
            } else {
                PicturesGrid(
                    pictures: pictures,
                    viewModel: viewModel
                )
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            try? await viewModel.fetchPictures()
        }
    }
}

// MARK: - PicturesGrid

private struct PicturesGrid: View {

    // MARK: - Properties

    let pictures: [SomePicture]
    let viewModel: PicturesListViewModel

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 200))
            ]) {
                ForEach(pictures) { picture in
                    PictureView(
                        picture: picture,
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
        let repository = PicsRepositoryMother.makePicsRepository()

        PicturesListView(
            address: "otaviocc",
            viewModel: PicturesListViewModelMother.makePicturesListViewModel()
        )
        .frame(width: 500, height: 500)
        .modelContext(repository.picturesContainer.mainContext)
    }

    #Preview("Without Content") {
        let repository = PicsRepositoryMother.makePicsRepository(count: 0)

        PicturesListView(
            address: "otaviocc",
            viewModel: PicturesListViewModelMother.makePicturesListViewModel()
        )
        .frame(width: 500, height: 500)
        .modelContext(repository.picturesContainer.mainContext)
    }

#endif
