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
import SwiftData
import SwiftUI

struct GiveCharmView: View {

    // MARK: - Properties

    @State private var viewModel: GiveCharmViewModel
    @FocusState private var isNoteFocused: Bool
    @Environment(\.dismiss) private var dismiss

    private let charmodexViewModel: CharmodexViewModel

    // MARK: - Lifecycle

    init(
        viewModel: GiveCharmViewModel,
        charmodexViewModel: CharmodexViewModel
    ) {
        self.viewModel = viewModel
        self.charmodexViewModel = charmodexViewModel
    }

    // MARK: - Public

    var body: some View {
        VStack(spacing: 0) {
            GiveCharmHeader(
                viewModel: viewModel,
                charmodexViewModel: charmodexViewModel
            )
            .disabled(viewModel.isSubmitting)

            Divider()

            ComposerRow("To") {
                TextField("Recipient", text: $viewModel.recipient, prompt: Text(verbatim: "address"))
                    .textFieldStyle(.plain)
                    .lineLimit(1)
                    .autocorrectionDisabled()
                    .font(.body.monospaced())
                    .help("The omg.lol address that receives the charm")
                    .onSubmit {
                        isNoteFocused = true
                    }
            }

            Divider()

            ComposerTextEditor(
                "Note",
                text: $viewModel.note,
                prompt: "Add a note (optional)"
            )
            .font(.body.monospaced())
            .focused($isNoteFocused)
            .frame(minHeight: 120)
            .disabled(viewModel.isSubmitting)

            if let errorMessage = viewModel.errorMessage {
                GiveCharmErrorRow(message: errorMessage)
            }
        }
        .composerOptionsBar {
            Toggle(isOn: $viewModel.isNotePrivate) {
                Label("Private note", systemImage: viewModel.isNotePrivate ? "lock" : "lock.open")
            }
            .tint(.omg3)
            .help("Show the note only to the recipient")
            .disabled(viewModel.isSubmitting)
        }
        .toolbar(id: "charms.give") {
            if viewModel.isSubmitting {
                ToolbarItem(
                    id: "charms.give.progress",
                    placement: .automatic
                ) {
                    ProgressToolbarItem()
                }
            }

            if viewModel.showAddressesPicker {
                ToolbarItem(
                    id: "charms.give.address",
                    placement: .automatic
                ) {
                    AddressPickerToolbarItem(
                        addresses: viewModel.addresses,
                        selection: $viewModel.selectedAddress,
                        helpText: "Select address giving the charm"
                    )
                }
            }

            ToolbarItem(
                id: "charms.give.submit",
                placement: .automatic
            ) {
                GiveCharmButton(viewModel: viewModel)
            }
        }
        .navigationTitle("")
        .modifier(GiveCharmCatalogueModifier(viewModel: viewModel))
        .onChange(of: viewModel.shouldDismiss) { _, shouldDismiss in
            if shouldDismiss {
                dismiss()
            }
        }
    }
}

// MARK: - GiveCharmHeader

private struct GiveCharmHeader: View {

    // MARK: - Properties

    let viewModel: GiveCharmViewModel
    let charmodexViewModel: CharmodexViewModel

    // MARK: - Public

    var body: some View {
        HStack(spacing: 12) {
            if let charm = viewModel.charm {
                ChosenCharmArtwork(
                    charmID: charm.id,
                    viewModel: charmodexViewModel
                )

                ChosenCharmDescription(
                    name: charm.name,
                    details: charm.details
                )
            }

            ChooseCharmButton(
                hasCharm: viewModel.charm != nil,
                viewModel: viewModel,
                charmodexViewModel: charmodexViewModel
            )
        }
        .frame(maxWidth: .infinity, minHeight: 72)
        .padding(.horizontal, 17)
        .padding(.vertical, 12)
    }
}

// MARK: - ChosenCharmArtwork

private struct ChosenCharmArtwork: View {

    // MARK: - Properties

    @Query private var artworks: [CharmArtwork]

    private let charmID: String
    private let viewModel: CharmodexViewModel

    // MARK: - Lifecycle

    init(
        charmID: String,
        viewModel: CharmodexViewModel
    ) {
        self.charmID = charmID
        self.viewModel = viewModel

        _artworks = .init(.make(for: charmID))
    }

    // MARK: - Public

    var body: some View {
        CharmArtworkView(svg: artworks.first?.svg)
            .frame(height: 72)
            .task(id: charmID) {
                await viewModel.fetchArtwork(charmID: charmID)
            }
    }
}

// MARK: - ChosenCharmDescription

private struct ChosenCharmDescription: View {

    // MARK: - Properties

    let name: String
    let details: String

    // MARK: - Public

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.headline)

            Text(details)
                .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - ChooseCharmButton

private struct ChooseCharmButton: View {

    // MARK: - Properties

    let hasCharm: Bool
    let viewModel: GiveCharmViewModel
    let charmodexViewModel: CharmodexViewModel

    @State private var isPopoverPresented = false

    // MARK: - Public

    var body: some View {
        Button(hasCharm ? "Change…" : "Choose a Charm…") {
            isPopoverPresented = true
        }
        .help("Choose the charm to give")
        .popover(
            isPresented: $isPopoverPresented,
            arrowEdge: .bottom
        ) {
            CharmPicker(
                viewModel: viewModel,
                charmodexViewModel: charmodexViewModel
            )
            .frame(width: 380, height: 420)
        }
    }
}

// MARK: - GiveCharmErrorRow

private struct GiveCharmErrorRow: View {

    // MARK: - Properties

    let message: String

    // MARK: - Public

    var body: some View {
        Label {
            Text(message)
                .fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.red)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 17)
        .padding(.vertical, 10)
    }
}

// MARK: - GiveCharmButton

private struct GiveCharmButton: View {

    // MARK: - Properties

    let viewModel: GiveCharmViewModel

    // MARK: - Public

    var body: some View {
        Button {
            viewModel.giveCharm()
        } label: {
            Label("Give", systemImage: viewModel.isSubmitDisabled ? "paperplane" : "paperplane.fill")
        }
        .help("Give charm")
        .keyboardShortcut(.return, modifiers: .command)
        .disabled(viewModel.isSubmitDisabled)
    }
}

// MARK: - GiveCharmCatalogueModifier

private struct GiveCharmCatalogueModifier: ViewModifier {

    // MARK: - Properties

    @Query private var charms: [Charm]

    private let viewModel: GiveCharmViewModel

    // MARK: - Lifecycle

    init(
        viewModel: GiveCharmViewModel
    ) {
        self.viewModel = viewModel

        _charms = .init(.makeDefault())
    }

    // MARK: - Public

    func body(
        content: Content
    ) -> some View {
        content
            .onChange(of: charms.map(CharmItem.init), initial: true) { _, catalogue in
                viewModel.updateCatalogue(catalogue)
            }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview("Empty") {
        GiveCharmView(
            viewModel: GiveCharmViewModelMother.makeGiveCharmViewModel(),
            charmodexViewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(CharmsRepositoryMother.makeCharmsRepository().charmsContainer)
        .frame(width: 420)
    }

    #Preview("Prefilled") {
        GiveCharmView(
            viewModel: GiveCharmViewModelMother.makeGiveCharmViewModel(
                charmID: "coffee",
                recipient: "alice"
            ),
            charmodexViewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(CharmsRepositoryMother.makeCharmsRepository().charmsContainer)
        .frame(width: 420)
    }

    #Preview("Error") {
        let viewModel = GiveCharmViewModelMother.makeGiveCharmViewModel(
            charmID: "coffee",
            recipient: "alice",
            rejectionMessage: "You already gave this charm to alice."
        )

        GiveCharmView(
            viewModel: viewModel,
            charmodexViewModel: CharmodexViewModelMother.makeCharmodexViewModel()
        )
        .modelContainer(CharmsRepositoryMother.makeCharmsRepository().charmsContainer)
        .frame(width: 420)
        .task(id: viewModel.charm) {
            viewModel.giveCharm()
        }
    }

#endif
