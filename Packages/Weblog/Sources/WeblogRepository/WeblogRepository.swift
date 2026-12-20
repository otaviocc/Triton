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
import SessionServiceInterface
import SwiftData
import WeblogNetworkService
import WeblogPersistenceService

/// A repository protocol for managing weblog entries data operations.
///
/// This protocol defines the interface for coordinating between network and persistence layers
/// to provide weblog entries data. It handles fetching entries from remote sources and
/// managing local storage through SwiftData.
///
/// The repository follows the repository pattern, abstracting data access and providing
/// a clean interface for higher-level components to interact with weblog data.
public protocol WeblogRepositoryProtocol: Sendable {

    /// The SwiftData model container used for querying weblog entries.
    ///
    /// This container provides access to the persistence layer and can be used
    /// by SwiftUI views and other components that need to query or observe
    /// weblog entries data changes.
    var entriesContainer: ModelContainer { get }

    /// Fetches weblog entries for the currently authenticated user's address.
    ///
    /// This method coordinates between the network and persistence layers to:
    /// 1. Verify the user is authenticated
    /// 2. Get the current user's address from session
    /// 3. Fetch entries from the remote server
    /// 4. Store the fetched entries in local persistence
    /// 5. Remove any entries that are no longer available remotely
    ///
    /// The method will silently return if the user is not authenticated or
    /// no address is available in the session.
    ///
    /// - Throws: Network errors from the remote fetch operation or persistence errors
    ///           from the local storage operations.
    func fetchEntries() async throws

    /// Creates a new weblog entry or updates an existing one for the specified address.
    ///
    /// This method determines whether to create a new entry or update an existing one
    /// based on the presence of an entry ID, then refreshes the stored entries:
    /// 1. Validates the user is authenticated
    /// 2. Creates the entry (when entryID is nil) or updates it (when entryID is provided)
    ///    via network service for the specified address
    /// 3. Fetches the entries of the specified address and stores them in local persistence.
    ///    The refetch is best-effort: if it fails, the method still succeeds and the entries
    ///    catch up on the next fetch
    ///
    /// - Parameters:
    ///   - address: The address for which to create or update the weblog entry.
    ///   - entryID: The unique identifier of the entry to update. If nil, creates a new entry.
    ///   - body: The content body of the weblog entry in markdown format
    ///   - status: The publication status of the entry (e.g., "Draft", "Live", "Feed Only", "Web Only", "Unlisted")
    ///   - tags: An array of tags associated with the entry
    ///   - date: The publication date for the entry
    /// - Throws: `WeblogRepositoryError.notLoggedIn` if the user is not authenticated,
    ///   or network errors if the creation or update request fails.
    func createOrUpdateEntry(
        address: String,
        entryID: String?,
        body: String,
        status: String,
        tags: [String],
        date: Date
    ) async throws

    /// Deletes a weblog entry on the server for the specified address.
    ///
    /// This method deletes the entry via the network service for the specified address,
    /// then fetches the entries of that address and stores them in local persistence,
    /// which is how the deleted entry leaves the local store. The refetch is best-effort:
    /// if it fails, the method still succeeds and the entries catch up on the next fetch.
    ///
    /// - Parameters:
    ///   - address: The address that owns the weblog entry.
    ///   - entryID: The unique identifier of the weblog entry to delete
    /// - Throws: `WeblogRepositoryError.notLoggedIn` if the user is not authenticated,
    ///   or network errors if the server deletion fails.
    func deleteEntry(
        address: String,
        entryID: String
    ) async throws
}

actor WeblogRepository: WeblogRepositoryProtocol {

    // MARK: - Properties

    nonisolated var entriesContainer: ModelContainer {
        persistenceService.container
    }

    private let networkService: any WeblogNetworkServiceProtocol
    private let persistenceService: any WeblogPersistenceServiceProtocol
    private let authSessionService: any AuthSessionServiceProtocol
    private let sessionService: any SessionServiceProtocol

    // MARK: - Lifecycle

    init(
        networkService: any WeblogNetworkServiceProtocol,
        persistenceService: any WeblogPersistenceServiceProtocol,
        authSessionService: any AuthSessionServiceProtocol,
        sessionService: any SessionServiceProtocol
    ) {
        self.networkService = networkService
        self.persistenceService = persistenceService
        self.authSessionService = authSessionService
        self.sessionService = sessionService
    }

    // MARK: - Public

    func fetchEntries() async throws {
        guard
            await authSessionService.isLoggedIn,
            case let .address(current) = await sessionService.address
        else {
            return
        }

        try await fetchEntries(
            for: current
        )
    }

    func createOrUpdateEntry(
        address: String,
        entryID: String? = nil,
        body: String,
        status: String,
        tags: [String],
        date: Date
    ) async throws {
        if let entryID {
            try await updateEntry(
                address: address,
                entryID: entryID,
                body: body,
                status: status,
                tags: tags,
                date: date
            )
        } else {
            try await createEntry(
                address: address,
                body: body,
                status: status,
                tags: tags,
                date: date
            )
        }
    }

    // MARK: - Private

    private func fetchEntries(
        for address: String
    ) async throws {
        let entries = try await networkService.fetchWeblogEntries(
            for: address
        )

        let storableEntries = entries.map(StorableEntry.init)

        try await persistenceService.storeEntries(
            address: address,
            entries: storableEntries
        )
    }

    private func createEntry(
        address: String,
        body: String,
        status: String,
        tags: [String],
        date: Date
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw WeblogRepositoryError.notLoggedIn
        }

        _ = try await networkService.createWeblogEntry(
            address: address,
            content: body,
            status: status,
            tags: tags,
            date: date
        )

        try? await fetchEntries(
            for: address
        )
    }

    private func updateEntry(
        address: String,
        entryID: String,
        body: String,
        status: String,
        tags: [String],
        date: Date
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw WeblogRepositoryError.notLoggedIn
        }

        _ = try await networkService.updateWeblogEntry(
            address: address,
            entryID: entryID,
            content: body,
            status: status,
            tags: tags,
            date: date
        )

        try? await fetchEntries(
            for: address
        )
    }

    func deleteEntry(
        address: String,
        entryID: String
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw WeblogRepositoryError.notLoggedIn
        }

        try await networkService.deleteWeblogEntry(
            address: address,
            entryID: entryID
        )

        try? await fetchEntries(
            for: address
        )
    }
}
