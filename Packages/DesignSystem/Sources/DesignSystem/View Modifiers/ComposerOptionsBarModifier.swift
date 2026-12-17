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

public extension View {

    /// Pins a bar to the bottom edge of a composer, showing toggles as chips and a trailing accessory.
    ///
    /// - Parameters:
    ///   - options: The options, usually toggles, laid out from the leading edge.
    ///   - accessory: Secondary information at the trailing edge, dropped when the bar is too narrow.
    func composerOptionsBar(
        @ViewBuilder options: () -> some View,
        @ViewBuilder accessory: () -> some View
    ) -> some View {
        modifier(
            ComposerOptionsBarModifier(
                options: options(),
                accessory: accessory()
            )
        )
    }

    /// Pins a bar to the bottom edge of a composer, showing toggles as chips.
    func composerOptionsBar(
        @ViewBuilder options: () -> some View
    ) -> some View {
        composerOptionsBar(options: options) { EmptyView() }
    }

    /// Pins a bar to the bottom edge of a composer, showing only a trailing accessory.
    func composerAccessoryBar(
        @ViewBuilder accessory: () -> some View
    ) -> some View {
        composerOptionsBar(options: { EmptyView() }, accessory: accessory)
    }
}

// MARK: - Private

private struct ComposerOptionsBarModifier<Options: View, Accessory: View>: ViewModifier {

    // MARK: - Properties

    let options: Options
    let accessory: Accessory

    // MARK: - Public

    func body(
        content: Content
    ) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ViewThatFits(in: .horizontal) {
                    ComposerOptionsBarContent(
                        options: options,
                        accessory: accessory,
                        showsAccessory: true
                    )
                    ComposerOptionsBarContent(
                        options: options,
                        accessory: accessory,
                        showsAccessory: false
                    )
                }
                .toggleStyle(.chip)
                .padding(.horizontal, ComposerMetrics.margin)
                .padding(.vertical, 8)
                .background(.bar)
                .overlay(alignment: .top) {
                    Divider()
                }
            }
    }
}

// MARK: - ComposerOptionsBarContent

private struct ComposerOptionsBarContent<Options: View, Accessory: View>: View {

    // MARK: - Properties

    let options: Options
    let accessory: Accessory
    let showsAccessory: Bool

    // MARK: - Public

    var body: some View {
        HStack(spacing: 8) {
            options

            Spacer(minLength: 8)

            if showsAccessory {
                accessory
                    .font(.callout)
                    .monospacedDigit()
                    .lineLimit(1)
                    .fixedSize()
                    .foregroundStyle(.secondary)
            }
        }
        .frame(minHeight: 28)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        @Previewable @State var isListed = true

        Color.clear
            .composerOptionsBar {
                Toggle(isOn: $isListed) {
                    Label("Listed", systemImage: isListed ? "eye" : "eye.slash")
                }
                .tint(.omg3)
            } accessory: {
                Text("24 words")
            }
            .frame(width: 400, height: 120)
    }

#endif
