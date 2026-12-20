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

/// A protocol for managing weblog entries persistence operations.
///
/// This protocol defines the interface for local storage operations of weblog entries
/// using SwiftData. It handles storing, updating, and deleting weblog entries in the
/// local database, as well as managing data cleanup when users log out.
///
/// All mutation operations are constrained to the main actor to ensure thread safety
/// with SwiftData operations and UI updates.
public protocol WeblogPersistenceServiceProtocol: AnyObject, Sendable {

    /// The SwiftData model container for weblog entries persistence.
    ///
    /// This container manages the SQLite database and provides the context
    /// for all SwiftData operations related to weblog entries.
    var container: ModelContainer { get }

    /// Stores multiple weblog entries in the persistent container.
    ///
    /// This method performs a comprehensive sync operation:
    /// 1. Replaces the stored tags of the address with the tags of the provided entries
    /// 2. Inserts or updates the provided entries in local storage
    /// 3. Removes any locally stored entries of the address that are no longer present in the provided array
    ///
    /// This ensures the local storage accurately reflects the current state of
    /// entries available remotely, removing any entries that may have been deleted
    /// on the server.
    ///
    /// - Parameters:
    ///   - address: The address the entries were fetched for. Only this address's cached entries are pruned
    ///     and only this address's tags are replaced.
    ///   - entries: An array of `StorableEntry` objects to store locally.
    /// - Throws: SwiftData persistence errors or validation errors.
    @MainActor
    func storeEntries(
        address: String,
        entries: [StorableEntry]
    ) throws

    /// Deletes a specific weblog entry from the persistent container.
    ///
    /// This method removes a single weblog entry identified by its unique ID
    /// and associated address. Use this for targeted deletion operations,
    /// such as when a user explicitly deletes an entry.
    ///
    /// - Parameters:
    ///   - address: The address associated with the entry.
    ///   - entryID: The unique identifier of the entry to delete.
    /// - Throws: SwiftData persistence errors if the deletion operation fails.
    @MainActor
    func deleteEntry(
        address: String,
        entryID: String
    ) throws
}

actor WeblogPersistenceService: WeblogPersistenceServiceProtocol {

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
        entries: [StorableEntry]
    ) throws {
        try storeEntries(address: address, entries)
        try removeDeletedEntries(address: address, entries)
    }

    @MainActor
    func deleteEntry(
        address: String,
        entryID: String
    ) throws {
        let predicate = #Predicate<WeblogEntry> { entry in
            entry.id == entryID && entry.address == address
        }

        try container.mainContext.delete(
            model: WeblogEntry.self,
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
                        try self?.container.mainContext.delete(model: WeblogEntry.self)
                        try self?.container.mainContext.delete(model: WeblogTag.self)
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
        address: String,
        _ entries: [StorableEntry]
    ) throws {
        try removeTags(address: address)

        for entry in entries {
            try storeEntry(address: address, entry: entry)
        }
    }

    @MainActor
    private func storeEntry(
        address: String,
        entry: StorableEntry
    ) throws {
        let model = WeblogEntry.makeEntry(storableEntry: entry)
        container.mainContext.insert(model)
        storeTags(address: address, entry.tags)
        try container.mainContext.save()
    }

    @MainActor
    private func storeTags(
        address: String,
        _ tags: [String]
    ) {
        for title in tags {
            let newTag = WeblogTag.makeTag(address: address, title: title)
            container.mainContext.insert(newTag)
        }
    }

    @MainActor
    private func removeTags(
        address: String
    ) throws {
        try container.mainContext.delete(
            model: WeblogTag.self,
            where: #Predicate<WeblogTag> { tag in
                tag.address == address
            }
        )
    }

    @MainActor
    private func removeDeletedEntries(
        address: String,
        _ entries: [StorableEntry]
    ) throws {
        let predicate: Predicate<WeblogEntry>

        if entries.isEmpty {
            predicate = #Predicate<WeblogEntry> { entry in
                entry.address == address
            }
        } else {
            let entryIDs = entries.map(\.id)

            predicate = #Predicate<WeblogEntry> { entry in
                entry.address == address && !entryIDs.contains(entry.id)
            }
        }

        try container.mainContext.delete(
            model: WeblogEntry.self,
            where: predicate
        )

        try container.mainContext.save()
    }
}
