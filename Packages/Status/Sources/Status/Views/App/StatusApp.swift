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
import Route
import SwiftUI

/// Main view for the Statuslog feature.
///
/// `StatusApp` is the root view that displays the status timeline, showing a chronological
/// list of status updates. It provides access to composing new status updates and viewing
/// the full statuslog history.
public struct StatusApp: View {

    // MARK: - Properties

    @AppStorage(StatusListFilter.key) private var filter: StatusListFilter = .all
    @State private var viewModel: StatusAppViewModel
    @State private var listViewModel: StatusListViewModel

    // MARK: - Lifecycle

    init(
        viewModel: StatusAppViewModel,
        listViewModel: StatusListViewModel
    ) {
        self.viewModel = viewModel
        self.listViewModel = listViewModel
    }

    // MARK: - Public

    public var body: some View {
        StatusListView(
            filter: filter,
            viewModel: listViewModel
        )
        .toolbar {
            ToolbarItem(placement: .automatic) {
                SelectionToolbarItem(
                    options: StatusListFilter.allCases,
                    selection: $filter,
                    itemLabel: { label in label.localizedTitle },
                    style: FilterSelectionToolbarItemStyle()
                )
            }

            ToolbarItem(placement: .automatic) {
                ComposeStatusButton(isDisabled: viewModel.disableComposeButton)
            }
        }
    }
}

// MARK: - ComposeStatusButton

private struct ComposeStatusButton: View {

    // MARK: - Properties

    let isDisabled: Bool

    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            openWindow(
                id: ComposeWindow.id,
                value: ComposeStatus(
                    message: ""
                )
            )
        } label: {
            Label("Compose", systemImage: "square.and.pencil")
        }
        .help("Compose new status")
        .keyboardShortcut("n", modifiers: .command)
        .disabled(isDisabled)
    }
}
