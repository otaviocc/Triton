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
import CharmsPersistenceService
import CharmsRepository
import Testing
@testable import CharmsNetworkService

extension CharmsRepositoryTests {

    // MARK: - Tests

    @Test
    func `It should share one request between concurrent fetches of the same artwork`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock(suspendsCalls: true)
        let authSessionService = AuthSessionServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )

        // When
        async let first: Void = repository.fetchArtwork(charmID: "coffee")
        async let second: Void = repository.fetchArtwork(charmID: "coffee")
        async let other: Void = repository.fetchArtwork(charmID: "tea")

        await wait { authSessionService.isLoggedInReadCount >= 3 && networkService.calls.count >= 2 }

        networkService.resume()
        _ = try await (first, second, other)

        // Then
        #expect(
            networkService.calls.count == 2 && Set(networkService.calls) == [
                .fetchArtwork(charmID: "coffee"),
                .fetchArtwork(charmID: "tea")
            ],
            "It should send one request per charm"
        )
    }

    @Test
    func `It should keep the shared artwork request when one of its callers is cancelled`() async {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock(suspendsCalls: true)
        let authSessionService = AuthSessionServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )

        let first = Task { try await repository.fetchArtwork(charmID: "coffee") }
        await wait { networkService.calls.count == 1 }

        let second = Task { try await repository.fetchArtwork(charmID: "coffee") }
        await wait { authSessionService.isLoggedInReadCount >= 2 }

        // When
        first.cancel()
        networkService.resume()

        // Then
        await #expect(
            throws: Never.self,
            "It should not fail the caller that was not cancelled"
        ) {
            try await second.value
        }
        #expect(
            networkService.calls == [.fetchArtwork(charmID: "coffee")],
            "It should not send another request for the remaining caller"
        )
    }

    @Test
    func `It should not request artwork again before or after it is stored`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.fetchArtwork(charmID: "coffee")
        try await repository.fetchArtwork(charmID: "coffee")

        let callsBeforeStoring = networkService.calls

        networkService.emit(.artwork(CharmArtworkResponse(charmID: "coffee", svg: "<svg></svg>")))
        await wait { !fetchAll(CharmArtwork.self, in: repository).isEmpty }

        try await repository.fetchArtwork(charmID: "coffee")
        try await repository.fetchArtwork(charmID: "coffee")

        // Then
        #expect(
            callsBeforeStoring == [.fetchArtwork(charmID: "coffee")],
            "It should not repeat a request whose artwork is still on its way to the store"
        )
        #expect(
            networkService.calls == [.fetchArtwork(charmID: "coffee")],
            "It should not request stored artwork"
        )
    }

    @Test
    func `It should skip the request when the artwork was stored before`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        networkService.emit(.artwork(CharmArtworkResponse(charmID: "coffee", svg: "<svg></svg>")))
        await wait { !fetchAll(CharmArtwork.self, in: repository).isEmpty }

        // When
        try await repository.fetchArtwork(charmID: "coffee")

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network"
        )
    }

    @Test
    func `It should rethrow a failed artwork request and send a new one on retry`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock(failingMethods: [.fetchArtwork])
        let repository = makeRepository(networkService: networkService)

        await #expect(
            throws: CharmsNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network error"
        ) {
            try await repository.fetchArtwork(charmID: "coffee")
        }

        // When
        networkService.stopFailing()
        try await repository.fetchArtwork(charmID: "coffee")

        // Then
        #expect(
            networkService.calls == [.fetchArtwork(charmID: "coffee"), .fetchArtwork(charmID: "coffee")],
            "It should send a new request after the failed one"
        )
    }

    @Test
    func `It should request skipped artwork again after a logout cleared the store`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )
        let artwork = CharmArtworkResponse(charmID: "coffee", svg: "<svg></svg>")

        await wait { authSessionService.logoutObserverCount == 1 }

        networkService.emit(.artwork(artwork))
        networkService.emit(.catalogue([makeCharm("coffee")]))
        await wait { !fetchAll(Charm.self, in: repository).isEmpty }

        try await repository.fetchArtwork(charmID: "coffee")
        let callsWhileStored = networkService.calls

        // When
        authSessionService.logOut()
        await wait { fetchAll(CharmArtwork.self, in: repository).isEmpty }

        authSessionService.logIn()
        try await repository.fetchArtwork(charmID: "coffee")
        networkService.emit(.artwork(artwork))
        await wait { !fetchAll(CharmArtwork.self, in: repository).isEmpty }

        // Then
        #expect(
            callsWhileStored.isEmpty,
            "It should skip the request while the artwork is stored"
        )
        #expect(
            networkService.calls == [.fetchArtwork(charmID: "coffee")],
            "It should send a request once the store no longer has the artwork"
        )
        #expect(
            fetchAll(CharmArtwork.self, in: repository).map(\.svg) == ["<svg></svg>"],
            "It should store the artwork again"
        )
    }

    @Test
    func `It should request artwork again when it arrived while logged out`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )

        try await repository.fetchArtwork(charmID: "coffee")
        authSessionService.logOut()
        networkService.emit(.artwork(CharmArtworkResponse(charmID: "coffee", svg: "<svg></svg>")))
        networkService.emit(.catalogue([]))
        await wait { authSessionService.isLoggedInReadCount >= 3 }

        // When
        authSessionService.logIn()
        try await repository.fetchArtwork(charmID: "coffee")

        // Then
        #expect(
            networkService.calls.count == 2,
            "It should not treat artwork that was never stored as being on its way"
        )
        #expect(
            fetchAll(CharmArtwork.self, in: repository).isEmpty,
            "It should not have stored the artwork while logged out"
        )
    }
}

// swiftlint:enable identifier_name
