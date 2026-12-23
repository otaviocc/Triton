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
import Route
import SwiftUI

struct CharmodexRow: View {

    // MARK: - Properties

    let charm: CharmItem
    let svg: String?
    let refreshCount: Int
    let viewModel: CharmodexViewModel

    // MARK: - Public

    var body: some View {
        HStack(spacing: 12) {
            CharmArtworkView(svg: svg)
                .frame(width: 56, height: 56)

            CharmodexRowDescription(
                name: charm.name,
                details: charm.formattedDetails
            )

            if let giveRoute = charm.giveRoute {
                SendCharmButton(
                    name: charm.name,
                    route: giveRoute
                )
            }
        }
        .card(.omgBackground)
        .task(id: ArtworkRequest(charmID: charm.id, refreshCount: refreshCount)) {
            await viewModel.fetchArtwork(charmID: charm.id)
        }
    }
}

// MARK: - CharmodexRowDescription

private struct CharmodexRowDescription: View {

    // MARK: - Properties

    let name: String
    let details: AttributedString

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.headline)
                .foregroundStyle(.primary)

            Text(details)
                .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - SendCharmButton

private struct SendCharmButton: View {

    // MARK: - Properties

    let name: String
    let route: GiveCharm

    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            openWindow(id: GiveCharmWindow.id, value: route)
        } label: {
            Text("Send")
                .textCase(.uppercase)
                .font(.subheadline)
        }
        .help("Send this charm")
        .buttonStyle(.borderedProminent)
        .accessibilityLabel("Send \(name)")
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Giveable") {
        CharmodexRow(
            charm: CharmItem(charm: .makeCharm()),
            svg: CharmArtwork.makeSVG(),
            refreshCount: 0,
            viewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .frame(width: 420)
    }

    #Preview("Not Giveable") {
        CharmodexRow(
            charm: CharmItem(charm: .makeCharm(isGiveable: false)),
            svg: CharmArtwork.makeSVG(),
            refreshCount: 0,
            viewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .frame(width: 420)
    }

#endif
