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

struct GenerateAltTextButton: View {

    // MARK: - Properties

    @AppStorage(PicsSettingsKey.showAltTextButton) private var showAltTextButton = true

    private let isGenerating: Bool
    private let action: () -> Void

    // MARK: - Lifecycle

    init(
        isGenerating: Bool,
        action: @escaping () -> Void
    ) {
        self.isGenerating = isGenerating
        self.action = action
    }

    // MARK: - Public

    var body: some View {
        if showAltTextButton {
            Button(action: action) {
                makeLabelView()
            }
            .labelStyle(.iconOnly)
            .buttonStyle(.borderless)
            .help("Generate alt text on this device")
            .accessibilityValue(isGenerating ? "Generating" : "")
            .padding(8)
        }
    }

    // MARK: - Private

    private func makeLabelView() -> some View {
        Label("Generate Alt Text", systemImage: "sparkles")
            .opacity(isGenerating ? 0 : 1)
            .overlay {
                if isGenerating {
                    ProgressView()
                        .controlSize(.small)
                        .accessibilityHidden(true)
                }
            }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Idle") {
        GenerateAltTextButton(isGenerating: false) {}
    }

    #Preview("Generating") {
        GenerateAltTextButton(isGenerating: true) {}
    }

    #Preview("Disabled") {
        GenerateAltTextButton(isGenerating: false) {}
            .disabled(true)
    }

#endif
