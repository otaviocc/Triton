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

import DesignSystem
import FoundationExtensions
import SwiftUI

struct ProfileView: View {

    // MARK: - Properties

    let address: String

    // MARK: - Public

    var body: some View {
        HStack(alignment: .center) {
            AvatarView(address: address)

            VStack(alignment: .leading) {
                Text("@\(address)")
                    .font(.headline)

                HStack(alignment: .center, spacing: 8) {
                    ProfileLinkButton(
                        title: "Webpage",
                        systemImage: "safari",
                        helpText: "Open webpage in browser",
                        url: URL(webpageFor: address)
                    )

                    ProfileLinkButton(
                        title: "Now Page",
                        systemImage: "clock",
                        helpText: "Open now page in browser",
                        url: URL(nowPageFor: address)
                    )

                    ProfileLinkButton(
                        title: "Weblog",
                        systemImage: "text.below.photo",
                        helpText: "Open weblog in browser",
                        url: URL(weblogFor: address)
                    )
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.accentColor)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - ProfileLinkButton

private struct ProfileLinkButton: View {

    // MARK: - Properties

    let title: LocalizedStringKey
    let systemImage: String
    let helpText: LocalizedStringKey
    let url: URL

    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        Button {
            openURL(url)
        } label: {
            Label(title, systemImage: systemImage)
        }
        .help(helpText)
        .labelStyle(.distanced)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        ProfileView(address: "otaviocc")
            .frame(width: 400)
    }

#endif
