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
import PastebinPersistenceService
import PastebinRepository
import SessionServiceInterface
import SwiftData
import Testing
@testable import PastebinNetworkService

@MainActor
struct PastebinRepositoryTests {

    @Test
    func `It should neither fetch, create nor delete when logged out`() async throws {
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
        try await repository.fetchPastes()
        try await repository.createOrUpdatePaste(
            address: "alice",
            title: "todo",
            content: "Todo",
            isListed: true
        )
        try await repository.deletePaste(address: "alice", title: "notes")

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
        #expect(
            try fetchPastes(in: repository).map(\.title) == ["notes"],
            "It should not delete the paste locally"
        )
    }

    @Test
    func `It should not fetch without an address`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchPastes()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should fetch the pastes of the current address`() async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.fetchPastes()

        // Then
        #expect(
            networkService.calls == [.fetchPastes(address: "alice")],
            "It should fetch for the address in the session"
        )
    }

    @Test
    func `It should create or update the paste and then refetch the pastes of the current address`() async throws {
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
                .fetchPastes(address: "alice")
            ],
            "It should forward the arguments, then refetch for the session address rather than the given one"
        )
    }

    @Test
    func `It should create or update the paste without refetching when there is no address`() async throws {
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
                .createOrUpdatePaste(address: "bob", title: "notes", content: "Notes", listed: false)
            ],
            "It should create or update the paste on the given address and skip the refetch"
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

    @Test(arguments: Operation.allCases)
    func `It should propagate the network error and leave the store untouched when a request fails`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock(failingMethods: [operation.expectedCall.method])
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        try persistenceService.storePastes(
            address: "alice",
            pastes: [makeStorablePaste(title: "notes", address: "alice")]
        )

        // When
        await #expect(
            throws: PastebinNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await operation.perform(on: repository)
        }

        // Then
        #expect(
            networkService.calls == [operation.expectedCall],
            "It should not send a follow-up request after the failed one"
        )
        #expect(
            try fetchPastes(in: repository).map(\.title) == ["notes"],
            "It should not change the store, so a failed deletion keeps the local paste"
        )
    }

    @Test
    func `It should propagate the refetch error after a successful create or update`() async {
        // Given
        let networkService = PastebinNetworkServiceProtocolMock(failingMethods: [.fetchPastes])
        let repository = makeRepository(networkService: networkService)

        // When
        await #expect(
            throws: PastebinNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the error of the refetch"
        ) {
            try await repository.createOrUpdatePaste(
                address: "alice",
                title: "notes",
                content: "Notes",
                isListed: true
            )
        }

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

// MARK: - Operation

extension PastebinRepositoryTests {

    enum Operation: CaseIterable, Sendable {

        case fetch
        case createOrUpdate
        case delete

        var expectedCall: PastebinNetworkServiceProtocolMock.Call {
            switch self {
            case .fetch:
                .fetchPastes(address: "alice")
            case .createOrUpdate:
                .createOrUpdatePaste(address: "alice", title: "todo", content: "Todo", listed: true)
            case .delete:
                .deletePaste(address: "alice", title: "notes")
            }
        }

        func perform(
            on repository: any PastebinRepositoryProtocol
        ) async throws {
            switch self {
            case .fetch:
                try await repository.fetchPastes()
            case .createOrUpdate:
                try await repository.createOrUpdatePaste(
                    address: "alice",
                    title: "todo",
                    content: "Todo",
                    isListed: true
                )
            case .delete:
                try await repository.deletePaste(address: "alice", title: "notes")
            }
        }
    }
}

// MARK: - Builders

extension PastebinRepositoryTests {

    func makeRepository(
        networkService: PastebinNetworkServiceProtocolMock,
        persistenceService: (any PastebinPersistenceServiceProtocol)? = nil,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice"))
    ) -> any PastebinRepositoryProtocol {
        PastebinRepositoryFactory().makePastebinRepository(
            networkService: networkService,
            persistenceService: persistenceService ?? makePersistenceService(),
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    func makePersistenceService() -> any PastebinPersistenceServiceProtocol {
        PastebinPersistenceServiceFactory().makePastebinPersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )
    }

    func makePasteResponse(
        title: String
    ) -> PasteResponse {
        PasteResponse(
            title: title,
            content: "Content",
            modifiedOn: 0,
            listed: false
        )
    }

    func makeStorablePaste(
        title: String,
        address: String
    ) -> StorablePaste {
        StorablePaste(
            title: title,
            content: "Content",
            timestamp: 0,
            address: address,
            listed: false
        )
    }

    func fetchPastes(
        in repository: any PastebinRepositoryProtocol
    ) throws -> [Paste] {
        try repository.pastebinContainer.mainContext.fetch(
            FetchDescriptor<Paste>.makeDefault()
        )
    }
}

// swiftlint:enable identifier_name
