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
import Foundation
import SwiftData

/// A protocol for managing Wordwrap persistence operations.
///
/// This protocol defines the interface for local storage operations of text entries
/// using SwiftData. It handles storing, updating, and deleting entry collections
/// in the local database, as well as managing data cleanup when users log out.
///
/// The service maintains a complete sync of entry collections from the remote server,
/// automatically removing entries that no longer exist remotely to keep local storage
/// consistent with the server state. All mutation operations are constrained to the
/// main actor to ensure thread safety with SwiftData operations and UI updates.
public protocol WordwrapPersistenceServiceProtocol: AnyObject, Sendable {

    /// The SwiftData model container for entry persistence.
    ///
    /// This container manages the SQLite database and provides the context
    /// for all SwiftData operations related to entry storage. The container
    /// handles unique constraints to prevent duplicate entries based on address
    /// and entry identifier combinations.
    var container: ModelContainer { get }

    /// Stores multiple entries in the persistent container with synchronization.
    ///
    /// This method performs a comprehensive sync operation:
    /// 1. Inserts or updates the provided entries in local storage
    /// 2. Removes any locally stored entries that are no longer present in the provided array
    ///
    /// This ensures the local storage accurately reflects the current state of
    /// entries available on the remote server, removing any entries that may have been
    /// deleted remotely since the last sync.
    ///
    /// - Parameters:
    ///   - address: The address the entries were fetched for. Only this address's cached entries are pruned.
    ///   - entries: An array of `StorableWordwrapEntry` objects to store locally.
    /// - Throws: SwiftData persistence errors or validation errors during storage operations.
    @MainActor
    func storeEntries(
        address: String,
        entries: [StorableWordwrapEntry]
    ) throws

    /// Deletes a specific entry from the persistent container.
    ///
    /// This method removes a single entry identified by its address and identifier combination.
    /// Use this for targeted deletion operations when an entry is deleted individually,
    /// such as through user action or API-driven deletions.
    ///
    /// - Parameters:
    ///   - address: The address associated with the entry.
    ///   - entry: The unique identifier of the entry to delete.
    /// - Throws: SwiftData persistence errors if the deletion operation fails.
    @MainActor
    func deleteEntry(
        address: String,
        entry: String
    ) throws
}

actor WordwrapPersistenceService: WordwrapPersistenceServiceProtocol {

    // MARK: - Properties

    let container: ModelContainer
    private let authSessionService: any AuthSessionServiceProtocol
    private var logoutObservationTask: Task<Void, Never>?

    // MARK: - Lifecycle

    init(
        container: ModelContainer,
        authSessionService: any AuthSessionServiceProtocol
    ) {
        self.container = container
        self.authSessionService = authSessionService

        Task { await setUpObservers() }
    }

    deinit {
        logoutObservationTask?.cancel()
    }

    // MARK: - Public

    @MainActor
    func storeEntries(
        address: String,
        entries: [StorableWordwrapEntry]
    ) throws {
        try storeEntries(entries)
        try removeDeletedEntries(address: address, entries)
    }

    @MainActor
    func deleteEntry(
        address: String,
        entry: String
    ) throws {
        let predicate = #Predicate<WordwrapEntry> { model in
            model.entry == entry && model.address == address
        }

        try container.mainContext.delete(
            model: WordwrapEntry.self,
            where: predicate
        )

        try container.mainContext.save()
    }

    // MARK: - Private

    private func setUpObservers() {
        logoutObservationTask = Task { [weak self, authSessionService] in
            for await _ in authSessionService.observeLogoutEvents() {
                Task { @MainActor [weak self] in
                    do {
                        try self?.container.mainContext.delete(model: WordwrapEntry.self)
                        try self?.container.mainContext.save()
                    } catch {
                        print("Failed to clear storage on logout: \(error)")
                    }
                }
            }
        }
    }

    @MainActor
    private func storeEntries(
        _ entries: [StorableWordwrapEntry]
    ) throws {
        try entries.forEach(storeEntry)
    }

    @MainActor
    private func storeEntry(
        entry: StorableWordwrapEntry
    ) throws {
        let model = WordwrapEntry.makeEntry(storableEntry: entry)
        container.mainContext.insert(model)
        try container.mainContext.save()
    }

    @MainActor
    private func removeDeletedEntries(
        address: String,
        _ entries: [StorableWordwrapEntry]
    ) throws {
        let predicate: Predicate<WordwrapEntry>

        if entries.isEmpty {
            predicate = #Predicate<WordwrapEntry> { model in
                model.address == address
            }
        } else {
            let identifiers = entries.map(\.entry)

            predicate = #Predicate<WordwrapEntry> { model in
                model.address == address && !identifiers.contains(model.entry)
            }
        }

        try container.mainContext.delete(
            model: WordwrapEntry.self,
            where: predicate
        )

        try container.mainContext.save()
    }
}
