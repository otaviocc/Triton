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

import Foundation
import Observation
import PURLsRepository
import SessionServiceInterface

@MainActor
@Observable
final class AddPURLViewModel {

    // MARK: - Properties

    var name = "" {
        didSet { updateSubmitDisabled() }
    }

    var urlString = "" {
        didSet { updateSubmitDisabled() }
    }

    var shouldDismiss = false
    private(set) var addresses: [String] = []
    private(set) var isSubmitDisabled = true

    private(set) var isSubmitting = false {
        didSet { updateSubmitDisabled() }
    }

    private var sessionAddress = "" {
        didSet { updateSubmitDisabled() }
    }

    private var pickedAddress: String?
    private let repository: any PURLsRepositoryProtocol
    private let sessionService: any SessionServiceProtocol

    @ObservationIgnored private var observationTask: Task<Void, Never>?

    // MARK: - Computed Properties

    var selectedAddress: String {
        get { pickedAddress ?? sessionAddress }
        set { pickedAddress = newValue }
    }

    var showAddressesPicker: Bool {
        !selectedAddress.isEmpty && addresses.contains { $0 != selectedAddress }
    }

    // MARK: - Lifecycle

    init(
        name: String = "",
        urlString: String = "",
        repository: any PURLsRepositoryProtocol,
        sessionService: any SessionServiceProtocol
    ) {
        self.name = name
        self.urlString = urlString
        self.repository = repository
        self.sessionService = sessionService

        if case let .session(currentAccount, selectedAddress) = sessionService.sessionSnapshot {
            handleAddresses(from: currentAccount, with: selectedAddress)
        }

        observeSessionChanges()
        updateSubmitDisabled()
    }

    deinit {
        observationTask?.cancel()
    }

    // MARK: - Public

    func addPURL() {
        guard !isSubmitting, !shouldDismiss else { return }

        let address = selectedAddress

        isSubmitting = true

        Task {
            defer { isSubmitting = false }

            do {
                try await repository.addPURL(
                    address: address,
                    name: name,
                    url: urlString
                )
                shouldDismiss = true
            } catch {}
        }
    }

    // MARK: - Private

    private func updateSubmitDisabled() {
        let isNameEmpty = name.allSatisfy(\.isWhitespace)
        let hasScheme = urlString.hasPrefix("http://") || urlString.hasPrefix("https://")
        let isURLInvalid = !hasScheme || URL(string: urlString) == nil

        isSubmitDisabled = isNameEmpty || isURLInvalid || isSubmitting || selectedAddress.isEmpty
    }

    private func observeSessionChanges() {
        observationTask = Task { [weak self, sessionService] in
            for await session in sessionService.observeSession() {
                guard let self else { return }

                await MainActor.run {
                    switch session {
                    case let .session(currentAccount, selectedAddress):
                        self.handleAddresses(
                            from: currentAccount,
                            with: selectedAddress
                        )
                    default:
                        self.handleMissingAddresses()
                    }
                }
            }
        }
    }

    private func handleMissingAddresses() {
        addresses = []
        pickedAddress = nil
        sessionAddress = ""
    }

    private func handleAddresses(
        from account: CurrentAccount,
        with selection: SelectedAddress
    ) {
        guard !account.addresses.isEmpty else {
            return handleMissingAddresses()
        }

        addresses = account.addresses.map(\.address)
        sessionAddress = selection

        if let pickedAddress, !addresses.contains(pickedAddress) {
            self.pickedAddress = nil
        }
    }
}
