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

/// A borderless text editor that fills its container, with an optional prompt shown while empty.
public struct ComposerTextEditor: View {

    // MARK: - Properties

    private let title: String
    private let prompt: String?
    private var text: Binding<String>

    // MARK: - Lifecycle

    /// Creates a borderless editor.
    ///
    /// - Parameters:
    ///   - title: The accessibility label of the editor.
    ///   - text: A binding to the text being edited.
    ///   - prompt: The text displayed while the editor is empty.
    public init(
        _ title: String,
        text: Binding<String>,
        prompt: String? = nil
    ) {
        self.title = title
        self.text = text
        self.prompt = prompt
    }

    // MARK: - Public

    public var body: some View {
        TextEditor(text: text)
            .scrollContentBackground(.hidden)
            .accessibilityLabel(title)
            .safeAreaPadding([.horizontal, .bottom], ComposerMetrics.margin)
            .padding(.top, ComposerMetrics.margin)
            .overlay(alignment: .topLeading) {
                if let prompt, text.wrappedValue.isEmpty {
                    ComposerPrompt(prompt: prompt)
                }
            }
    }
}

// MARK: - ComposerPrompt

private struct ComposerPrompt: View {

    // MARK: - Properties

    let prompt: String

    // MARK: - Public

    var body: some View {
        Text(prompt)
            .foregroundStyle(.tertiary)
            .padding(.leading, ComposerMetrics.margin + ComposerMetrics.textInset.width)
            .padding(.top, ComposerMetrics.margin + ComposerMetrics.textInset.height)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Without Content") {
        ComposerTextEditor(
            "Entry text",
            text: .constant(""),
            prompt: "What's on your mind?"
        )
        .frame(width: 400, height: 160)
    }

    #Preview("With Content") {
        ComposerTextEditor(
            "Entry text",
            text: .constant("A few words, wrapped.")
        )
        .frame(width: 400, height: 160)
    }

#endif
