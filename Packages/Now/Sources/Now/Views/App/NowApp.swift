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

/// Main view for the Now Page feature.
///
/// `NowApp` is the root view that displays the user's now page - a personal page
/// describing what someone is focused on at this point in their life. It provides
/// access to viewing, editing, and sharing the now page, as well as browsing the
/// public now page garden.
struct NowApp: View {

    // MARK: - Properties

    @State private var viewModel: NowAppViewModel
    @State private var listViewModel: NowListViewModel

    // MARK: - Lifecycle

    init(
        viewModel: NowAppViewModel,
        listViewModel: NowListViewModel
    ) {
        self.viewModel = viewModel
        self.listViewModel = listViewModel
    }

    // MARK: - Public

    var body: some View {
        switch viewModel.address {
        case .notSet:
            ContentUnavailableViewFactory.makeSignedOutFeature(.nowPage)
        case let .address(current):
            NowListView(
                address: current,
                viewModel: listViewModel
            )
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    NowGardenButton()
                }

                #if os(macOS)
                    if #available(macOS 26.0, *) {
                        ToolbarSpacer(.fixed)
                    }
                #endif

                ToolbarItem(placement: .automatic) {
                    ControlGroup {
                        NowOpenPageButton(address: current)
                        NowShareButton(address: current)
                    } label: {
                        Label("Now Page Actions", systemImage: "clock")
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

// MARK: - NowGardenButton

private struct NowGardenButton: View {

    // MARK: - Properties

    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        Button {
            openURL(.nowGardenURL)
        } label: {
            Label("Garden", systemImage: "leaf.fill")
        }
        .help("Open garden")
    }
}

// MARK: - NowOpenPageButton

private struct NowOpenPageButton: View {

    // MARK: - Properties

    let address: SelectedAddress

    @Environment(\.openURL) private var openURL

    // MARK: - Public

    var body: some View {
        Button {
            openURL(URL(nowPageFor: address))
        } label: {
            Label("Open Now", systemImage: "safari")
        }
        .help("Open now page")
    }
}

// MARK: - NowShareButton

private struct NowShareButton: View {

    // MARK: - Properties

    let address: SelectedAddress

    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            let url = URL(nowPageFor: address).absoluteString

            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(
                    message: "Check out my [/now page](\(url))",
                    emoji: "🕐"
                )
            )
        } label: {
            Label("Share", systemImage: "message")
        }
        .help("Share now page")
    }
}
