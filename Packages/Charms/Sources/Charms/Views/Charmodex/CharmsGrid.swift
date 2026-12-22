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
import SwiftData
import SwiftUI

struct CharmsGrid<Cell: View>: View {

    // MARK: - Properties

    @Query private var artworks: [CharmArtwork]
    @State private var svgs: [String: String] = [:]

    private let layout: CharmsGridLayout
    private let sections: [CharmsSection]
    private let refreshCount: Int
    private let viewModel: CharmodexViewModel
    private let cell: (CharmItem, String?) -> Cell

    // MARK: - Lifecycle

    init(
        layout: CharmsGridLayout,
        sections: [CharmsSection],
        refreshCount: Int,
        viewModel: CharmodexViewModel,
        @ViewBuilder cell: @escaping (_ charm: CharmItem, _ svg: String?) -> Cell
    ) {
        self.layout = layout
        self.sections = sections
        self.refreshCount = refreshCount
        self.viewModel = viewModel
        self.cell = cell

        _artworks = .init(.makeDefault())
    }

    // MARK: - Public

    var body: some View {
        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 96), spacing: 8, alignment: .top)],
                spacing: layout == .picker ? 12 : 8,
                pinnedViews: layout == .picker ? .sectionHeaders : []
            ) {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.charms) { charm in
                            cell(charm, svgs[charm.id])
                                .task(id: ArtworkRequest(charmID: charm.id, refreshCount: refreshCount)) {
                                    await viewModel.fetchArtwork(charmID: charm.id)
                                }
                        }
                    } header: {
                        switch layout {
                        case .page: CharmsGridHeader(title: section.title)
                        case .picker: CharmPickerHeader(title: section.title)
                        }
                    }
                }
            }
            .padding(layout == .picker ? 0 : 8)
        }
        .onChange(of: artworks, initial: true) {
            svgs = artworks.svgByCharmID
        }
    }
}

// MARK: - CharmsGridHeader

private struct CharmsGridHeader: View {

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

// MARK: - CharmPickerHeader

private struct CharmPickerHeader: View {

    // MARK: - Properties

    let title: String

    // MARK: - Public

    var body: some View {
        Text(title)
            .textCase(.uppercase)
            .font(.headline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 2)
            .background()
            .accessibilityAddTraits(.isHeader)
    }
}
