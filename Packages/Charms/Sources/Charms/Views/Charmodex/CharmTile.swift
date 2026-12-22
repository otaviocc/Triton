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

struct CharmTile: View {

    // MARK: - Properties

    let name: String
    let svg: String?

    @ScaledMetric(relativeTo: .caption) private var nameHeight = 40

    // MARK: - Public

    var body: some View {
        VStack(spacing: 8) {
            CharmArtworkView(svg: svg)
                .frame(height: 56)

            Text(name)
                .font(.caption)
                .multilineTextAlignment(.center)
                .lineLimit(3)
                .minimumScaleFactor(0.8)
                .frame(height: nameHeight, alignment: .top)
        }
        .frame(maxWidth: .infinity)
        .padding(8)
        .background(
            .omgBackground,
            in: RoundedRectangle(cornerRadius: 8)
        )
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        HStack {
            CharmTile(name: "The Coffee Charm", svg: CharmArtwork.makeSVG())
            CharmTile(name: "The Tea Charm", svg: nil)
        }
        .frame(width: 240)
        .padding()
    }

#endif
