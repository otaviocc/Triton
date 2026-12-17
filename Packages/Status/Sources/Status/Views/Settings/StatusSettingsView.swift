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

import StatusPersistenceService
import StatusRepository
import SwiftData
import SwiftUI

struct StatusSettingsView: View {

    // MARK: - Properties

    @State private var viewModel: StatusSettingsViewModel

    // MARK: - Lifecycle

    init(
        viewModel: StatusSettingsViewModel
    ) {
        self.viewModel = viewModel
    }

    // MARK: - Public

    var body: some View {
        Form {
            MutedAddressesSection(viewModel: viewModel)
            MutedKeywordsSection(viewModel: viewModel)
        }
        .formStyle(.grouped)
    }
}

// MARK: - MutedAddressesSection

private struct MutedAddressesSection: View {

    // MARK: - Properties

    @Bindable var viewModel: StatusSettingsViewModel

    @Query(MutedAddress.fetchDescriptor()) private var mutedAddresses: [MutedAddress]

    // MARK: - Public

    var body: some View {
        Section {
            MuteInputRow(
                placeholder: "Address to mute",
                text: $viewModel.newAddress
            ) {
                viewModel.muteAddress()
            }

            if mutedAddresses.isEmpty {
                MutedItemsEmptyRow(message: "No muted addresses")
            } else {
                ForEach(mutedAddresses) { mutedAddress in
                    MutedItemRow(text: mutedAddress.address) {
                        viewModel.unmuteAddress(mutedAddress.address)
                    }
                }
            }
        } header: {
            Text("Muted Addresses")
        } footer: {
            Text("Status updates from these addresses will not appear in your timeline.")
        }
    }
}

// MARK: - MutedKeywordsSection

private struct MutedKeywordsSection: View {

    // MARK: - Properties

    @Bindable var viewModel: StatusSettingsViewModel

    @Query(MutedKeyword.fetchDescriptor()) private var mutedKeywords: [MutedKeyword]

    // MARK: - Public

    var body: some View {
        Section {
            MuteInputRow(
                placeholder: "Keyword to mute",
                text: $viewModel.newKeyword
            ) {
                viewModel.muteKeyword()
            }

            if mutedKeywords.isEmpty {
                MutedItemsEmptyRow(message: "No muted keywords")
            } else {
                ForEach(mutedKeywords) { mutedKeyword in
                    MutedItemRow(text: mutedKeyword.keyword) {
                        viewModel.unmuteKeyword(mutedKeyword.keyword)
                    }
                }
            }
        } header: {
            Text("Muted Keywords")
        } footer: {
            Text("Status updates containing these keywords will not appear in your timeline.")
        }
    }
}

// MARK: - MuteInputRow

private struct MuteInputRow: View {

    // MARK: - Properties

    let placeholder: LocalizedStringKey
    @Binding var text: String
    let action: () -> Void

    // MARK: - Public

    var body: some View {
        HStack {
            TextField(placeholder, text: $text)
                .textFieldCard()
                .onSubmit(action)

            Button("Add", action: action)
                .buttonStyle(.borderedProminent)
                .disabled(text.allSatisfy(\.isWhitespace))
        }
    }
}

// MARK: - MutedItemsEmptyRow

private struct MutedItemsEmptyRow: View {

    // MARK: - Properties

    let message: LocalizedStringKey

    // MARK: - Public

    var body: some View {
        Text(message)
            .foregroundStyle(.secondary)
            .italic()
    }
}

// MARK: - MutedItemRow

private struct MutedItemRow: View {

    // MARK: - Properties

    let text: String
    let action: () -> Void

    // MARK: - Public

    var body: some View {
        HStack {
            Text(text)
            Spacer()
            Button(action: action) {
                Image(systemName: "xmark.circle.fill")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .help("Unmute \(text)")
            .accessibilityLabel("Unmute \(text)")
        }
    }
}

// MARK: - Preview

#if DEBUG

    #Preview {
        let repository = StatusRepositoryMother.makeStatusRepository()

        StatusSettingsView(
            viewModel: .init(
                repository: repository
            )
        )
        .modelContainer(repository.statusesContainer)
    }

#endif
