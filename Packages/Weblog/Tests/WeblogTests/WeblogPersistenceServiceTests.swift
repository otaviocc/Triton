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
import WeblogPersistenceService

@MainActor
struct WeblogPersistenceServiceTests {

    @Test
    func `It should insert the stored entries and their tags`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storeEntries(
            address: "alice",
            entries: [
                makeStorableEntry(id: "hello", tags: ["swift", "ios"]),
                makeStorableEntry(id: "world")
            ]
        )

        // Then
        let entries = try fetchEntries(in: persistenceService)
        let hello = entries.first { $0.id == "hello" }

        #expect(
            entries.map(\.id) == ["hello", "world"],
            "It should insert one row per entry"
        )
        #expect(
            entries.allSatisfy { $0.address == "alice" },
            "It should keep the address of each entry"
        )
        #expect(
            hello?.title == "Title hello"
                && hello?.body == "Body hello"
                && hello?.date == 1_700_000_000
                && hello?.status == "Live"
                && hello?.location == "/hello",
            "It should keep the title, body, date, status and location of each entry"
        )
        #expect(
            hello?.tags == ["swift", "ios"],
            "It should keep the tags of an entry that has some"
        )
        #expect(
            entries.first { $0.id == "world" }?.tags == nil,
            "It should store no tags for an entry without any"
        )
        #expect(
            try fetchTags(in: persistenceService) == ["ios", "swift"],
            "It should insert one tag row per tag"
        )
    }

    @Test
    func `It should store a tag shared by several entries once`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storeEntries(
            address: "alice",
            entries: [
                makeStorableEntry(id: "hello", tags: ["swift"]),
                makeStorableEntry(id: "world", tags: ["swift", "ios"])
            ]
        )

        // Then
        #expect(
            try fetchTags(in: persistenceService) == ["ios", "swift"],
            "It should not duplicate a tag used by more than one entry"
        )
    }

    @Test
    func `It should replace the entries of the address with a new list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello"), makeStorableEntry(id: "world")]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "bobs-post", address: "bob")]
        )

        // When
        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "world", title: "Updated"), makeStorableEntry(id: "new")]
        )

        // Then
        let entries = try fetchEntries(in: persistenceService)

        #expect(
            entries.filter { $0.address == "alice" }.map(\.id) == ["new", "world"],
            "It should remove the entries the new list no longer contains and add the new ones"
        )
        #expect(
            entries.first { $0.id == "world" }?.title == "Updated",
            "It should update an entry that is stored again"
        )
        #expect(
            entries.filter { $0.address == "bob" }.map(\.id) == ["bobs-post"],
            "It should leave the entries of other addresses untouched"
        )
    }

    @Test
    func `It should remove every entry of the address when storing an empty list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello")]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "bobs-post", address: "bob")]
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
    func `It should replace every stored tag with the tags of the new list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "bobs-post", address: "bob", tags: ["cooking"])]
        )

        // When
        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello", tags: ["swift"])]
        )

        // Then
        #expect(
            try fetchTags(in: persistenceService) == ["swift"],
            "It should drop the tags of other addresses, because every store clears the whole tag table"
        )
        #expect(
            try fetchEntries(in: persistenceService).first { $0.id == "bobs-post" }?.tags == ["cooking"],
            "It should keep the tags on the entries of other addresses"
        )
    }

    @Test
    func `It should overwrite the entry of another address that has the same ID`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "post", title: "Alice's post")]
        )

        // When
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "post", address: "bob", title: "Bob's post")]
        )

        // Then
        let entries = try fetchEntries(in: persistenceService)

        #expect(
            entries.map { "\($0.address)/\($0.id)" } == ["bob/post"],
            "It should keep a single row moved to the second address, because entries are unique on ID alone"
        )
        #expect(
            entries.first?.title == "Bob's post",
            "It should replace the first address's entry with the second one's data"
        )
    }

    @Test
    func `It should delete a single entry`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello"), makeStorableEntry(id: "world")]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "bobs-post", address: "bob")]
        )

        // When
        try persistenceService.deleteEntry(address: "alice", entryID: "hello")
        try persistenceService.deleteEntry(address: "alice", entryID: "bobs-post")

        // Then
        #expect(
            try fetchEntries(in: persistenceService).map { "\($0.address)/\($0.id)" } == [
                "bob/bobs-post",
                "alice/world"
            ],
            "It should only delete the entry with the given address and ID"
        )
    }

    @Test
    func `It should clear the store when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storeEntries(
            address: "alice",
            entries: [makeStorableEntry(id: "hello", tags: ["swift"])]
        )
        try persistenceService.storeEntries(
            address: "bob",
            entries: [makeStorableEntry(id: "bobs-post", address: "bob", tags: ["cooking"])]
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait {
            (try? fetchEntries(in: persistenceService).isEmpty) == true
                && (try? fetchTags(in: persistenceService).isEmpty) == true
        }

        // Then
        #expect(
            try fetchEntries(in: persistenceService).isEmpty,
            "It should delete the entries of every address"
        )
        #expect(
            try fetchTags(in: persistenceService).isEmpty,
            "It should delete every tag"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any WeblogPersistenceServiceProtocol {
        WeblogPersistenceServiceFactory().makeWeblogPersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    private func makeStorableEntry(
        id: String,
        address: String = "alice",
        title: String? = nil,
        tags: [String] = []
    ) -> StorableEntry {
        StorableEntry(
            id: id,
            title: title ?? "Title \(id)",
            body: "Body \(id)",
            date: 1_700_000_000,
            status: "Live",
            location: "/\(id)",
            address: address,
            tags: tags
        )
    }

    private func fetchEntries(
        in persistenceService: any WeblogPersistenceServiceProtocol
    ) throws -> [WeblogEntry] {
        try persistenceService.container.mainContext.fetch(
            FetchDescriptor<WeblogEntry>(
                sortBy: [.init(\.address, order: .reverse), .init(\.id)]
            )
        )
    }

    private func fetchTags(
        in persistenceService: any WeblogPersistenceServiceProtocol
    ) throws -> [String] {
        try persistenceService.container.mainContext
            .fetch(WeblogTag.fetchDescriptor())
            .map(\.title)
    }
}

// swiftlint:enable identifier_name
