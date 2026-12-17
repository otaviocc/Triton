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
import Route
import SessionServiceInterface
import SwiftUI

/// Main view for the Webpage feature.
///
/// `WebpageApp` is the root view that displays the user's personal webpage content.
/// It provides access to viewing the current webpage and editing the HTML content,
/// allowing users to create and maintain their custom web presence.
struct WebpageApp: View {

    // MARK: - Properties

    @State private var viewModel: WebpageAppViewModel
    @State private var listViewModel: WebpageListViewModel

    // MARK: - Lifecycle

    init(
        viewModel: WebpageAppViewModel,
        listViewModel: WebpageListViewModel
    ) {
        self.viewModel = viewModel
        self.listViewModel = listViewModel
    }

    // MARK: - Public

    var body: some View {
        switch viewModel.address {
        case .notSet:
            ContentUnavailableViewFactory.makeSignedOutFeature(.webpage)
        case let .address(current):
            WebpageListView(
                address: current,
                viewModel: listViewModel
            )
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    ControlGroup {
                        OpenWebpageButton(address: current)
                        ShareWebpageButton(address: current)
                    } label: {
                        Label("Webpage Actions", systemImage: "safari")
                    }
                }
            }
            .focusedSceneValue(\.refreshAction, makeRefreshAction())
        }
    }

    // MARK: - Private

    private func makeRefreshAction() -> FeatureRefreshAction? {
        guard !viewModel.isLoading else { return nil }

        return FeatureRefreshAction(viewModel)
    }
}

// MARK: - OpenWebpageButton

private struct OpenWebpageButton: View {

    // MARK: - Properties

    let address: SelectedAddress

    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        Button {
            openURL(URL(webpageFor: address))
        } label: {
            Label("Open Webpage", systemImage: "safari")
        }
        .help("Open webpage")
    }
}

// MARK: - ShareWebpageButton

private struct ShareWebpageButton: View {

    // MARK: - Properties

    let address: SelectedAddress

    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            let url = URL(webpageFor: address).absoluteString

            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(
                    message: "Check out my [webpage](\(url))",
                    emoji: "🔗"
                )
            )
        } label: {
            Label("Share", systemImage: "message")
        }
        .help("Share webpage")
    }
}
