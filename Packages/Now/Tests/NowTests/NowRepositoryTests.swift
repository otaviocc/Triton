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

// swiftlint:disable identifier_name

import AuthSessionServiceTestSupport
import Foundation
import NowNetworkService
import NowPersistenceService
import NowRepository
import SessionServiceInterface
import SessionServiceTestSupport
import SwiftData
import Testing

@MainActor
struct NowRepositoryTests {

    @Test
    func `It should not fetch when logged out`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        try await repository.fetchNowPage()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should throw without calling the network when updating while logged out`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        await #expect(
            throws: NowRepositoryError.notLoggedIn,
            "It should report that the user is logged out"
        ) {
            try await repository.updateNowPage(address: "alice", content: "Writing", isListed: true)
        }

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network"
        )
        #expect(
            try fetchNowPages(in: repository).isEmpty,
            "It should not change the store"
        )
    }

    @Test
    func `It should not fetch without an address`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchNowPage()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should fetch the now page of the current address`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.fetchNowPage()

        // Then
        #expect(
            networkService.calls == [.fetchNowPage(address: "alice")],
            "It should fetch for the address in the session"
        )
    }

    @Test(
        arguments: [true, false]
    )
    func `It should update the given address and then refetch that address`(
        isListed: Bool
    ) async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.updateNowPage(address: "bob", content: "Writing", isListed: isListed)

        // Then
        #expect(
            networkService.calls == [
                .updateNowPage(address: "bob", content: "Writing", listed: isListed),
                .fetchNowPage(address: "bob")
            ],
            "It should forward the arguments, then refetch the updated address rather than the one in the session"
        )
    }

    @Test
    func `It should update and refetch the given address even when the session has no address`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.updateNowPage(address: "bob", content: "Writing", isListed: true)

        // Then
        #expect(
            networkService.calls == [
                .updateNowPage(address: "bob", content: "Writing", listed: true),
                .fetchNowPage(address: "bob")
            ],
            "It should update the given address and refetch it without reading the session"
        )
    }

    @Test
    func `It should propagate the network error when fetching fails`() async {
        // Given
        let repository = makeRepository(
            networkService: NowNetworkServiceProtocolMock(failingMethods: [.fetchNowPage])
        )

        // When
        let fetch = { try await repository.fetchNowPage() }

        // Then
        await #expect(
            throws: NowNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await fetch()
        }
    }

    @Test
    func `It should propagate the network error and not refetch when updating fails`() async {
        // Given
        let networkService = NowNetworkServiceProtocolMock(failingMethods: [.updateNowPage])
        let repository = makeRepository(networkService: networkService)

        // When
        await #expect(
            throws: NowNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.updateNowPage(address: "alice", content: "Writing", isListed: true)
        }

        // Then
        #expect(
            networkService.calls == [.updateNowPage(address: "alice", content: "Writing", listed: true)],
            "It should not refetch after the failed update"
        )
    }

    @Test
    func `It should succeed when the refetch fails after a successful update`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock(failingMethods: [.fetchNowPage])
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.updateNowPage(address: "bob", content: "Writing", isListed: false)

        // Then
        #expect(
            networkService.calls == [
                .updateNowPage(address: "bob", content: "Writing", listed: false),
                .fetchNowPage(address: "bob")
            ],
            "It should have sent the update before the failing refetch"
        )
        #expect(
            try fetchNowPages(in: repository).isEmpty,
            "It should not store the updated content"
        )
    }
}

// MARK: - Builders

extension NowRepositoryTests {

    func makeRepository(
        networkService: NowNetworkServiceProtocolMock,
        persistenceService: (any NowPersistenceServiceProtocol)? = nil,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice"))
    ) -> any NowRepositoryProtocol {
        NowRepositoryFactory().makeNowRepository(
            networkService: networkService,
            persistenceService: persistenceService ?? makePersistenceService(),
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    func makePersistenceService() -> any NowPersistenceServiceProtocol {
        NowPersistenceServiceFactory().makeNowPersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )
    }

    func makeFetchedNowPage(
        address: String,
        content: String,
        updated: Int,
        listed: Int = 1
    ) -> FetchedNowPage {
        FetchedNowPage(
            address: address,
            nowPage: NowResponse(
                markdownContent: content,
                updated: updated,
                listed: listed
            )
        )
    }

    func fetchNowPages(
        in repository: any NowRepositoryProtocol
    ) throws -> [Now] {
        try repository.nowContainer.mainContext.fetch(
            FetchDescriptor<Now>.makeDefault()
        )
    }
}

// swiftlint:enable identifier_name
