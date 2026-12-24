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

struct GiveCharmSidebar: View {

    // MARK: - Properties

    let viewModel: GiveCharmViewModel
    let charmodexViewModel: CharmodexViewModel

    // MARK: - Public

    var body: some View {
        let hasCharm = viewModel.charm != nil

        VStack(spacing: 12) {
            if let charm = viewModel.charm {
                ChosenCharmArtwork(
                    charmID: charm.id,
                    viewModel: charmodexViewModel
                )

                ChosenCharmDescription(
                    name: charm.name,
                    details: charm.details
                )
            } else {
                MissingCharmPrompt()
            }

            ChooseCharmButton(
                hasCharm: hasCharm,
                viewModel: viewModel,
                charmodexViewModel: charmodexViewModel
            )
        }
        .padding(.vertical, hasCharm ? 0 : 16)
        .frame(
            maxWidth: .infinity,
            minHeight: 252,
            maxHeight: .infinity,
            alignment: hasCharm ? .top : .center
        )
        .background {
            if !hasCharm {
                MissingCharmBackground()
            }
        }
    }
}

// MARK: - MissingCharmPrompt

private struct MissingCharmPrompt: View {

    // MARK: - Public

    var body: some View {
        Image(systemName: "gift")
            .font(.system(size: 48))
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)

        Text("Pick the charm you want to give")
            .multilineTextAlignment(.center)
            .padding(.horizontal)
    }
}

// MARK: - MissingCharmBackground

private struct MissingCharmBackground: View {

    // MARK: - Public

    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(.secondary.opacity(0.05))
            .stroke(.secondary, style: StrokeStyle(lineWidth: 1, dash: [6, 4]))
            .opacity(0.3)
    }
}

// MARK: - ChosenCharmArtwork

private struct ChosenCharmArtwork: View {

    // MARK: - Properties

    @Query private var artworks: [CharmArtwork]

    private let charmID: String
    private let viewModel: CharmodexViewModel

    // MARK: - Lifecycle

    init(
        charmID: String,
        viewModel: CharmodexViewModel
    ) {
        self.charmID = charmID
        self.viewModel = viewModel

        _artworks = .init(.make(for: charmID))
    }

    // MARK: - Public

    var body: some View {
        CharmArtworkView(svg: artworks.first?.svg)
            .frame(height: 120)
            .task(id: charmID) {
                await viewModel.fetchArtwork(charmID: charmID)
            }
    }
}

// MARK: - ChosenCharmDescription

private struct ChosenCharmDescription: View {

    // MARK: - Properties

    let name: String
    let details: String

    // MARK: - Public

    var body: some View {
        VStack(spacing: 4) {
            Text(name)
                .font(.headline)

            Text(details)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - ChooseCharmButton

private struct ChooseCharmButton: View {

    // MARK: - Properties

    let hasCharm: Bool
    let viewModel: GiveCharmViewModel
    let charmodexViewModel: CharmodexViewModel

    @State private var isPopoverPresented = false

    // MARK: - Public

    var body: some View {
        HStack {
            if hasCharm {
                Button("Change…") {
                    isPopoverPresented = true
                }
                .buttonStyle(.bordered)
            } else {
                Button("Choose a Charm…") {
                    isPopoverPresented = true
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .help("Choose the charm to give")
        .popover(
            isPresented: $isPopoverPresented,
            arrowEdge: .bottom
        ) {
            CharmPicker(
                viewModel: viewModel,
                charmodexViewModel: charmodexViewModel
            )
            .frame(width: 380, height: 420)
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Without Charm") {
        GiveCharmSidebar(
            viewModel: GiveCharmViewModelMother.makeGiveCharmViewModel(),
            charmodexViewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(CharmsRepositoryMother.makeCharmsRepository().charmsContainer)
        .frame(width: 180)
        .padding()
    }

    #Preview("With Charm") {
        let viewModel = GiveCharmViewModelMother.makeGiveCharmViewModel(charmID: "coffee")

        GiveCharmSidebar(
            viewModel: viewModel,
            charmodexViewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(CharmsRepositoryMother.makeCharmsRepository().charmsContainer)
        .frame(width: 180)
        .padding()
        .onAppear {
            viewModel.updateCatalogue([CharmItem(charm: .makeCharm())])
        }
    }

#endif
