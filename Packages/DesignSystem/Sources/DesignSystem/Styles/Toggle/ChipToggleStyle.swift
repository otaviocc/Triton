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

/// A toggle style that renders the toggle as a capsule chip, filled with the tint color when on.
public struct ChipToggleStyle: ToggleStyle {

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    public func makeBody(
        configuration: Configuration
    ) -> some View {
        ChipView(configuration: configuration)
    }
}

public extension ToggleStyle where Self == ChipToggleStyle {

    // MARK: - Public

    static var chip: ChipToggleStyle {
        .init()
    }
}

// MARK: - Private

private struct ChipView: View {

    // MARK: - Properties

    let configuration: ToggleStyleConfiguration

    @State private var isHovered = false
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityDifferentiateWithoutColor) private var differentiateWithoutColor

    // MARK: - Computed Properties

    private var isHighlighted: Bool {
        isHovered && isEnabled
    }

    private var foregroundStyle: AnyShapeStyle {
        configuration.isOn
            ? AnyShapeStyle(.tint)
            : AnyShapeStyle(.secondary)
    }

    private var backgroundStyle: AnyShapeStyle {
        if configuration.isOn {
            AnyShapeStyle(.tint.opacity(isHighlighted ? 0.26 : 0.18))
        } else {
            AnyShapeStyle(.primary.opacity(isHighlighted ? 0.1 : 0.06))
        }
    }

    // MARK: - Public

    var body: some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 4) {
                configuration.label
                    .labelStyle(.titleAndIcon)
                    .symbolVariant(configuration.isOn ? .fill : .none)
                    .symbolEffect(.bounce, value: configuration.isOn)
                    .contentTransition(.symbolEffect(.replace))

                if differentiateWithoutColor, configuration.isOn {
                    Image(systemName: "checkmark")
                        .imageScale(.small)
                }
            }
            .font(.callout.weight(.medium))
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(foregroundStyle)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(backgroundStyle, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.snappy(duration: 0.2), value: configuration.isOn)
        .animation(.easeOut(duration: 0.15), value: isHighlighted)
        .accessibilityRepresentation {
            Toggle(isOn: configuration.$isOn) {
                configuration.label
            }
            .toggleStyle(.switch)
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        @Previewable @State var isMastodonOn = true
        @Previewable @State var isRepliesOn = false

        HStack {
            Toggle(isOn: $isMastodonOn) {
                Label("Mastodon", systemImage: "arrow.triangle.branch")
            }
            .tint(.purple)

            Toggle(isOn: $isRepliesOn) {
                Label("Replies", systemImage: "bubble.left")
            }
        }
        .toggleStyle(.chip)
        .padding()
    }

#endif
