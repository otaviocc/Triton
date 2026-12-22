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
import SwiftUI

struct SearchableCharmsGrid<Cell: View>: View {

    // MARK: - Properties

    @State private var searchText = ""
    @State private var sections: [CharmsSection] = []

    private let layout: CharmsGridLayout
    private let charms: [CharmItem]
    private let refreshCount: Int
    private let viewModel: CharmodexViewModel
    private let cell: (CharmItem, String?) -> Cell

    // MARK: - Lifecycle

    init(
        layout: CharmsGridLayout = .page,
        charms: [CharmItem],
        refreshCount: Int,
        viewModel: CharmodexViewModel,
        @ViewBuilder cell: @escaping (_ charm: CharmItem, _ svg: String?) -> Cell
    ) {
        self.layout = layout
        self.charms = charms
        self.refreshCount = refreshCount
        self.viewModel = viewModel
        self.cell = cell
    }

    // MARK: - Public

    var body: some View {
        VStack(spacing: layout == .picker ? 12 : 0) {
            if layout == .page {
                CharmsSearchField(searchText: $searchText)
                    .padding(.horizontal, 8)
            }

            if sections.isEmpty, !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
                    .frame(maxHeight: .infinity)
            } else {
                CharmsGrid(
                    layout: layout,
                    sections: sections,
                    refreshCount: refreshCount,
                    viewModel: viewModel,
                    cell: cell
                )
            }

            if layout == .picker {
                CharmsSearchField(searchText: $searchText)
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

// MARK: - CharmsSearchField

private struct CharmsSearchField: View {

    // MARK: - Properties

    @Binding var searchText: String

    // MARK: - Public

    var body: some View {
        TextField("Search charms", text: $searchText)
            .search(searchTerm: $searchText)
    }
}
