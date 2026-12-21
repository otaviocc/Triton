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
import PastebinRepository
import SessionServiceInterface
import SessionServiceTestSupport
import Testing

extension PastebinRepositoryTests {

    @Test(arguments: Operation.mutations)
    func `It should throw without calling the network when changing a paste while logged out`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        try persistenceService.storePastes(
            address: "alice",
            pastes: [makeStorablePaste(title: "notes", address: "alice")]
        )

        // When
        await #expect(
            throws: PastebinRepositoryError.notLoggedIn,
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
            try fetchPastes(in: repository).map(\.title) == ["notes"],
            "It should not change the store"
        )
    }

    @Test
    func `It should create or update the paste and then refetch the pastes of the given address`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.createOrUpdatePaste(
            address: "bob",
            title: "notes",
            content: "Notes",
            isListed: true
        )

        // Then
        #expect(
            networkService.calls == [
                .createOrUpdatePaste(address: "bob", title: "notes", content: "Notes", listed: true),
                .fetchPastes(address: "bob")
            ],
            "It should forward the arguments, then refetch for the given address rather than the session one"
        )
    }

    @Test
    func `It should create or update and refetch the given address without a session address`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.createOrUpdatePaste(
            address: "bob",
            title: "notes",
            content: "Notes",
            isListed: false
        )

        // Then
        #expect(
            networkService.calls == [
                .createOrUpdatePaste(address: "bob", title: "notes", content: "Notes", listed: false),
                .fetchPastes(address: "bob")
            ],
            "It should not require a session address to create or update and refetch"
        )
    }

    @Test
    func `It should delete the paste remotely and locally`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        try persistenceService.storePastes(
            address: "bob",
            pastes: [
                makeStorablePaste(title: "notes", address: "bob"),
                makeStorablePaste(title: "todo", address: "bob")
            ]
        )

        // When
        try await repository.deletePaste(address: "bob", title: "notes")

        // Then
        #expect(
            networkService.calls == [.deletePaste(address: "bob", title: "notes")],
            "It should forward the address and title"
        )
        #expect(
            try fetchPastes(in: repository).map(\.title) == ["todo"],
            "It should remove the deleted paste from the store"
        )
    }

    @Test
    func `It should delete the paste without an address in the session`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        try persistenceService.storePastes(
            address: "bob",
            pastes: [makeStorablePaste(title: "notes", address: "bob")]
        )

        // When
        try await repository.deletePaste(address: "bob", title: "notes")

        // Then
        #expect(
            networkService.calls == [.deletePaste(address: "bob", title: "notes")],
            "It should not require a session address to delete"
        )
        #expect(
            try fetchPastes(in: repository).isEmpty,
            "It should remove the deleted paste from the store"
        )
    }

    @Test
    func `It should succeed when the refetch fails after a successful create or update`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock(failingMethods: [.fetchPastes])
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.createOrUpdatePaste(
            address: "alice",
            title: "notes",
            content: "Notes",
            isListed: true
        )

        // Then
        #expect(
            networkService.calls == [
                .createOrUpdatePaste(address: "alice", title: "notes", content: "Notes", listed: true),
                .fetchPastes(address: "alice")
            ],
            "It should have sent the create or update before the failing refetch"
        )
    }
}

// swiftlint:enable identifier_name
