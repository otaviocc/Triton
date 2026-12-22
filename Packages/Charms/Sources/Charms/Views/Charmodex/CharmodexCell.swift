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

struct CharmodexCell: View {

    // MARK: - Properties

    let charm: CharmItem
    let svg: String?

    @State private var isPopoverPresented = false

    // MARK: - Public

    var body: some View {
        Button {
            isPopoverPresented = true
        } label: {
            CharmTile(
                name: charm.name,
                svg: svg
            )
        }
        .buttonStyle(.plain)
        .popover(
            isPresented: $isPopoverPresented,
            arrowEdge: .bottom
        ) {
            CharmDetails(
                charm: charm,
                svg: svg
            )
        }
    }
}

// MARK: - CharmDetails

private struct CharmDetails: View {

    // MARK: - Properties

    let charm: CharmItem
    let svg: String?

    // MARK: - Public

    var body: some View {
        VStack(spacing: 8) {
            CharmArtworkView(svg: svg)
                .frame(height: 96)

            Text(charm.name)
                .font(.headline)

            Text(charm.details)

            Text(charm.timesGivenDescription)
                .font(.caption)
                .foregroundStyle(.secondary)

            if let giveRoute = charm.giveRoute {
                GiveButton(route: giveRoute)
            }
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(width: 220)
        .padding()
    }
}

// MARK: - GiveButton

private struct GiveButton: View {

    // MARK: - Properties

    let route: GiveCharm

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            dismiss()
            openWindow(id: GiveCharmWindow.id, value: route)
        } label: {
            Label("Give", systemImage: "gift")
        }
        .help("Give this charm")
        .padding(.top, 4)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Cell") {
        CharmodexCell(
            charm: CharmItem(charm: .makeCharm()),
            svg: CharmArtwork.makeSVG()
        )
        .frame(width: 96)
        .padding()
    }

    #Preview("Details") {
        CharmDetails(
            charm: CharmItem(charm: .makeCharm()),
            svg: CharmArtwork.makeSVG()
        )
    }

    #Preview("Not Giveable") {
        CharmDetails(
            charm: CharmItem(charm: .makeCharm(isGiveable: false)),
            svg: CharmArtwork.makeSVG()
        )
    }

#endif
