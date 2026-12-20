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
import NowNetworkService
import NowPersistenceService
import SessionServiceInterface
import SwiftData

/// A repository protocol for managing /now page data operations.
///
/// This protocol defines the interface for coordinating between network and persistence layers
/// to provide /now page management functionality. It handles fetching /now pages from remote
/// sources, managing local storage through SwiftData, and coordinating updates to personal
/// status content.
///
/// The /now page is a concept from nownownow.com where people share what they're currently
/// focused on in their lives. The repository follows the repository pattern, abstracting
/// data access and providing a clean interface for higher-level components to interact
/// with /now page data. It automatically manages the synchronization of /now page content
/// through streaming mechanisms.
public protocol NowRepositoryProtocol: Sendable {

    /// The SwiftData model container used for querying /now pages.
    ///
    /// This container provides access to the persistence layer and can be used
    /// by SwiftUI views and other components that need to query or observe
    /// /now page changes. The container maintains a limited history of /now page
    /// versions for the authenticated user.
    var nowContainer: ModelContainer { get }

    /// Fetches the current /now page for the authenticated user's address.
    ///
    /// This method coordinates between the network and persistence layers to:
    /// 1. Verify the user is authenticated
    /// 2. Get the current user's address from session
    /// 3. Request the latest /now page content from the remote server
    /// 4. The content is automatically stored locally via the streaming mechanism
    ///
    /// The method will silently return if the user is not authenticated or
    /// no address is available in the session.
    ///
    /// - Throws: Network errors from the remote fetch operation.
    func fetchNowPage() async throws

    /// Updates the /now page content for the specified address.
    ///
    /// This method coordinates a complete update cycle:
    /// 1. Verify the user is authenticated
    /// 2. Upload the new content to the remote server for the specified address with visibility settings
    /// 3. Fetch the updated content of the same address to get the new timestamp
    /// 4. Store the updated content locally via the streaming mechanism
    ///
    /// The fetch after the upload is best-effort: if it fails, the update still succeeds
    /// and the stored content catches up on the next fetch.
    ///
    /// - Parameters:
    ///   - address: The address for which to update the /now page content.
    ///   - content: The new markdown content for the /now page.
    ///   - isListed: Whether the /now page should be visible in public directories.
    /// - Throws: `NowRepositoryError.notLoggedIn` if the user is not authenticated,
    ///   or network errors from the remote update.
    func updateNowPage(
        address: String,
        content: String,
        isListed: Bool
    ) async throws
}

actor NowRepository: NowRepositoryProtocol {

    // MARK: - Properties

    nonisolated var nowContainer: ModelContainer {
        persistenceService.container
    }

    private let networkService: NowNetworkServiceProtocol
    private let persistenceService: any NowPersistenceServiceProtocol
    private let authSessionService: any AuthSessionServiceProtocol
    private let sessionService: any SessionServiceProtocol
    private var streamTask: Task<Void, Never>?

    // MARK: - Lifecycle

    init(
        networkService: NowNetworkServiceProtocol,
        persistenceService: NowPersistenceServiceProtocol,
        authSessionService: any AuthSessionServiceProtocol,
        sessionService: any SessionServiceProtocol
    ) {
        self.networkService = networkService
        self.persistenceService = persistenceService
        self.authSessionService = authSessionService
        self.sessionService = sessionService

        Task {
            await startNowPageSync()
        }
    }

    deinit {
        streamTask?.cancel()
    }

    // MARK: - Public

    func fetchNowPage() async throws {
        guard
            await authSessionService.isLoggedIn,
            case let .address(current) = await sessionService.address
        else {
            return
        }

        try await networkService.fetchNowPage(
            for: current
        )
    }

    func updateNowPage(
        address: String,
        content: String,
        isListed: Bool
    ) async throws {
        guard await authSessionService.isLoggedIn else {
            throw NowRepositoryError.notLoggedIn
        }

        try await networkService.updateNowPage(
            address: address,
            content: content,
            listed: isListed
        )

        try? await networkService.fetchNowPage(
            for: address
        )
    }

    // MARK: - Private

    private func startNowPageSync() {
        streamTask = Task { [weak self, networkService] in
            for await fetched in networkService.nowStream() {
                guard !Task.isCancelled, let self else { break }

                guard await authSessionService.isLoggedIn else { continue }

                do {
                    let storableNow = StorableNow(
                        address: fetched.address,
                        nowResponse: fetched.nowPage
                    )

                    try await persistenceService.storeNowPage(nowPage: storableNow)
                } catch {
                    print("Failed to persist Now page: \(error)")
                }
            }
        }
    }
}
