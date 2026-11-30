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

/// A borderless form row for a composer, pairing a secondary label with its field.
public struct ComposerRow<Content: View>: View {

    // MARK: - Properties

    private let title: String
    private let content: Content

    // MARK: - Lifecycle

    /// Creates a row whose label is visual only; the content provides its own accessibility label.
    public init(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.content = content()
    }

    // MARK: - Public

    public var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)

            content
        }
        .padding(.horizontal, ComposerMetrics.margin + ComposerMetrics.textInset.width)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        VStack(spacing: 0) {
            ComposerRow("Name") {
                TextField("Name", text: .constant("omg"))
                    .textFieldStyle(.plain)
            }

            Divider()

            ComposerRow("URL") {
                TextField("URL", text: .constant("https://omg.lol"))
                    .textFieldStyle(.plain)
            }
        }
        .frame(width: 400)
    }

#endif
