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
import SessionServiceInterface
import SwiftData
import Testing
import WebpageNetworkService
import WebpagePersistenceService
import WebpageRepository

@MainActor
struct WebpageRepositoryTests {

    @Test
    func `It should neither fetch nor publish when logged out`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        try await repository.fetchWebpage()
        try await repository.updateWebpage(address: "alice", content: "# Hello")

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should not fetch without an address`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchWebpage()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should publish without an address but skip the refetch`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.updateWebpage(address: "bob", content: "# Hello")

        // Then
        #expect(
            networkService.calls == [.updateWebpage(address: "bob", content: "# Hello")],
            "It should publish to the given address and only skip the refetch, which needs a session address"
        )
    }

    @Test
    func `It should fetch the webpage of the current address`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.fetchWebpage()

        // Then
        #expect(
            networkService.calls == [.fetchWebpage(address: "alice")],
            "It should fetch for the address in the session"
        )
    }

    @Test
    func `It should publish to the given address and then refetch the current address`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.updateWebpage(address: "bob", content: "# Hello")

        // Then
        #expect(
            networkService.calls == [
                .updateWebpage(address: "bob", content: "# Hello"),
                .fetchWebpage(address: "alice")
            ],
            "It should forward the address and content, then refetch for the address in the session"
        )
    }

    @Test
    func `It should propagate the network error when fetching fails`() async {
        // Given
        let repository = makeRepository(
            networkService: WebpageNetworkServiceProtocolMock(shouldFail: true)
        )

        // When
        let fetch = { try await repository.fetchWebpage() }

        // Then
        await #expect(
            throws: WebpageNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await fetch()
        }
    }

    @Test
    func `It should propagate the network error and not refetch when publishing fails`() async {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock(shouldFail: true)
        let repository = makeRepository(networkService: networkService)

        // When
        await #expect(
            throws: WebpageNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.updateWebpage(address: "alice", content: "# Hello")
        }

        // Then
        #expect(
            networkService.calls == [.updateWebpage(address: "alice", content: "# Hello")],
            "It should not refetch after the failed publish"
        )
    }

    @Test
    func `It should persist the webpages the stream emits for the current address`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit(WebResponse(markdownContent: "# Hello", timestamp: 100))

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
            "It should store the webpage under the current address"
        )
    }

    @Test
    func `It should store each webpage under the session address at the moment it arrives`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit(WebResponse(markdownContent: "# Alice", timestamp: 100))
        await wait { (try? fetchWebpages(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit(WebResponse(markdownContent: "# Bob", timestamp: 200))

        await wait { (try? fetchWebpages(in: repository).contains { $0.address == "bob" }) == true }

        // Then
        let webpages = try fetchWebpages(in: repository)

        #expect(
            webpages.filter { $0.address == "alice" }.map(\.markdown) == ["# Alice"],
            "It should keep the first webpage under the address it arrived for"
        )
        #expect(
            webpages.filter { $0.address == "bob" }.map(\.markdown) == ["# Bob"],
            "It should store the second webpage under the new address"
        )
    }

    @Test
    func `It should skip the webpages the stream emits while logged out`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService,
            sessionService: sessionService
        )

        networkService.emit(WebResponse(markdownContent: "# Logged out", timestamp: 100))
        await wait { authSessionService.isLoggedInReadCount >= 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        await authSessionService.setAccessToken("token")
        networkService.emit(WebResponse(markdownContent: "# Logged in", timestamp: 200))

        await wait { (try? fetchWebpages(in: repository).isEmpty) == false }

        // Then
        let webpages = try fetchWebpages(in: repository)

        #expect(
            !webpages.contains { $0.address == "alice" },
            "It should not store the webpage emitted while logged out"
        )
        #expect(
            webpages.map(\.markdown) == ["# Logged in"],
            "It should store the webpage emitted after logging in"
        )
    }

    @Test
    func `It should skip the webpages the stream emits without an address`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .notSet)
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit(WebResponse(markdownContent: "# No address", timestamp: 100))
        await wait { sessionService.addressReadCount >= 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit(WebResponse(markdownContent: "# Bob", timestamp: 200))

        await wait { (try? fetchWebpages(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchWebpages(in: repository).map { "\($0.address)/\($0.markdown)" } == ["bob/# Bob"],
            "It should only store the webpage emitted once an address is set"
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

            networkService.emit(WebResponse(markdownContent: "# Hello", timestamp: 100))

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

// MARK: - Private

private extension WebpageRepositoryTests {

    func makeRepository(
        networkService: WebpageNetworkServiceProtocolMock,
        persistenceService: (any WebpagePersistenceServiceProtocol)? = nil,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice"))
    ) -> any WebpageRepositoryProtocol {
        WebpageRepositoryFactory().makeWebpageRepository(
            networkService: networkService,
            persistenceService: persistenceService ?? makePersistenceService(),
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    func makePersistenceService() -> any WebpagePersistenceServiceProtocol {
        WebpagePersistenceServiceFactory().makeWebpagePersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )
    }

    func fetchWebpages(
        in repository: any WebpageRepositoryProtocol
    ) throws -> [Webpage] {
        try repository.webpageContainer.mainContext.fetch(
            FetchDescriptor<Webpage>.makeDefault()
        )
    }
}

// swiftlint:enable identifier_name
