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
import NowRepository
import SessionServiceInterface
import SessionServiceTestSupport
import Testing

extension NowRepositoryTests {

    @Test(
        arguments: [(1, true), (0, false), (2, false)]
    )
    func `It should persist the now page the stream emits under the address it was fetched for`(
        listed: Int,
        expectedListed: Bool
    ) async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit(
            makeFetchedNowPage(address: "alice", content: "Reading", updated: 1_700_000_000, listed: listed)
        )

        await wait { (try? fetchNowPages(in: repository).count) == 1 }

        // Then
        let nowPage = try fetchNowPages(in: repository).first

        #expect(
            nowPage?.address == "alice",
            "It should store the now page under the address it was fetched for"
        )
        #expect(
            nowPage?.markdown == "Reading",
            "It should store the emitted content"
        )
        #expect(
            nowPage?.timestamp == 1_700_000_000,
            "It should store the update time as the timestamp"
        )
        #expect(
            nowPage?.listed == expectedListed,
            "It should only treat a listed value of exactly 1 as listed"
        )
        #expect(
            nowPage?.submitted == true,
            "It should mark the fetched now page as submitted"
        )
    }

    @Test
    func `It should store a now page that arrives late under the address it was fetched for`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit(makeFetchedNowPage(address: "alice", content: "Reading", updated: 1))
        await wait { (try? fetchNowPages(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit(makeFetchedNowPage(address: "alice", content: "Writing", updated: 2))

        await wait { (try? fetchNowPages(in: repository).count) == 2 }

        // Then
        let nowPages = try fetchNowPages(in: repository)

        #expect(
            nowPages.filter { $0.address == "alice" }.map(\.markdown).sorted() == ["Reading", "Writing"],
            "It should store the late now page under the address it was fetched for"
        )
        #expect(
            !nowPages.contains { $0.address == "bob" },
            "It should not store the late now page under the new session address"
        )
    }

    @Test
    func `It should skip the now pages the stream emits while logged out`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )

        networkService.emit(makeFetchedNowPage(address: "alice", content: "Reading", updated: 1))
        networkService.emit(makeFetchedNowPage(address: "alice", content: "Reading", updated: 1))
        await wait { authSessionService.isLoggedInReadCount >= 2 }

        // When
        await authSessionService.setAccessToken("token")
        networkService.emit(makeFetchedNowPage(address: "bob", content: "Writing", updated: 2))

        await wait { (try? fetchNowPages(in: repository).isEmpty) == false }

        // Then
        let nowPages = try fetchNowPages(in: repository)

        #expect(
            !nowPages.contains { $0.address == "alice" },
            "It should not store the now pages emitted while logged out"
        )
        #expect(
            nowPages.map { "\($0.address)/\($0.markdown)" } == ["bob/Writing"],
            "It should store the now page emitted after logging in"
        )
    }

    @Test
    func `It should store the now pages the stream emits even when the session has no address`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        networkService.emit(makeFetchedNowPage(address: "bob", content: "Writing", updated: 2))

        await wait { (try? fetchNowPages(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchNowPages(in: repository).map { "\($0.address)/\($0.markdown)" } == ["bob/Writing"],
            "It should store the now page under the address it was fetched for"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the network stream`() async throws {
        // Given
        let networkService = NowNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(
                networkService: networkService,
                persistenceService: persistenceService
            )
            weakRepository = repository as AnyObject

            networkService.emit(makeFetchedNowPage(address: "alice", content: "Reading", updated: 1))

            await wait { (try? fetchNowPages(in: repository).count) == 1 }

            #expect(
                try fetchNowPages(in: repository).count == 1,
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
