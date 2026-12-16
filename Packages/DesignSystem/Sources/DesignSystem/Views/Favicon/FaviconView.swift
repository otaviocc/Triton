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

/// A view that displays a favicon for a given URL.
///
/// `FaviconView` fetches and displays a website's favicon using Google's favicon service.
/// If the URL is invalid or the favicon cannot be loaded, a fallback link icon is displayed.
public struct FaviconView: View {

    // MARK: - Properties

    private let url: URL?

    // MARK: - Lifecycle

    /// Creates a favicon view for the specified URL.
    ///
    /// - Parameter url: The URL of the website whose favicon should be displayed.
    ///   If `nil`, a fallback icon will be shown.
    public init(
        url: URL?
    ) {
        self.url = url
    }

    // MARK: - Public

    public var body: some View {
        let iconURL = ProcessInfo.isRunningForPreviews
            ? nil
            : url.flatMap(Self.makeIconURL)

        AsyncImage(
            url: iconURL,
            content: { image in
                image
                    .resizable()
                    .scaledToFit()
            },
            placeholder: {
                Image(systemName: "link")
            }
        )
        .roundedFavicon()
        .accessibilityHidden(true)
    }

    // MARK: - Private

    private static func makeIconURL(
        for url: URL
    ) -> URL? {
        var components = URLComponents(string: "https://www.google.com/s2/favicons")

        components?.queryItems = [
            .init(name: "sz", value: "32"),
            .init(name: "domain", value: url.host() ?? url.absoluteString)
        ]

        return components?.url
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Valid URL") {
        FaviconView(url: URL(string: "otavio.cc"))
    }

    #Preview("Invalid URL") {
        FaviconView(url: nil)
    }

#endif
