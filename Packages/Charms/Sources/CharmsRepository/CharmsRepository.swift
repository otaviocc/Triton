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

import AuthSessionServiceInterface
import CharmsNetworkService
import CharmsPersistenceService
import SessionServiceInterface
import SwiftData

/// A repository protocol for Charms; fetched content is read from `charmsContainer`, never returned.
///
/// Fetches return quietly while logged out. Changes throw `CharmsRepositoryError.notLoggedIn` instead.
public protocol CharmsRepositoryProtocol: Sendable {

    /// The SwiftData container that holds the catalogue, artwork, given charms and settings.
    var charmsContainer: ModelContainer { get }

    /// Fetches the catalogue, removing the stored charms it no longer lists.
    func fetchCatalogue() async throws

    /// Fetches the received charms, sent charms and settings of the session's address.
    ///
    /// - Throws: The first error, once all three requests finished; what the others fetched is still stored.
    func fetchCharmCase() async throws

    /// Fetches the artwork of a charm, unless it is already stored or being fetched.
    func fetchArtwork(
        charmID: String
    ) async throws

    /// Gives a charm to another address, then refreshes the charms the giving address sent.
    ///
    /// - Throws: `CharmsRepositoryError.rejected(message:)` when the server explains its refusal.
    func giveCharm(
        address: String,
        charmID: String,
        recipient: String,
        note: String?,
        isNotePrivate: Bool
    ) async throws

    /// Hides or shows the note of a received charm, then refreshes the charms the address received.
    func setNoteHidden(
        address: String,
        giftID: Int,
        isHidden: Bool
    ) async throws

    /// Irreversibly deletes the note of a received charm, then refreshes the charms the address received.
    func deleteNote(
        address: String,
        giftID: Int
    ) async throws

    /// Updates the Charm Case settings of an address, leaving each `nil` one unchanged.
    func updateSettings(
        address: String,
        isPublic: Bool?,
        showsSentCharms: Bool?
    ) async throws
}

actor CharmsRepository: CharmsRepositoryProtocol {

    // MARK: - Properties

    nonisolated var charmsContainer: ModelContainer {
        persistenceService.container
    }

    private let networkService: any CharmsNetworkServiceProtocol
    private let persistenceService: any CharmsPersistenceServiceProtocol
    private let authSessionService: any AuthSessionServiceProtocol
    private let sessionService: any SessionServiceProtocol
    private var streamTask: Task<Void, Never>?
    private var artworkTasks: [String: Task<Void, any Error>] = [:]

    // MARK: - Lifecycle

    init(
        networkService: any CharmsNetworkServiceProtocol,
        persistenceService: any CharmsPersistenceServiceProtocol,
        authSessionService: any AuthSessionServiceProtocol,
        sessionService: any SessionServiceProtocol
    ) {
        self.networkService = networkService
        self.persistenceService = persistenceService
        self.authSessionService = authSessionService
        self.sessionService = sessionService

        Task { await setUpObservers() }
    }

    deinit {
        streamTask?.cancel()
    }

    // MARK: - Public

    func fetchCatalogue() async throws {
        guard await authSessionService.isLoggedIn else { return }

        try await networkService.fetchCatalogue()
    }

    func fetchCharmCase() async throws {
        guard
            await authSessionService.isLoggedIn,
            case let .address(current) = await sessionService.address
        else {
            return
        }

        async let received = Self.captureError { [networkService] in
            try await networkService.fetchReceivedCharms(for: current)
        }
        async let sent = Self.captureError { [networkService] in
            try await networkService.fetchSentCharms(for: current)
        }
        async let settings = Self.captureError { [networkService] in
            try await networkService.fetchSettings(for: current)
        }

        let errors = await [received, sent, settings]

        if let error = errors.compactMap(\.self).first {
            throw error
        }
    }

    func fetchArtwork(
        charmID: String
    ) async throws {
        guard await authSessionService.isLoggedIn else { return }

        let task = artworkTasks[charmID] ?? makeArtworkTask(charmID: charmID)

        try await task.value
    }

    func giveCharm(
        address: String,
        charmID: String,
        recipient: String,
        note: String?,
        isNotePrivate: Bool
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw CharmsRepositoryError.notLoggedIn
        }

        do {
            try await networkService.giveCharm(
                address: address,
                charmID: charmID,
                recipient: recipient,
                note: note,
                isNotePrivate: isNotePrivate
            )
        } catch let CharmsNetworkServiceError.rejected(message) {
            throw CharmsRepositoryError.rejected(message: message)
        }

        try? await networkService.fetchSentCharms(
            for: address
        )
    }

    func setNoteHidden(
        address: String,
        giftID: Int,
        isHidden: Bool
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw CharmsRepositoryError.notLoggedIn
        }

        try await networkService.setNoteHidden(
            address: address,
            giftID: giftID,
            isHidden: isHidden
        )

        try? await networkService.fetchReceivedCharms(
            for: address
        )
    }

    func deleteNote(
        address: String,
        giftID: Int
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw CharmsRepositoryError.notLoggedIn
        }

        try await networkService.deleteNote(
            address: address,
            giftID: giftID
        )

        try? await networkService.fetchReceivedCharms(
            for: address
        )
    }

    func updateSettings(
        address: String,
        isPublic: Bool?,
        showsSentCharms: Bool?
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw CharmsRepositoryError.notLoggedIn
        }

        try await networkService.updateSettings(
            address: address,
            isPublic: isPublic,
            showsSentCharms: showsSentCharms
        )
    }

    // MARK: - Private

    private static func captureError(
        of operation: @Sendable () async throws -> Void
    ) async -> (any Error)? {
        do {
            try await operation()
            return nil
        } catch {
            return error
        }
    }

    private func makeArtworkTask(
        charmID: String
    ) -> Task<Void, any Error> {
        let task = Task {
            do {
                if try await persistenceService.hasArtwork(charmID: charmID) {
                    artworkTasks[charmID] = nil
                } else {
                    try await networkService.fetchArtwork(charmID: charmID)
                }
            } catch {
                artworkTasks[charmID] = nil
                throw error
            }
        }

        artworkTasks[charmID] = task

        return task
    }

    private func setUpObservers() {
        streamTask = Task { [weak self, networkService] in
            for await content in networkService.contentStream() {
                guard !Task.isCancelled, let self else { break }

                await handle(content)
            }
        }
    }

    private func handle(
        _ content: FetchedCharmsContent
    ) async {
        if await authSessionService.isLoggedIn {
            do {
                try await store(content)
            } catch {
                print("Failed to persist charms: \(error)")
            }
        }

        if case let .artwork(artwork) = content {
            artworkTasks[artwork.charmID] = nil
        }
    }

    private func store(
        _ content: FetchedCharmsContent
    ) async throws {
        switch content {
        case let .catalogue(charms):
            try await persistenceService.storeCatalogue(
                charms.map(StorableCharm.init)
            )
        case let .artwork(artwork):
            try await persistenceService.storeArtwork(
                StorableCharmArtwork(artworkResponse: artwork)
            )
        case let .receivedCharms(address, charms):
            try await persistenceService.storeGivenCharms(
                address: address,
                direction: .received,
                charms: charms.map(StorableGivenCharm.init)
            )
        case let .sentCharms(address, charms):
            try await persistenceService.storeGivenCharms(
                address: address,
                direction: .sent,
                charms: charms.map(StorableGivenCharm.init)
            )
        case let .settings(address, settings):
            try await persistenceService.storeSettings(
                StorableCharmCaseSettings(address: address, settingsResponse: settings)
            )
        }
    }
}
