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

struct CharmPicker: View {

    // MARK: - Properties

    let viewModel: GiveCharmViewModel
    let charmodexViewModel: CharmodexViewModel

    // MARK: - Public

    var body: some View {
        if viewModel.charms.isEmpty {
            ContentUnavailableView(
                "Nothing here yet",
                systemImage: "gift",
                description: Text("Every charm you can give will appear here.")
            )
            .onAppear {
                viewModel.fetchMissingCatalogue()
            }
        } else {
            CharmPickerContent(
                charms: viewModel.charms,
                viewModel: viewModel,
                charmodexViewModel: charmodexViewModel
            )
            .padding()
            .background()
        }
    }
}

// MARK: - CharmPickerContent

private struct CharmPickerContent: View {

    // MARK: - Properties

    let charms: [CharmItem]
    let viewModel: GiveCharmViewModel
    let charmodexViewModel: CharmodexViewModel

    @State private var searchText = ""
    @State private var sections: [CharmsSection] = []

    // MARK: - Public

    var body: some View {
        VStack(spacing: 12) {
            if sections.isEmpty, !searchText.isEmpty {
                ContentUnavailableView.search(text: searchText)
                    .frame(maxHeight: .infinity)
            } else {
                CharmPickerGrid(
                    sections: sections,
                    viewModel: viewModel,
                    charmodexViewModel: charmodexViewModel
                )
            }

            TextField("Search charms", text: $searchText)
                .search(searchTerm: $searchText)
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

// MARK: - CharmPickerGrid

private struct CharmPickerGrid: View {

    // MARK: - Properties

    @Query private var artworks: [CharmArtwork]
    @State private var svgs: [String: String] = [:]

    private let sections: [CharmsSection]
    private let viewModel: GiveCharmViewModel
    private let charmodexViewModel: CharmodexViewModel

    // MARK: - Lifecycle

    init(
        sections: [CharmsSection],
        viewModel: GiveCharmViewModel,
        charmodexViewModel: CharmodexViewModel
    ) {
        self.sections = sections
        self.viewModel = viewModel
        self.charmodexViewModel = charmodexViewModel

        _artworks = .init(.makeDefault())
    }

    // MARK: - Public

    var body: some View {
        let chosenCharmID = viewModel.charm?.id

        ScrollView {
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 96), spacing: 8, alignment: .top)],
                spacing: 12,
                pinnedViews: .sectionHeaders
            ) {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.charms) { charm in
                            CharmPickerCell(
                                charmID: charm.id,
                                name: charm.name,
                                details: charm.details,
                                svg: svgs[charm.id],
                                isSelected: charm.id == chosenCharmID,
                                viewModel: viewModel
                            )
                            .task(id: charm.id) {
                                await charmodexViewModel.fetchArtwork(charmID: charm.id)
                            }
                        }
                    } header: {
                        CharmPickerHeader(title: section.title)
                    }
                }
            }
        }
        .onChange(of: artworks, initial: true) {
            svgs = artworks.svgByCharmID
        }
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

// MARK: - CharmPickerCell

private struct CharmPickerCell: View {

    // MARK: - Properties

    let charmID: String
    let name: String
    let details: String
    let svg: String?
    let isSelected: Bool
    let viewModel: GiveCharmViewModel

    @Environment(\.dismiss) private var dismiss

    // MARK: - Public

    var body: some View {
        Button {
            viewModel.chooseCharm(id: charmID)
            dismiss()
        } label: {
            CharmPickerLabel(
                name: name,
                svg: svg
            )
        }
        .buttonStyle(.plain)
        .help(details)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - CharmPickerLabel

private struct CharmPickerLabel: View {

    // MARK: - Properties

    let name: String
    let svg: String?

    // MARK: - Public

    var body: some View {
        VStack(spacing: 6) {
            CharmArtworkView(svg: svg)
                .frame(height: 56)

            Text(name)
                .font(.caption)
                .multilineTextAlignment(.center)
                .lineLimit(2, reservesSpace: true)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .contentShape(.rect)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        let viewModel = GiveCharmViewModelMother.makeGiveCharmViewModel()

        CharmPicker(
            viewModel: viewModel,
            charmodexViewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(CharmsRepositoryMother.makeCharmsRepository().charmsContainer)
        .frame(width: 380, height: 420)
        .onAppear {
            viewModel.updateCatalogue([CharmItem(charm: .makeCharm())])
        }
    }

#endif
