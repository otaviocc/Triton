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

import CharmsPersistenceService
import DesignSystem
import SessionServiceInterface
import SwiftData
import SwiftUI

struct GivenCharmsListView: View {

    // MARK: - Properties

    @Query private var charms: [GivenCharm]

    private let direction: CharmDirection
    private let refreshCount: Int
    private let viewModel: GivenCharmsListViewModel

    // MARK: - Lifecycle

    init(
        address: SelectedAddress,
        direction: CharmDirection,
        refreshCount: Int,
        viewModel: GivenCharmsListViewModel
    ) {
        self.direction = direction
        self.refreshCount = refreshCount
        self.viewModel = viewModel

        _charms = .init(.make(for: address, direction: direction))
    }

    // MARK: - Public

    var body: some View {
        Group {
            if charms.isEmpty {
                GivenCharmsEmptyView(direction: direction)
            } else {
                GivenCharmsList(
                    charms: charms,
                    refreshCount: refreshCount,
                    viewModel: viewModel
                )
            }
        }
        .scrollContentBackground(.hidden)
    }
}

// MARK: - GivenCharmsEmptyView

private struct GivenCharmsEmptyView: View {

    // MARK: - Properties

    let direction: CharmDirection

    // MARK: - Public

    var body: some View {
        switch direction {
        case .received:
            ContentUnavailableViewFactory.makeEmptyFeature(.charms)
        case .sent:
            ContentUnavailableView(
                "Nothing here yet",
                systemImage: "gift",
                description: Text("Charms you give will appear here.")
            )
        }
    }
}

// MARK: - GivenCharmsList

private struct GivenCharmsList: View {

    // MARK: - Properties

    @Query private var artworks: [CharmArtwork]
    @State private var svgs: [String: String] = [:]

    private let charms: [GivenCharm]
    private let refreshCount: Int
    private let viewModel: GivenCharmsListViewModel

    // MARK: - Lifecycle

    init(
        charms: [GivenCharm],
        refreshCount: Int,
        viewModel: GivenCharmsListViewModel
    ) {
        self.charms = charms
        self.refreshCount = refreshCount
        self.viewModel = viewModel

        _artworks = .init(.makeDefault())
    }

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(charms) { charm in
                    GivenCharmView(
                        charm: charm,
                        svg: svgs[charm.charmID],
                        refreshCount: refreshCount,
                        viewModel: viewModel
                    )
                }
            }
            .padding(8)
        }
        .onChange(of: artworks, initial: true) {
            svgs = artworks.svgByCharmID
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Received") {
        let repository = CharmsRepositoryMother.makeCharmsRepository()

        GivenCharmsListView(
            address: "otaviocc",
            direction: .received,
            refreshCount: 0,
            viewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel()
        )
        .modelContainer(repository.charmsContainer)
        .frame(width: 420)
    }

    #Preview("Sent") {
        let repository = CharmsRepositoryMother.makeCharmsRepository()

        GivenCharmsListView(
            address: "otaviocc",
            direction: .sent,
            refreshCount: 0,
            viewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel()
        )
        .modelContainer(repository.charmsContainer)
        .frame(width: 420)
    }

    #Preview("Without Received") {
        let repository = CharmsRepositoryMother.makeCharmsRepository(isEmpty: true)

        GivenCharmsListView(
            address: "otaviocc",
            direction: .received,
            refreshCount: 0,
            viewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel()
        )
        .modelContainer(repository.charmsContainer)
        .frame(width: 420)
    }

    #Preview("Without Sent") {
        let repository = CharmsRepositoryMother.makeCharmsRepository(isEmpty: true)

        GivenCharmsListView(
            address: "otaviocc",
            direction: .sent,
            refreshCount: 0,
            viewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel()
        )
        .modelContainer(repository.charmsContainer)
        .frame(width: 420)
    }

#endif
