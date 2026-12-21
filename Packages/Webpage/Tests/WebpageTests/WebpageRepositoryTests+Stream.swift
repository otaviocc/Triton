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
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
import WebpageNetworkService
import WebpageRepository

extension WebpageRepositoryTests {

    @Test
    func `It should persist the webpages the stream emits under the address they were fetched for`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit(makeFetchedWebpage(address: "alice", content: "# Hello", timestamp: 100))

        await wait { (try? fetchWebpages(in: repository).count) == 1 }

        // Then
        let webpages = try fetchWebpages(in: repository)

        #expect(
            webpages.map(\.markdown) == ["# Hello"],
            "It should store the emitted content"
        )
        #expect(
            webpages.map(\.timestamp) == [100],
            "It should store the emitted timestamp"
        )
        #expect(
            webpages.map(\.address) == ["alice"],
            "It should store the webpage under the address it was fetched for"
        )
    }

    @Test
    func `It should store a webpage that arrives late under the address it was fetched for`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit(makeFetchedWebpage(address: "alice", content: "# Alice", timestamp: 100))
        await wait { (try? fetchWebpages(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit(makeFetchedWebpage(address: "alice", content: "# Alice again", timestamp: 200))

        await wait { (try? fetchWebpages(in: repository).count) == 2 }

        // Then
        let webpages = try fetchWebpages(in: repository)

        #expect(
            webpages.filter { $0.address == "alice" }.map(\.markdown).sorted() == ["# Alice", "# Alice again"],
            "It should store the late webpage under the address it was fetched for"
        )
        #expect(
            !webpages.contains { $0.address == "bob" },
            "It should not store the late webpage under the new session address"
        )
    }

    @Test
    func `It should skip the webpages the stream emits while logged out`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )

        networkService.emit(makeFetchedWebpage(address: "alice", content: "# Logged out", timestamp: 100))
        networkService.emit(makeFetchedWebpage(address: "alice", content: "# Logged out", timestamp: 150))
        await wait { authSessionService.isLoggedInReadCount >= 2 }

        // When
        await authSessionService.setAccessToken("token")
        networkService.emit(makeFetchedWebpage(address: "bob", content: "# Logged in", timestamp: 200))

        await wait { (try? fetchWebpages(in: repository).isEmpty) == false }

        // Then
        let webpages = try fetchWebpages(in: repository)

        #expect(
            !webpages.contains { $0.address == "alice" },
            "It should not store the webpages emitted while logged out"
        )
        #expect(
            webpages.map { "\($0.address)/\($0.markdown)" } == ["bob/# Logged in"],
            "It should store the webpage emitted after logging in"
        )
    }

    @Test
    func `It should store the webpages the stream emits even when the session has no address`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        networkService.emit(makeFetchedWebpage(address: "bob", content: "# Bob", timestamp: 200))

        await wait { (try? fetchWebpages(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchWebpages(in: repository).map { "\($0.address)/\($0.markdown)" } == ["bob/# Bob"],
            "It should store the webpage under the address it was fetched for"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the network stream`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(
                networkService: networkService,
                persistenceService: persistenceService
            )
            weakRepository = repository as AnyObject

            networkService.emit(makeFetchedWebpage(address: "alice", content: "# Hello", timestamp: 100))

            await wait { (try? fetchWebpages(in: repository).count) == 1 }

            #expect(
                try fetchWebpages(in: repository).count == 1,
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
