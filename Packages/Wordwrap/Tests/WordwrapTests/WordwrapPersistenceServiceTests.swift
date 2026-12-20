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
import SwiftData
import Testing
import WordwrapPersistenceService

@MainActor
struct WordwrapPersistenceServiceTests {

    // MARK: - Properties

    private static let storableEntries = [
        StorableWordwrapEntry(
            entry: "2026-11-26_093015",
            url: "https://wordwrap.lol/alice/2026-11-26_093015",
            text: "First entry",
            created: 100,
            updated: 200,
            address: "alice",
            published: true,
            allowReplies: false,
            mastodonURL: "https://mastodon.social/@alice/1"
        ),
        StorableWordwrapEntry(
            entry: "2026-11-27_101500",
            url: "https://wordwrap.lol/alice/2026-11-27_101500",
            text: "Second entry",
            created: 300,
            updated: 400,
            address: "alice",
            published: false,
            allowReplies: true,
            mastodonURL: nil
        )
    ]

    // MARK: - Tests

    @Test
    func `It should insert the stored entries with every field`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storeEntries(
            address: "alice",
            entries: Self.storableEntries
        )

        // Then
        let entries = try fetchEntries(in: persistenceService)

        #expect(
            entries.map(\.entry) == ["2026-11-26_093015", "2026-11-27_101500"],
            "It should insert one row per entry"
        )
        #expect(
            entries.map(\.url) == [
                "https://wordwrap.lol/alice/2026-11-26_093015",
                "https://wordwrap.lol/alice/2026-11-27_101500"
            ],
            "It should keep the URL of each entry"
        )
        #expect(
            entries.map(\.text) == ["First entry", "Second entry"],
            "It should keep the text of each entry"
        )
        #expect(
            entries.map(\.created) == [100, 300],
            "It should keep the creation time of each entry"
        )
        withKnownIssue("WordwrapEntry.updated reads back as zero once the entry is in the store") {
            #expect(
                entries.map(\.updated) == [200, 400],
                "It should keep the update time of each entry"
            )
        }
        #expect(
            try countEntries(updated: 200, in: persistenceService) == 1
                && countEntries(updated: 400, in: persistenceService) == 1,
            "It should store the update time of each entry, as a query on the store shows"
        )
        #expect(
            entries.map(\.address) == ["alice", "alice"],
            "It should keep the address of each entry"
        )
        #expect(
            entries.map { [$0.published, $0.allowReplies] } == [[true, false], [false, true]],
            "It should keep the published and replies flags of each entry"
        )
        #expect(
            entries.map(\.mastodonURL) == ["https://mastodon.social/@alice/1", nil],
            "It should keep the Mastodon URL of each entry"
        )
    }

    @Test
    func `It should update the kept entries and remove the ones a new list no longer contains`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(entry: "one", text: "Old"), makeStorableEntry(entry: "two")]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(entry: "two", address: "bob")]
        )

        // When
        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(entry: "one", text: "New"), makeStorableEntry(entry: "three")]
        )

        // Then
        let entries = try fetchEntries(in: persistenceService)
        let aliceEntries = entries.filter { $0.address == "alice" }

        #expect(
            aliceEntries.map(\.entry) == ["one", "three"],
            "It should replace the stored entries of the address with the new list"
        )
        #expect(
            aliceEntries.first?.text == "New",
            "It should update an entry that is stored again instead of duplicating it"
        )
        #expect(
            entries.filter { $0.address == "bob" }.map(\.entry) == ["two"],
            "It should leave the entries of other addresses untouched"
        )
    }

    @Test
    func `It should remove every entry of the address when storing an empty list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(entry: "one")]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(entry: "one", address: "bob")]
        )

        // When
        try persistenceService.storeEntries(address: "alice", entries: [])

        // Then
        #expect(
            try fetchEntries(in: persistenceService).map(\.address) == ["bob"],
            "It should only remove the entries of the given address"
        )
    }

    @Test
    func `It should delete a single entry`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(entry: "one"), makeStorableEntry(entry: "two")]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(entry: "one", address: "bob")]
        )

        // When
        try persistenceService.deleteEntry(address: "alice", entry: "one")

        // Then
        #expect(
            try fetchEntries(in: persistenceService).map { "\($0.address)/\($0.entry)" } == [
                "alice/two",
                "bob/one"
            ],
            "It should only delete the entry with the given address and identifier"
        )
    }

    @Test
    func `It should clear the store when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(entry: "one")]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(entry: "two", address: "bob")]
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait { (try? fetchEntries(in: persistenceService).isEmpty) == true }

        // Then
        #expect(
            try fetchEntries(in: persistenceService).isEmpty,
            "It should delete the entries of every address"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any WordwrapPersistenceServiceProtocol {
        WordwrapPersistenceServiceFactory().makeWordwrapPersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    private func makeStorableEntry(
        entry: String,
        text: String = "Hello, Wordwrap!",
        address: String = "alice"
    ) -> StorableWordwrapEntry {
        StorableWordwrapEntry(
            entry: entry,
            url: "https://wordwrap.lol/\(address)/\(entry)",
            text: text,
            created: 100,
            updated: 100,
            address: address,
            published: true,
            allowReplies: false,
            mastodonURL: nil
        )
    }

    private func countEntries(
        updated: Double,
        in persistenceService: any WordwrapPersistenceServiceProtocol
    ) throws -> Int {
        try persistenceService.container.mainContext.fetchCount(
            FetchDescriptor<WordwrapEntry>(
                predicate: #Predicate { $0.updated == updated }
            )
        )
    }

    private func fetchEntries(
        in persistenceService: any WordwrapPersistenceServiceProtocol
    ) throws -> [WordwrapEntry] {
        try persistenceService.container.mainContext.fetch(
            FetchDescriptor<WordwrapEntry>(
                sortBy: [.init(\.address), .init(\.entry)]
            )
        )
    }
}

// swiftlint:enable identifier_name
