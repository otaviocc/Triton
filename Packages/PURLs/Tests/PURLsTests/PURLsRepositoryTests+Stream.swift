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
import Testing
@testable import PURLsNetworkService

extension PURLsRepositoryTests {

    @Test
    func `It should persist the lists the stream emits under the address they were fetched for`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit(makeFetchedPURLs(address: "bob", names: ["blog", "code"]))

        await wait { (try? fetchPURLs(in: repository).count) == 2 }

        // Then
        let purls = try fetchPURLs(in: repository)

        #expect(
            purls.map(\.name) == ["blog", "code"],
            "It should store every emitted PURL"
        )
        #expect(
            purls.allSatisfy { $0.address == "bob" },
            "It should store the PURLs under the address they were fetched for, not the session address"
        )
    }

    @Test
    func `It should store a list that arrives late under the address it was fetched for`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit(makeFetchedPURLs(address: "alice", names: ["blog"]))
        await wait { (try? fetchPURLs(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit(makeFetchedPURLs(address: "alice", names: ["blog", "code"]))

        await wait { (try? fetchPURLs(in: repository).count) == 2 }

        // Then
        let purls = try fetchPURLs(in: repository)

        #expect(
            purls.filter { $0.address == "alice" }.map(\.name) == ["blog", "code"],
            "It should store the late list under the address it was fetched for"
        )
        #expect(
            !purls.contains { $0.address == "bob" },
            "It should not store the late list under the new session address"
        )
    }

    @Test
    func `It should skip the lists the stream emits while logged out`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )

        networkService.emit(makeFetchedPURLs(address: "alice", names: ["blog"]))
        networkService.emit(makeFetchedPURLs(address: "alice", names: ["blog"]))
        await wait { authSessionService.isLoggedInReadCount >= 2 }

        // When
        await authSessionService.setAccessToken("token")
        networkService.emit(makeFetchedPURLs(address: "bob", names: ["code"]))

        await wait { (try? fetchPURLs(in: repository).isEmpty) == false }

        // Then
        let purls = try fetchPURLs(in: repository)

        #expect(
            !purls.contains { $0.address == "alice" },
            "It should not store the lists emitted while logged out"
        )
        #expect(
            purls.map { "\($0.address)/\($0.name)" } == ["bob/code"],
            "It should store the list emitted after logging in"
        )
    }

    @Test
    func `It should store the lists the stream emits even when the session has no address`() async throws {
        // Given
        let networkService = PURLsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        networkService.emit(makeFetchedPURLs(address: "bob", names: ["code"]))

        await wait { (try? fetchPURLs(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchPURLs(in: repository).map { "\($0.address)/\($0.name)" } == ["bob/code"],
            "It should store the list under the address it was fetched for"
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

            networkService.emit(makeFetchedPURLs(address: "alice", names: ["blog"]))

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

// swiftlint:enable identifier_name
