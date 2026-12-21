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
import PURLsPersistenceService
import PURLsRepository
import SessionServiceInterface
import SessionServiceTestSupport
import SwiftData
import Testing
@testable import PURLsNetworkService

@MainActor
struct PURLsRepositoryTests {

    @Test
    func `It should not fetch when logged out`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        try await repository.fetchPURLs()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test(arguments: Operation.mutations)
    func `It should throw without calling the network when changing a PURL while logged out`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        try persistenceService.storePURLs(
            address: "alice",
            purls: [makeStorablePURL(name: "blog", address: "alice")]
        )

        // When
        await #expect(
            throws: PURLsRepositoryError.notLoggedIn,
            "It should report that the user is logged out"
        ) {
            try await operation.perform(on: repository)
        }

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network"
        )
        #expect(
            try fetchPURLs(in: repository).map(\.name) == ["blog"],
            "It should not change the store"
        )
    }

    @Test
    func `It should forward the arguments when adding a PURL`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.addPURL(
            address: "bob",
            name: "blog",
            url: "https://example.com/blog"
        )

        // Then
        #expect(
            networkService.calls == [
                .addPURL(address: "bob", name: "blog", url: "https://example.com/blog")
            ],
            "It should forward the arguments once, without refetching"
        )
    }

    @Test
    func `It should not fetch without an address`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchPURLs()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should fetch the PURLs of the current address`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.fetchPURLs()

        // Then
        #expect(
            networkService.calls == [.fetchPURLs(address: "alice")],
            "It should fetch for the address in the session"
        )
    }

    @Test
    func `It should delete the PURL remotely and locally`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        try persistenceService.storePURLs(
            address: "bob",
            purls: [makeStorablePURL(name: "blog", address: "bob"), makeStorablePURL(name: "code", address: "bob")]
        )

        // When
        try await repository.deletePURL(address: "bob", name: "blog")

        // Then
        #expect(
            networkService.calls == [.deletePURL(address: "bob", name: "blog")],
            "It should forward the address and name"
        )
        #expect(
            try fetchPURLs(in: repository).map(\.name) == ["code"],
            "It should remove the deleted PURL from the store"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should propagate the network error and leave the store untouched when a call fails`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock(failingMethods: [operation.expectedCall.method])
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        try persistenceService.storePURLs(
            address: "alice",
            purls: [makeStorablePURL(name: "blog", address: "alice")]
        )

        // When
        await #expect(
            throws: PURLsNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await operation.perform(on: repository)
        }

        // Then
        #expect(
            networkService.calls == [operation.expectedCall],
            "It should send the failing call once and nothing after it"
        )
        #expect(
            try fetchPURLs(in: repository).map(\.name) == ["blog"],
            "It should not change the store, so a failed deletion keeps the local PURL"
        )
    }
}

// MARK: - Operation

extension PURLsRepositoryTests {

    enum Operation: CaseIterable, Sendable {

        case fetch
        case add
        case delete

        static let mutations: [Operation] = [.add, .delete]

        var expectedCall: PURLsNetworkServiceProtocolMock.Call {
            switch self {
            case .fetch:
                .fetchPURLs(address: "alice")
            case .add:
                .addPURL(address: "alice", name: "code", url: "https://example.com/code")
            case .delete:
                .deletePURL(address: "alice", name: "blog")
            }
        }

        func perform(
            on repository: any PURLsRepositoryProtocol
        ) async throws {
            switch self {
            case .fetch:
                try await repository.fetchPURLs()
            case .add:
                try await repository.addPURL(
                    address: "alice",
                    name: "code",
                    url: "https://example.com/code"
                )
            case .delete:
                try await repository.deletePURL(address: "alice", name: "blog")
            }
        }
    }
}

// MARK: - Builders

extension PURLsRepositoryTests {

    func makeRepository(
        networkService: PURLsNetworkServiceProtocolMock,
        persistenceService: (any PURLsPersistenceServiceProtocol)? = nil,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice"))
    ) -> any PURLsRepositoryProtocol {
        PURLsRepositoryFactory().makePURLsRepository(
            networkService: networkService,
            persistenceService: persistenceService ?? makePersistenceService(),
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    func makePersistenceService() -> any PURLsPersistenceServiceProtocol {
        PURLsPersistenceServiceFactory().makePURLsPersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )
    }

    func makeFetchedPURLs(
        address: String,
        names: [String]
    ) -> FetchedPURLs {
        FetchedPURLs(
            address: address,
            purls: names.map { name in
                PURLResponse(
                    name: name,
                    url: URL(string: "https://example.com/\(name)")!
                )
            }
        )
    }

    func makeStorablePURL(
        name: String,
        address: String
    ) -> StorablePURL {
        StorablePURL(
            name: name,
            url: URL(string: "https://example.com/\(name)")!,
            address: address
        )
    }

    func fetchPURLs(
        in repository: any PURLsRepositoryProtocol
    ) throws -> [PURL] {
        try repository.purlsContainer.mainContext.fetch(
            FetchDescriptor<PURL>.makeDefault()
        )
    }
}

// swiftlint:enable identifier_name
