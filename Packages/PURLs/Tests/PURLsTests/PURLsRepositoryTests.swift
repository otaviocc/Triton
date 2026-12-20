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

import Foundation
import PURLsPersistenceService
import PURLsRepository
import SessionServiceInterface
import SwiftData
import Testing
@testable import PURLsNetworkService

@MainActor
struct PURLsRepositoryTests {

    @Test
    func `It should neither fetch nor delete when logged out`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        try await repository.fetchPURLs()
        try await repository.deletePURL(address: "alice", name: "blog")

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should forward the arguments when adding a PURL, even when logged out`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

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
            "It should forward the arguments once, leaving the refetch to the network service and not checking the login state"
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

    @Test
    func `It should propagate the network error when fetching fails`() async {
        // Given
        let repository = makeRepository(
            networkService: PURLsNetworkServiceProtocolMock(shouldFail: true)
        )

        // When
        let fetch = { try await repository.fetchPURLs() }

        // Then
        await #expect(
            throws: PURLsNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await fetch()
        }
    }

    @Test
    func `It should keep the local PURL when the remote deletion fails`() async throws {
        // Given
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: PURLsNetworkServiceProtocolMock(shouldFail: true),
            persistenceService: persistenceService
        )

        try persistenceService.storePURLs(
            address: "bob",
            purls: [makeStorablePURL(name: "blog", address: "bob")]
        )

        // When
        await #expect(
            throws: PURLsNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.deletePURL(address: "bob", name: "blog")
        }

        // Then
        #expect(
            try fetchPURLs(in: repository).map(\.name) == ["blog"],
            "It should not delete the PURL locally"
        )
    }

    @Test
    func `It should persist the lists the stream emits for the current address`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit([makePURLResponse(name: "blog"), makePURLResponse(name: "code")])

        await wait { (try? fetchPURLs(in: repository).count) == 2 }

        // Then
        let purls = try fetchPURLs(in: repository)

        #expect(
            purls.map(\.name) == ["blog", "code"],
            "It should store every emitted PURL"
        )
        #expect(
            purls.allSatisfy { $0.address == "alice" },
            "It should store the PURLs under the current address"
        )
    }

    @Test
    func `It should store each list under the session address at the moment it arrives`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit([makePURLResponse(name: "blog")])
        await wait { (try? fetchPURLs(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit([makePURLResponse(name: "code")])

        await wait { (try? fetchPURLs(in: repository).contains { $0.address == "bob" }) == true }

        // Then
        let purls = try fetchPURLs(in: repository)

        #expect(
            purls.filter { $0.address == "alice" }.map(\.name) == ["blog"],
            "It should keep the first list under the address it arrived for"
        )
        #expect(
            purls.filter { $0.address == "bob" }.map(\.name) == ["code"],
            "It should store the second list under the new address"
        )
    }

    @Test
    func `It should skip the lists the stream emits while logged out`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService,
            sessionService: sessionService
        )

        networkService.emit([makePURLResponse(name: "blog")])
        await wait { authSessionService.isLoggedInReadCount >= 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        await authSessionService.setAccessToken("token")
        networkService.emit([makePURLResponse(name: "code")])

        await wait { (try? fetchPURLs(in: repository).isEmpty) == false }

        // Then
        let purls = try fetchPURLs(in: repository)

        #expect(
            !purls.contains { $0.address == "alice" },
            "It should not store the list emitted while logged out"
        )
        #expect(
            purls.map(\.name) == ["code"],
            "It should store the list emitted after logging in"
        )
    }

    @Test
    func `It should skip the lists the stream emits without an address`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .notSet)
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit([makePURLResponse(name: "blog")])
        await wait { sessionService.addressReadCount >= 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit([makePURLResponse(name: "code")])

        await wait { (try? fetchPURLs(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchPURLs(in: repository).map { "\($0.address)/\($0.name)" } == ["bob/code"],
            "It should only store the list emitted once an address is set"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the network stream`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(
                networkService: networkService,
                persistenceService: persistenceService
            )
            weakRepository = repository as AnyObject

            networkService.emit([makePURLResponse(name: "blog")])

            await wait { (try? fetchPURLs(in: repository).count) == 1 }

            #expect(
                try fetchPURLs(in: repository).count == 1,
                "It should be observing the network stream"
            )
        }

        // When
        await wait { weakRepository == nil }

        // Then
        #expect(
            weakRepository == nil,
            "It should not be kept alive by its observation task"
        )
    }
}

// MARK: - Private

private extension PURLsRepositoryTests {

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

    func makePURLResponse(
        name: String
    ) -> PURLResponse {
        PURLResponse(
            name: name,
            url: URL(string: "https://example.com/\(name)")!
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
