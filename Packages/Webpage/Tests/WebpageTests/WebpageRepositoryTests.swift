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
            "It should publish to the given address and skip the refetch"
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
            networkService: WebpageNetworkServiceProtocolMock(failingMethods: [.fetchWebpage])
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
        let networkService = WebpageNetworkServiceProtocolMock(failingMethods: [.updateWebpage])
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
    func `It should propagate the refetch error after a successful publish`() async throws {
        // Given
        let networkService = WebpageNetworkServiceProtocolMock(failingMethods: [.fetchWebpage])
        let repository = makeRepository(networkService: networkService)

        // When
        await #expect(
            throws: WebpageNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the error of the refetch even though the publish succeeded"
        ) {
            try await repository.updateWebpage(address: "bob", content: "# Hello")
        }

        // Then
        #expect(
            networkService.calls == [
                .updateWebpage(address: "bob", content: "# Hello"),
                .fetchWebpage(address: "alice")
            ],
            "It should have published before the failing refetch"
        )
        #expect(
            try fetchWebpages(in: repository).isEmpty,
            "It should not store the published content"
        )
    }
}

// MARK: - Builders

extension WebpageRepositoryTests {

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
