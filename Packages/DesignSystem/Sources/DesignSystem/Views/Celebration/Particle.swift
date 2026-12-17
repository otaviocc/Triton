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

import SwiftUI

struct Particle: Identifiable {

    // MARK: - Properties

    let id: Int
    let symbol: String
    let color: Color
    let startOffset: CGSize
    let velocity: CGSize
    let rotation: Double

    // MARK: - Public

    static func makeParticles(
        count: Int
    ) -> [Particle] {
        let symbols = ["heart.fill", "star.fill", "sparkles", "party.popper.fill"]
        let colors: [Color] = [.red, .pink, .orange, .yellow, .purple]

        return (0..<count).map { id in
            Particle(
                id: id,
                symbol: symbols.randomElement() ?? "heart.fill",
                color: colors.randomElement() ?? .red,
                startOffset: CGSize(
                    width: .random(in: -50...50),
                    height: .random(in: -30...30)
                ),
                velocity: CGSize(
                    width: .random(in: -150...150),
                    height: .random(in: -200...(-50))
                ),
                rotation: .random(in: -360...360)
            )
        }
    }
}
