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
import SessionServiceInterface
import SwiftData
import WordwrapNetworkService
import WordwrapPersistenceService

/// A repository protocol for managing Wordwrap data operations.
///
/// This protocol defines the interface for coordinating between network and persistence layers
/// to provide Wordwrap functionality. It handles fetching entries from remote sources,
/// managing local storage through SwiftData, and coordinating CRUD operations for Wordwrap entries.
///
/// The repository follows the repository pattern, abstracting data access and providing
/// a clean interface for higher-level components to interact with entry data. It automatically
/// manages the synchronization of entry data through streaming mechanisms and coordinates
/// local and remote operations for consistent data management.
public protocol WordwrapRepositoryProtocol: Sendable {

    /// The SwiftData model container used for querying entries.
    ///
    /// This container provides access to the persistence layer and can be used
    /// by SwiftUI views and other components that need to query or observe
    /// entry collection changes. The container maintains the local cache of
    /// entries for the authenticated user.
    var wordwrapContainer: ModelContainer { get }

    /// Fetches entries for the currently authenticated user's address.
    ///
    /// This method coordinates the fetching of entries by:
    /// 1. Verifying the user is authenticated
    /// 2. Getting the current user's address from session
    /// 3. Requesting all entries from the remote server for that address
    /// 4. The entries are automatically stored locally via the streaming mechanism
    ///
    /// The method will silently return if the user is not authenticated or
    /// no address is available in the session.
    ///
    /// - Throws: Network errors from the remote fetch operation.
    func fetchEntries() async throws

    /// Creates a new entry on the remote server for the specified address.
    ///
    /// This method coordinates the creation of an entry by:
    /// 1. Verifying the user is authenticated
    /// 2. Sending the entry creation request to the remote server for the specified address
    /// 3. Fetching the entry collection of the specified address to refresh local storage.
    ///    The refetch is best-effort: if it fails, the creation still succeeds.
    ///
    /// - Parameters:
    ///   - address: The address for which to create the entry.
    ///   - text: The text content of the entry.
    ///   - isPublished: Whether the entry is published (true) or saved as a draft (false).
    ///   - allowsReplies: Whether other users can reply to the entry.
    ///   - crossPostsToMastodon: Whether the entry is cross-posted to Mastodon.
    /// - Throws: `WordwrapRepositoryError.notLoggedIn` if the user is not authenticated,
    ///   or network, validation, or API errors if the creation request fails.
    func createEntry(
        address: String,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool
    ) async throws

    /// Updates an existing entry on the remote server for the specified address.
    ///
    /// This method coordinates the update of an entry by:
    /// 1. Verifying the user is authenticated
    /// 2. Sending the entry update request to the remote server for the specified address
    /// 3. Fetching the entry collection of the specified address to refresh local storage.
    ///    The refetch is best-effort: if it fails, the update still succeeds.
    ///
    /// - Parameters:
    ///   - address: The address that owns the entry.
    ///   - entry: The identifier of the entry to update.
    ///   - text: The text content of the entry.
    ///   - isPublished: Whether the entry is published (true) or saved as a draft (false).
    ///   - allowsReplies: Whether other users can reply to the entry.
    ///   - crossPostsToMastodon: Whether the entry is cross-posted to Mastodon, or `nil` to leave it unchanged.
    /// - Throws: `WordwrapRepositoryError.notLoggedIn` if the user is not authenticated,
    ///   or network, validation, or API errors if the update request fails.
    func updateEntry(
        address: String,
        entry: String,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool?
    ) async throws

    /// Deletes an entry from both remote server and local storage for the specified address.
    ///
    /// This method coordinates the deletion of an entry by:
    /// 1. Verifying the user is authenticated
    /// 2. Deleting the entry from the remote server for the specified address
    /// 3. Removing the entry from local storage
    ///
    /// The method handles both remote and local deletion to ensure data consistency.
    /// If the local deletion fails, an error is logged but the operation continues
    /// since the remote deletion was successful.
    ///
    /// - Parameters:
    ///   - address: The address that owns the entry.
    ///   - entry: The identifier of the entry to delete.
    /// - Throws: `WordwrapRepositoryError.notLoggedIn` if the user is not authenticated,
    ///   or network or authentication errors if the remote deletion fails.
    func deleteEntry(
        address: String,
        entry: String
    ) async throws
}

actor WordwrapRepository: WordwrapRepositoryProtocol {

    // MARK: - Properties

    nonisolated var wordwrapContainer: ModelContainer {
        persistenceService.container
    }

    private let networkService: any WordwrapNetworkServiceProtocol
    private let persistenceService: any WordwrapPersistenceServiceProtocol
    private let authSessionService: any AuthSessionServiceProtocol
    private let sessionService: any SessionServiceProtocol
    private var streamTask: Task<Void, Never>?

    // MARK: - Lifecycle

    init(
        networkService: any WordwrapNetworkServiceProtocol,
        persistenceService: WordwrapPersistenceServiceProtocol,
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

    func fetchEntries() async throws {
        guard
            await authSessionService.isLoggedIn,
            case let .address(current) = await sessionService.address
        else {
            return
        }

        try await networkService.fetchEntries(
            for: current
        )
    }

    func createEntry(
        address: String,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw WordwrapRepositoryError.notLoggedIn
        }

        try await networkService.createEntry(
            address: address,
            text: text,
            published: isPublished,
            allowReplies: allowsReplies,
            mastodon: crossPostsToMastodon
        )

        try? await networkService.fetchEntries(
            for: address
        )
    }

    func updateEntry(
        address: String,
        entry: String,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool?
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw WordwrapRepositoryError.notLoggedIn
        }

        try await networkService.updateEntry(
            address: address,
            entry: entry,
            text: text,
            published: isPublished,
            allowReplies: allowsReplies,
            mastodon: crossPostsToMastodon
        )

        try? await networkService.fetchEntries(
            for: address
        )
    }

    func deleteEntry(
        address: String,
        entry: String
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw WordwrapRepositoryError.notLoggedIn
        }

        try await networkService.deleteEntry(
            address: address,
            entry: entry
        )

        await MainActor.run {
            do {
                try persistenceService.deleteEntry(
                    address: address,
                    entry: entry
                )
            } catch {
                print("Failed to delete entry from persistence: \(error)")
            }
        }
    }

    // MARK: - Private

    private func setUpObservers() async {
        streamTask = Task { [weak self, networkService] in
            for await fetched in networkService.entriesStream() {
                guard !Task.isCancelled, let self else { break }

                guard await authSessionService.isLoggedIn else { continue }

                do {
                    let storableEntries = fetched.entries.map { entryResponse in
                        StorableWordwrapEntry(
                            address: fetched.address,
                            entryResponse: entryResponse
                        )
                    }
                    try await persistenceService.storeEntries(address: fetched.address, entries: storableEntries)
                } catch {
                    print("Failed to persist entries: \(error)")
                }
            }
        }
    }
}
