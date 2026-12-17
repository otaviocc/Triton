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

struct ParticleView: View {

    // MARK: - Properties

    let particle: Particle
    let center: CGPoint

    @State private var offset: CGSize = .zero
    @State private var opacity = 1.0
    @State private var scale: CGFloat = 0.1
    @State private var rotation: Double = 0

    // MARK: - Public

    var body: some View {
        Image(systemName: particle.symbol)
            .font(.system(size: 24))
            .foregroundStyle(particle.color)
            .scaleEffect(scale)
            .rotationEffect(.degrees(rotation))
            .opacity(opacity)
            .offset(offset)
            .position(
                x: center.x + particle.startOffset.width,
                y: center.y + particle.startOffset.height
            )
            .onAppear {
                withAnimation(.easeOut(duration: 2.0)) {
                    offset = particle.velocity
                    opacity = 0.0
                    scale = 1.5
                    rotation = particle.rotation
                }
            }
    }
}
