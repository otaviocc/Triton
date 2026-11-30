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

/// A thin indeterminate bar whose segment bounces between both edges while active.
public struct ActivityBar: View {

    // MARK: - Properties

    @State private var isVisible = false

    private let isActive: Bool

    // MARK: - Lifecycle

    public init(
        isActive: Bool
    ) {
        self.isActive = isActive
    }

    // MARK: - Public

    public var body: some View {
        ZStack {
            if isVisible {
                BouncingSegment()
                    .transition(.opacity)
            }
        }
        .frame(height: 2)
        .animation(.easeOut(duration: 0.2), value: isVisible)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: isActive) {
            guard isActive else {
                isVisible = false
                return
            }

            // Requests that finish quickly should not flash the bar.
            try? await Task.sleep(for: .milliseconds(250))

            if !Task.isCancelled {
                isVisible = true
            }
        }
    }
}

// MARK: - Private

private struct BouncingSegment: View {

    // MARK: - Properties

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isAtTrailingEdge = false

    // MARK: - Public

    var body: some View {
        GeometryReader { proxy in
            let width = reduceMotion ? proxy.size.width : proxy.size.width / 4

            Capsule()
                .fill(.tint)
                .frame(width: width)
                .offset(x: isAtTrailingEdge ? proxy.size.width - width : 0)
        }
        .onAppear {
            guard !reduceMotion else { return }

            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                isAtTrailingEdge = true
            }
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Active") {
        ActivityBar(isActive: true)
            .frame(width: 320)
            .padding()
    }

    #Preview("Idle") {
        ActivityBar(isActive: false)
            .frame(width: 320)
            .padding()
    }

#endif
