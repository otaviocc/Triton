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

import CharmsPersistenceService
import DesignSystem
import Route
import SessionServiceInterface
import SwiftUI

struct CharmsApp: View {

    // MARK: - Properties

    @AppStorage(CharmsTab.key) private var tab: CharmsTab = .received
    @State private var viewModel: CharmsAppViewModel
    @State private var listViewModel: GivenCharmsListViewModel
    @State private var charmodexViewModel: CharmodexViewModel

    // MARK: - Lifecycle

    init(
        viewModel: CharmsAppViewModel,
        listViewModel: GivenCharmsListViewModel,
        charmodexViewModel: CharmodexViewModel
    ) {
        self.viewModel = viewModel
        self.listViewModel = listViewModel
        self.charmodexViewModel = charmodexViewModel
    }

    // MARK: - Public

    var body: some View {
        Group {
            switch viewModel.address {
            case .notSet:
                ContentUnavailableViewFactory.makeSignedOutFeature(.charms)
            case let .address(current):
                CharmsTabs(
                    address: current,
                    refreshCount: viewModel.refreshCount,
                    tab: $tab,
                    listViewModel: listViewModel,
                    charmodexViewModel: charmodexViewModel
                )
                .task(id: current) {
                    await viewModel.fetchCharmCase()
                }
            }
        }
        .toolbar {
            if case let .address(current) = viewModel.address {
                ToolbarItem(placement: .automatic) {
                    CharmCaseMenu(
                        address: current,
                        charmCaseURL: tab.charmCaseURL(for: current),
                        viewModel: viewModel
                    )
                }
            }

            ToolbarItem(placement: .automatic) {
                NewGiftButton(isDisabled: viewModel.disableAddButton)
            }
        }
        .focusedSceneValue(\.refreshAction, makeRefreshAction())
    }

    // MARK: - Private

    private func makeRefreshAction() -> FeatureRefreshAction? {
        guard !viewModel.isLoading else { return nil }

        return FeatureRefreshAction(viewModel)
    }
}

// MARK: - CharmsTabs

private struct CharmsTabs: View {

    // MARK: - Properties

    let address: SelectedAddress
    let refreshCount: Int

    @Binding var tab: CharmsTab

    let listViewModel: GivenCharmsListViewModel
    let charmodexViewModel: CharmodexViewModel

    // MARK: - Public

    var body: some View {
        VStack(spacing: 0) {
            Picker("Charms", selection: $tab) {
                ForEach(CharmsTab.allCases) { tab in
                    Text(tab.localizedTitle)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(8)

            Group {
                switch tab {
                case .received:
                    GivenCharmsListView(
                        address: address,
                        direction: .received,
                        refreshCount: refreshCount,
                        viewModel: listViewModel
                    )
                case .sent:
                    GivenCharmsListView(
                        address: address,
                        direction: .sent,
                        refreshCount: refreshCount,
                        viewModel: listViewModel
                    )
                case .charmodex:
                    CharmodexView(
                        refreshCount: refreshCount,
                        viewModel: charmodexViewModel
                    )
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

// MARK: - NewGiftButton

private struct NewGiftButton: View {

    // MARK: - Properties

    let isDisabled: Bool

    @Environment(\.openWindow) private var openWindow

    // MARK: - Public

    var body: some View {
        Button {
            openWindow(id: GiveCharmWindow.id)
        } label: {
            Label("Give a Charm", systemImage: "plus")
        }
        .help("Give a charm")
        .keyboardShortcut("n", modifiers: .command)
        .disabled(isDisabled)
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Signed In") {
        let repository = CharmsRepositoryMother.makeCharmsRepository()

        CharmsApp(
            viewModel: CharmsAppViewModelMother.makeCharmsAppViewModel(
                address: .address(current: "otaviocc")
            ),
            listViewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel(),
            charmodexViewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(repository.charmsContainer)
        .frame(width: 420, height: 600)
    }

    #Preview("Signed Out") {
        let repository = CharmsRepositoryMother.makeCharmsRepository(isEmpty: true)

        CharmsApp(
            viewModel: CharmsAppViewModelMother.makeCharmsAppViewModel(),
            listViewModel: GivenCharmsListViewModelMother.makeGivenCharmsListViewModel(),
            charmodexViewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(repository.charmsContainer)
        .frame(width: 420, height: 600)
    }

#endif
