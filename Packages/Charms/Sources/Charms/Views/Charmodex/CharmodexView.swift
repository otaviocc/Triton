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
import SwiftData
import SwiftUI

struct CharmodexView: View {

    // MARK: - Properties

    @Query private var charms: [Charm]

    private let refreshCount: Int
    private let viewModel: CharmodexViewModel

    // MARK: - Lifecycle

    init(
        refreshCount: Int,
        viewModel: CharmodexViewModel
    ) {
        self.refreshCount = refreshCount
        self.viewModel = viewModel

        _charms = .init(.makeDefault())
    }

    // MARK: - Public

    var body: some View {
        Group {
            if charms.isEmpty {
                ContentUnavailableView(
                    "Nothing here yet",
                    systemImage: "gift",
                    description: Text("Every charm will appear here.")
                )
            } else {
                CharmodexContent(
                    charms: charms.map(CharmItem.init),
                    refreshCount: refreshCount,
                    viewModel: viewModel
                )
            }
        }
        .scrollContentBackground(.hidden)
        .task {
            await viewModel.fetchCatalogue()
        }
    }
}

// MARK: - CharmodexContent

private struct CharmodexContent: View {

    // MARK: - Properties

    let charms: [CharmItem]
    let refreshCount: Int
    let viewModel: CharmodexViewModel

    @State private var searchText = ""
    @State private var sections: [CharmsSection] = []

    // MARK: - Public

    var body: some View {
        VStack(spacing: 0) {
            TextField("Search charms", text: $searchText)
                .search(searchTerm: $searchText)
                .padding(8)

            if sections.isEmpty, !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
                    .frame(maxHeight: .infinity)
            } else {
                CharmodexList(
                    sections: sections,
                    refreshCount: refreshCount,
                    viewModel: viewModel
                )
            }
        }
        .onChange(of: charms, initial: true) {
            updateSections()
        }
        .onChange(of: searchText) {
            updateSections()
        }
    }

    // MARK: - Private

    private func updateSections() {
        sections = CharmsSection.makeSections(
            of: charms,
            matching: searchText
        )
    }
}

// MARK: - CharmodexList

private struct CharmodexList: View {

    // MARK: - Properties

    @Query private var artworks: [CharmArtwork]
    @State private var svgs: [String: String] = [:]

    private let sections: [CharmsSection]
    private let refreshCount: Int
    private let viewModel: CharmodexViewModel

    // MARK: - Lifecycle

    init(
        sections: [CharmsSection],
        refreshCount: Int,
        viewModel: CharmodexViewModel
    ) {
        self.sections = sections
        self.refreshCount = refreshCount
        self.viewModel = viewModel

        _artworks = .init(.makeDefault())
    }

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.charms) { charm in
                            CharmodexRow(
                                charm: charm,
                                svg: svgs[charm.id],
                                refreshCount: refreshCount,
                                viewModel: viewModel
                            )
                        }
                    } header: {
                        CharmodexHeader(title: section.title)
                    }
                }
            }
            .padding([.horizontal, .bottom], 8)
        }
        .onChange(of: artworks, initial: true) {
            svgs = artworks.svgByCharmID
        }
    }
}

// MARK: - CharmodexHeader

private struct CharmodexHeader: View {

    // MARK: - Properties

    let title: String

    // MARK: - Public

    var body: some View {
        Text(title)
            .font(.headline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 8)
            .accessibilityAddTraits(.isHeader)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("With Content") {
        let repository = CharmsRepositoryMother.makeCharmsRepository()

        CharmodexView(
            refreshCount: 0,
            viewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(repository.charmsContainer)
        .frame(width: 420, height: 500)
    }

    #Preview("Without Content") {
        let repository = CharmsRepositoryMother.makeCharmsRepository(isEmpty: true)

        CharmodexView(
            refreshCount: 0,
            viewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(repository.charmsContainer)
        .frame(width: 420, height: 500)
    }

#endif
