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
import Testing
import WordwrapPersistenceService
import WordwrapRepository

extension WordwrapRepositoryTests {

    @Test(arguments: changes)
    func `It should throw without calling the network when changing an entry while logged out`(
        change: WordwrapNetworkServiceProtocolMock.Method
    ) async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        try persistenceService.storeEntries(address: "bob", entries: [makeStorableEntry(entry: "one", address: "bob")])

        // When
        await #expect(
            throws: WordwrapRepositoryError.notLoggedIn,
            "It should report that the user is logged out"
        ) {
            try await mutate(repository, change)
        }

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network"
        )
        #expect(
            try fetchEntries(in: repository).map(\.entry) == ["one"],
            "It should not change the store"
        )
    }

    @Test
    func `It should propagate the network error when fetching fails`() async {
        // Given
        let repository = makeRepository(
            networkService: WordwrapNetworkServiceProtocolMock(failingMethods: [.fetchEntries])
        )

        // When
        let fetch = { try await repository.fetchEntries() }

        // Then
        await #expect(
            throws: WordwrapNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await fetch()
        }
    }

    @Test(arguments: mutations)
    func `It should propagate the network error and not refetch when a mutation fails`(
        mutation: WordwrapNetworkServiceProtocolMock.Method
    ) async {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock(failingMethods: [mutation])
        let repository = makeRepository(networkService: networkService)

        // When
        await #expect(
            throws: WordwrapNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await mutate(repository, mutation)
        }

        // Then
        #expect(
            networkService.calls.map(\.method) == [mutation],
            "It should not refetch after a failed mutation"
        )
    }

    @Test(arguments: mutations)
    func `It should succeed when the refetch after a mutation fails`(
        mutation: WordwrapNetworkServiceProtocolMock.Method
    ) async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock(failingMethods: [.fetchEntries])
        let repository = makeRepository(networkService: networkService)

        // When
        try await mutate(repository, mutation)

        // Then
        #expect(
            networkService.calls.map(\.method) == [mutation, .fetchEntries],
            "It should have sent the mutation before the failing refetch"
        )
    }

    @Test
    func `It should keep the local entry when the remote deletion fails`() async throws {
        // Given
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: WordwrapNetworkServiceProtocolMock(failingMethods: [.deleteEntry]),
            persistenceService: persistenceService
        )

        try persistenceService.storeEntries(address: "bob", entries: [makeStorableEntry(entry: "one", address: "bob")])

        // When
        await #expect(
            throws: WordwrapNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.deleteEntry(address: "bob", entry: "one")
        }

        // Then
        #expect(
            try fetchEntries(in: repository).map(\.entry) == ["one"],
            "It should not delete the entry locally"
        )
    }
}

// swiftlint:enable identifier_name
