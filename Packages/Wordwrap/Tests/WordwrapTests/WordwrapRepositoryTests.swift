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
import SwiftData
import Testing
import WordwrapPersistenceService
import WordwrapRepository
@testable import WordwrapNetworkService

@MainActor
struct WordwrapRepositoryTests {

    // MARK: - Properties

    private nonisolated static let createCases: [(Bool, Bool, Bool)] = [
        (true, false, false),
        (false, true, false),
        (false, false, true)
    ]

    private nonisolated static let updateCases: [(Bool, Bool, Bool?)] = [
        (true, false, nil),
        (false, true, false),
        (false, false, true)
    ]

    nonisolated static let mutations: [WordwrapNetworkServiceProtocolMock.Method] = [.createEntry, .updateEntry]

    nonisolated static let changes: [WordwrapNetworkServiceProtocolMock.Method] = [
        .createEntry,
        .updateEntry,
        .deleteEntry
    ]

    // MARK: - Tests

    @Test
    func `It should not fetch when logged out`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        try await repository.fetchEntries()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should not fetch without an address`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchEntries()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should fetch the entries of the current address`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.fetchEntries()

        // Then
        #expect(
            networkService.calls == [.fetchEntries(address: "alice")],
            "It should fetch for the address in the session"
        )
    }

    @Test(arguments: createCases)
    func `It should create on the given address and then refetch that address`(
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool
    ) async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.createEntry(
            address: "bob",
            text: "Hello, Wordwrap!",
            isPublished: isPublished,
            allowsReplies: allowsReplies,
            crossPostsToMastodon: crossPostsToMastodon
        )

        // Then
        #expect(
            networkService.calls == [
                .createEntry(
                    address: "bob",
                    text: "Hello, Wordwrap!",
                    published: isPublished,
                    allowReplies: allowsReplies,
                    mastodon: crossPostsToMastodon
                ),
                .fetchEntries(address: "bob")
            ],
            "It should forward every argument and then refetch the given address, not the one in the session"
        )
    }

    @Test(arguments: updateCases)
    func `It should update on the given address and then refetch that address`(
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool?
    ) async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.updateEntry(
            address: "bob",
            entry: "one",
            text: "Edited entry",
            isPublished: isPublished,
            allowsReplies: allowsReplies,
            crossPostsToMastodon: crossPostsToMastodon
        )

        // Then
        #expect(
            networkService.calls == [
                .updateEntry(
                    address: "bob",
                    entry: "one",
                    text: "Edited entry",
                    published: isPublished,
                    allowReplies: allowsReplies,
                    mastodon: crossPostsToMastodon
                ),
                .fetchEntries(address: "bob")
            ],
            "It should forward every argument and then refetch the given address, not the one in the session"
        )
    }

    @Test(arguments: mutations)
    func `It should mutate and refetch the given address even when the session has no address`(
        mutation: WordwrapNetworkServiceProtocolMock.Method
    ) async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await mutate(repository, mutation)

        // Then
        #expect(
            networkService.calls.map(\.method) == [mutation, .fetchEntries],
            "It should send the mutation and then refetch"
        )
        #expect(
            networkService.calls.last == .fetchEntries(address: "bob"),
            "It should refetch the given address without reading the session address"
        )
    }

    @Test
    func `It should delete the entry remotely and locally`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService
        )

        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(entry: "one", address: "bob"), makeStorableEntry(entry: "two", address: "bob")]
        )

        // When
        try await repository.deleteEntry(address: "bob", entry: "one")

        // Then
        #expect(
            networkService.calls == [.deleteEntry(address: "bob", entry: "one")],
            "It should forward the address and identifier without refetching"
        )
        #expect(
            try fetchEntries(in: repository).map(\.entry) == ["two"],
            "It should remove the deleted entry from the store"
        )
    }

    @Test
    func `It should delete the entry without an address`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        try persistenceService.storeEntries(address: "bob", entries: [makeStorableEntry(entry: "one", address: "bob")])

        // When
        try await repository.deleteEntry(address: "bob", entry: "one")

        // Then
        #expect(
            networkService.calls == [.deleteEntry(address: "bob", entry: "one")],
            "It should delete remotely without checking the session address"
        )
        #expect(
            try fetchEntries(in: repository).isEmpty,
            "It should delete locally without checking the session address"
        )
    }
}

// MARK: - Builders

extension WordwrapRepositoryTests {

    func makeRepository(
        networkService: WordwrapNetworkServiceProtocolMock,
        persistenceService: (any WordwrapPersistenceServiceProtocol)? = nil,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice"))
    ) -> any WordwrapRepositoryProtocol {
        WordwrapRepositoryFactory().makeWordwrapRepository(
            networkService: networkService,
            persistenceService: persistenceService ?? makePersistenceService(),
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    func makePersistenceService() -> any WordwrapPersistenceServiceProtocol {
        WordwrapPersistenceServiceFactory().makeWordwrapPersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )
    }

    func makeFetchedEntries(
        address: String,
        entries: [String]
    ) -> FetchedWordwrapEntries {
        FetchedWordwrapEntries(
            address: address,
            entries: entries.map { entry in
                WordwrapEntryResponse(
                    entry: entry,
                    url: "https://wordwrap.lol/\(address)/\(entry)",
                    text: "Hello, Wordwrap!",
                    published: true,
                    allowReplies: false,
                    mastodonURL: nil,
                    created: 100,
                    updated: 100
                )
            }
        )
    }

    func makeStorableEntry(
        entry: String,
        address: String
    ) -> StorableWordwrapEntry {
        StorableWordwrapEntry(
            entry: entry,
            url: "https://wordwrap.lol/\(address)/\(entry)",
            text: "Hello, Wordwrap!",
            created: 100,
            updatedAt: 100,
            address: address,
            published: true,
            allowReplies: false,
            mastodonURL: nil
        )
    }

    func mutate(
        _ repository: any WordwrapRepositoryProtocol,
        _ mutation: WordwrapNetworkServiceProtocolMock.Method
    ) async throws {
        switch mutation {
        case .createEntry:
            try await repository.createEntry(
                address: "bob",
                text: "Hello, Wordwrap!",
                isPublished: true,
                allowsReplies: false,
                crossPostsToMastodon: false
            )
        case .updateEntry:
            try await repository.updateEntry(
                address: "bob",
                entry: "one",
                text: "Edited entry",
                isPublished: true,
                allowsReplies: false,
                crossPostsToMastodon: nil
            )
        case .deleteEntry:
            try await repository.deleteEntry(address: "bob", entry: "one")
        case .fetchEntries:
            Issue.record("\(mutation) is not a mutation")
        }
    }

    func countEntries(
        updatedAt: Double,
        in repository: any WordwrapRepositoryProtocol
    ) throws -> Int {
        try repository.wordwrapContainer.mainContext.fetchCount(
            FetchDescriptor<WordwrapEntry>(
                predicate: #Predicate { $0.updatedAt == updatedAt }
            )
        )
    }

    func fetchEntries(
        in repository: any WordwrapRepositoryProtocol
    ) throws -> [WordwrapEntry] {
        try repository.wordwrapContainer.mainContext.fetch(
            FetchDescriptor<WordwrapEntry>(
                sortBy: [.init(\.address), .init(\.entry)]
            )
        )
    }
}

// swiftlint:enable identifier_name
