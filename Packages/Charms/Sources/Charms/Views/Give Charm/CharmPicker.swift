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
import SwiftUI

struct CharmPicker: View {

    // MARK: - Properties

    let viewModel: GiveCharmViewModel
    let charmodexViewModel: CharmodexViewModel

    // MARK: - Public

    var body: some View {
        let chosenCharmID = viewModel.charm?.id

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
            SearchableCharmsGrid(
                layout: .picker,
                charms: viewModel.charms,
                refreshCount: 0,
                viewModel: charmodexViewModel
            ) { charm, svg in
                CharmPickerCell(
                    charmID: charm.id,
                    name: charm.name,
                    details: charm.details,
                    svg: svg,
                    isSelected: charm.id == chosenCharmID,
                    viewModel: viewModel
                )
            }
            .padding()
            .background()
        }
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
