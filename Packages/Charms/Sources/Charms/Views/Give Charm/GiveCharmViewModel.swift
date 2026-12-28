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

import Accessibility
import CharmsRepository
import Foundation
import Observation
import SessionServiceInterface

@MainActor
@Observable
final class GiveCharmViewModel {

    // MARK: - Properties

    var recipient: String {
        didSet { updateSubmitDisabled() }
    }

    var note = ""
    var isNotePrivate = false
    private(set) var charms: [CharmItem] = []
    private(set) var addresses: [String] = []
    private(set) var errorMessage: String?
    private(set) var shouldDismiss = false
    private(set) var isSubmitDisabled = true

    private(set) var charm: CharmItem? {
        didSet { updateSubmitDisabled() }
    }

    private(set) var isSubmitting = false {
        didSet { updateSubmitDisabled() }
    }

    private var sessionAddress = "" {
        didSet { updateSubmitDisabled() }
    }

    private var pickedAddress: String?
    private let repository: any CharmsRepositoryProtocol
    private let sessionService: any SessionServiceProtocol

    @ObservationIgnored private var charmID: String?
    @ObservationIgnored private var isCatalogueEmpty = false
    @ObservationIgnored private var isFetchingCatalogue = false
    @ObservationIgnored private var needsAnotherFetch = false
    @ObservationIgnored private var observationTask: Task<Void, Never>?

    // MARK: - Computed Properties

    var selectedAddress: String {
        get { pickedAddress ?? sessionAddress }
        set { pickedAddress = newValue }
    }

    var showAddressesPicker: Bool {
        !selectedAddress.isEmpty && addresses.contains { $0 != selectedAddress }
    }

    private var normalizedRecipient: String {
        let trimmedRecipient = recipient.trimmingCharacters(in: .whitespacesAndNewlines)

        guard trimmedRecipient.hasPrefix("@") else { return trimmedRecipient }

        return trimmedRecipient
            .dropFirst()
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    // MARK: - Lifecycle

    init(
        charmID: String? = nil,
        recipient: String = "",
        repository: any CharmsRepositoryProtocol,
        sessionService: any SessionServiceProtocol
    ) {
        self.charmID = charmID
        self.recipient = recipient
        self.repository = repository
        self.sessionService = sessionService

        if case let .session(currentAccount, selectedAddress) = sessionService.sessionSnapshot {
            handleAddresses(from: currentAccount, with: selectedAddress)
        }

        setUpObservers()
    }

    deinit {
        observationTask?.cancel()
    }

    // MARK: - Public

    func updateCatalogue(
        _ catalogue: [CharmItem]
    ) {
        charms = catalogue.filter(\.isGiveable)
        isCatalogueEmpty = catalogue.isEmpty
        updateCharm()

        needsAnotherFetch = isFetchingCatalogue && isCatalogueEmpty
        fetchMissingCatalogue()
    }

    func fetchMissingCatalogue() {
        guard isCatalogueEmpty, !selectedAddress.isEmpty, !isFetchingCatalogue else { return }

        isFetchingCatalogue = true

        Task { [weak self, repository] in
            try? await repository.fetchCatalogue()

            self?.finishFetchingCatalogue()
        }
    }

    func chooseCharm(
        id: String
    ) {
        charmID = id
        updateCharm()
    }

    func giveCharm() {
        guard !isSubmitting, !shouldDismiss, let charm else { return }

        let address = selectedAddress
        let recipient = normalizedRecipient
        let note = note.allSatisfy(\.isWhitespace) ? nil : note
        let isNotePrivate = note != nil && isNotePrivate

        isSubmitting = true
        errorMessage = nil

        Task {
            defer { isSubmitting = false }

            do {
                try await repository.giveCharm(
                    address: address,
                    charmID: charm.id,
                    recipient: recipient,
                    note: note,
                    isNotePrivate: isNotePrivate
                )
                shouldDismiss = true
            } catch let CharmsRepositoryError.rejected(message) {
                showError(message)
            } catch {
                showError("The charm couldn't be given. Try again.")
            }
        }
    }

    // MARK: - Private

    private func finishFetchingCatalogue() {
        isFetchingCatalogue = false

        guard needsAnotherFetch else { return }

        needsAnotherFetch = false
        fetchMissingCatalogue()
    }

    private func updateCharm() {
        charm = charms.first { $0.id == charmID }
    }

    private func updateSubmitDisabled() {
        isSubmitDisabled = isSubmitting
            || charm == nil
            || normalizedRecipient.isEmpty
            || selectedAddress.isEmpty
    }

    private func showError(
        _ message: String
    ) {
        errorMessage = message
        AccessibilityNotification.Announcement(message).post()
    }

    private func setUpObservers() {
        observationTask = Task { [weak self, sessionService] in
            for await session in sessionService.observeSession() {
                guard let self else { return }

                switch session {
                case let .session(currentAccount, selectedAddress):
                    handleAddresses(from: currentAccount, with: selectedAddress)
                default:
                    handleMissingAddresses()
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

        let wasSignedOut = selectedAddress.isEmpty

        addresses = account.addresses.map(\.address)
        sessionAddress = selection

        if let pickedAddress, !addresses.contains(pickedAddress) {
            self.pickedAddress = nil
        }

        if wasSignedOut {
            needsAnotherFetch = isFetchingCatalogue
            fetchMissingCatalogue()
        }
    }
}
