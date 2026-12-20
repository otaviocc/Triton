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
import PURLsNetworkService
import PURLsPersistenceService
import SessionServiceInterface
import SwiftData

/// A repository protocol for managing Permanent URL (PURL) data operations.
///
/// This protocol defines the interface for coordinating between network and persistence layers
/// to provide PURL management functionality. It handles fetching PURLs from remote sources,
/// managing local storage through SwiftData, and coordinating CRUD operations for permanent URLs.
///
/// The repository follows the repository pattern, abstracting data access and providing
/// a clean interface for higher-level components to interact with PURL data. It automatically
/// manages the synchronization of PURL data through streaming mechanisms and coordinates
/// local and remote operations for consistent data management.
public protocol PURLsRepositoryProtocol: Sendable {

    /// The SwiftData model container used for querying PURLs.
    ///
    /// This container provides access to the persistence layer and can be used
    /// by SwiftUI views and other components that need to query or observe
    /// PURL collection changes. The container maintains the local cache of
    /// PURLs for the authenticated user.
    var purlsContainer: ModelContainer { get }

    /// Fetches PURLs for the currently authenticated user's address.
    ///
    /// This method coordinates the fetching of PURLs by:
    /// 1. Verifying the user is authenticated
    /// 2. Getting the current user's address from session
    /// 3. Requesting all PURLs from the remote server for that address
    /// 4. The PURLs are automatically stored locally via the streaming mechanism
    ///
    /// The method will silently return if the user is not authenticated or
    /// no address is available in the session.
    ///
    /// - Throws: Network errors from the remote fetch operation.
    func fetchPURLs() async throws

    /// Creates a new PURL on the remote server.
    ///
    /// This method coordinates the creation of a new PURL by:
    /// 1. Verifying the user is authenticated
    /// 2. Sending the PURL creation request to the remote server
    /// 3. The updated PURL collection is fetched and stored locally via the network
    ///    service's best-effort refresh, which does not fail the creation
    ///
    /// The PURL name must be unique within the address and will serve as the
    /// permanent identifier for the redirect URL.
    ///
    /// - Parameters:
    ///   - address: The address where the PURL should be created.
    ///   - name: The unique name/identifier for the new PURL.
    ///   - url: The target URL that the PURL should redirect to.
    /// - Throws: `PURLsRepositoryError.notLoggedIn` if the user is not authenticated,
    ///   or network, validation, or API errors if the creation fails.
    func addPURL(
        address: String,
        name: String,
        url: String
    ) async throws

    /// Deletes a PURL from both remote server and local storage for the specified address.
    ///
    /// This method coordinates the deletion of a PURL by:
    /// 1. Verifying the user is authenticated
    /// 2. Deleting the PURL from the remote server for the specified address
    /// 3. Removing the PURL from local storage
    ///
    /// The method handles both remote and local deletion to ensure data consistency.
    /// If the local deletion fails, an error is logged but the operation continues
    /// since the remote deletion was successful.
    ///
    /// - Parameters:
    ///   - address: The address that owns the PURL.
    ///   - name: The name/identifier of the PURL to delete.
    /// - Throws: `PURLsRepositoryError.notLoggedIn` if the user is not authenticated,
    ///   or network or authentication errors if the remote deletion fails.
    func deletePURL(
        address: String,
        name: String
    ) async throws
}

actor PURLsRepository: PURLsRepositoryProtocol {

    // MARK: - Properties

    nonisolated var purlsContainer: ModelContainer {
        persistenceService.container
    }

    private let networkService: any PURLsNetworkServiceProtocol
    private let persistenceService: any PURLsPersistenceServiceProtocol
    private let authSessionService: any AuthSessionServiceProtocol
    private let sessionService: any SessionServiceProtocol
    private var streamTask: Task<Void, Never>?

    // MARK: - Lifecycle

    init(
        networkService: any PURLsNetworkServiceProtocol,
        persistenceService: PURLsPersistenceServiceProtocol,
        authSessionService: any AuthSessionServiceProtocol,
        sessionService: any SessionServiceProtocol
    ) {
        self.networkService = networkService
        self.persistenceService = persistenceService
        self.authSessionService = authSessionService
        self.sessionService = sessionService

        Task {
            await startPURLsSync()
        }
    }

    deinit {
        streamTask?.cancel()
    }

    // MARK: - Public

    func fetchPURLs() async throws {
        guard
            await authSessionService.isLoggedIn,
            case let .address(current) = await sessionService.address
        else {
            return
        }

        try await networkService.fetchPURLs(
            for: current
        )
    }

    func addPURL(
        address: String,
        name: String,
        url: String
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw PURLsRepositoryError.notLoggedIn
        }

        try await networkService.addPURL(
            address: address,
            name: name,
            url: url
        )
    }

    func deletePURL(
        address: String,
        name: String
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw PURLsRepositoryError.notLoggedIn
        }

        try await networkService.deletePURL(
            address: address,
            name: name
        )

        do {
            try await persistenceService.deletePURL(
                address: address,
                name: name
            )
        } catch {
            print("Failed to delete PURL from persistence: \(error)")
        }
    }

    // MARK: - Private

    private func startPURLsSync() {
        streamTask = Task { [weak self, networkService] in
            for await fetched in networkService.purlsStream() {
                guard !Task.isCancelled, let self else { break }

                guard await authSessionService.isLoggedIn else { continue }

                do {
                    let storablePurls = fetched.purls.map { purlResponse in
                        StorablePURL(
                            address: fetched.address,
                            purlResponse: purlResponse
                        )
                    }
                    try await persistenceService.storePURLs(address: fetched.address, purls: storablePurls)
                } catch {
                    print("Failed to persist PURLs: \(error)")
                }
            }
        }
    }
}
