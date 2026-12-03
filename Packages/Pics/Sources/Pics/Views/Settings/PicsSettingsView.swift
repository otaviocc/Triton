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

struct PicsSettingsView: View {

    // MARK: - Properties

    @AppStorage(PicsSettingsKey.showAltTextButton) private var showAltTextButton = true

    // MARK: - Computed Properties

    private var isAltTextGenerationSupported: Bool {
        if #available(macOS 27.0, iOS 27.0, *) {
            true
        } else {
            false
        }
    }

    private var showAltTextButtonBinding: Binding<Bool> {
        isAltTextGenerationSupported ? $showAltTextButton : .constant(false)
    }

    // MARK: - Public

    var body: some View {
        Form {
            makeAltTextSection()
        }
        .formStyle(.grouped)
    }

    // MARK: - Private

    private func makeAltTextSection() -> some View {
        Section {
            Toggle("Show the generate alt text button", isOn: showAltTextButtonBinding)
                .help("Show or hide the button that writes alt text for a picture you're uploading")
                .disabled(!isAltTextGenerationSupported)
        } header: {
            Text("Alt Text")
        } footer: {
            Text(
                """
                The alt text is written on this Mac and the picture never leaves it. \
                It needs macOS 27 or later on a Mac that supports Apple Intelligence.
                """
            )
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        PicsSettingsView()
            .frame(width: 480)
    }

#endif
