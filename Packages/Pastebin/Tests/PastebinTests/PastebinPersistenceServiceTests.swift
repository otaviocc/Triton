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
import PastebinPersistenceService
import SwiftData
import Testing

@MainActor
struct PastebinPersistenceServiceTests {

    @Test
    func `It should insert the stored pastes`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storePastes(
            address: "alice",
            pastes: [
                makeStorablePaste(title: "notes", content: "Notes", timestamp: 100, listed: true),
                makeStorablePaste(title: "todo", content: "Todo", timestamp: 200, listed: false)
            ]
        )

        // Then
        let pastes = try fetchPastes(in: persistenceService)

        #expect(
            pastes.map(\.title) == ["notes", "todo"],
            "It should insert one row per paste"
        )
        #expect(
            pastes.allSatisfy { $0.address == "alice" },
            "It should keep the address of each paste"
        )
        #expect(
            pastes.map(\.content) == ["Notes", "Todo"],
            "It should keep the content of each paste"
        )
        #expect(
            pastes.map(\.timestamp) == [100, 200],
            "It should keep the timestamp of each paste"
        )
        #expect(
            pastes.map(\.listed) == [true, false],
            "It should keep the listed flag of each paste"
        )
    }

    @Test
    func `It should replace the stored pastes of the address with the new list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePastes(
            address: "alice",
            pastes: [
                makeStorablePaste(title: "notes", content: "Old notes"),
                makeStorablePaste(title: "todo")
            ]
        )
        try persistenceService.storePastes(
            address: "bob",
            pastes: [makeStorablePaste(title: "notes", address: "bob")]
        )

        // When
        try persistenceService.storePastes(
            address: "alice",
            pastes: [
                makeStorablePaste(title: "notes", content: "New notes"),
                makeStorablePaste(title: "wiki")
            ]
        )

        // Then
        let pastes = try fetchPastes(in: persistenceService)
        let alicePastes = pastes.filter { $0.address == "alice" }

        #expect(
            alicePastes.map(\.title) == ["notes", "wiki"],
            "It should remove the pastes the new list no longer contains and add the new ones"
        )
        #expect(
            alicePastes.first?.content == "New notes",
            "It should store the new content of a paste stored again with the same address and title"
        )
        #expect(
            pastes.filter { $0.address == "bob" }.map(\.title) == ["notes"],
            "It should leave the pastes of other addresses untouched"
        )
    }

    @Test
    func `It should remove every paste of the address when storing an empty list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePastes(
            address: "alice",
            pastes: [makeStorablePaste(title: "notes")]
        )
        try persistenceService.storePastes(
            address: "bob",
            pastes: [makeStorablePaste(title: "notes", address: "bob")]
        )

        // When
        try persistenceService.storePastes(address: "alice", pastes: [])

        // Then
        let pastes = try fetchPastes(in: persistenceService)

        #expect(
            pastes.map(\.address) == ["bob"],
            "It should only remove the pastes of the given address"
        )
    }

    @Test
    func `It should delete a single paste`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePastes(
            address: "alice",
            pastes: [makeStorablePaste(title: "notes"), makeStorablePaste(title: "todo")]
        )
        try persistenceService.storePastes(
            address: "bob",
            pastes: [makeStorablePaste(title: "notes", address: "bob")]
        )

        // When
        try persistenceService.deletePaste(address: "alice", title: "notes")

        // Then
        let pastes = try fetchPastes(in: persistenceService)

        #expect(
            pastes.map { "\($0.address)/\($0.title)" } == ["bob/notes", "alice/todo"],
            "It should only delete the paste with the given address and title"
        )
    }

    @Test
    func `It should clear the store when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storePastes(
            address: "alice",
            pastes: [makeStorablePaste(title: "notes")]
        )
        try persistenceService.storePastes(
            address: "bob",
            pastes: [makeStorablePaste(title: "todo", address: "bob")]
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait { (try? fetchPastes(in: persistenceService).isEmpty) == true }

        // Then
        #expect(
            try fetchPastes(in: persistenceService).isEmpty,
            "It should delete the pastes of every address"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any PastebinPersistenceServiceProtocol {
        PastebinPersistenceServiceFactory().makePastebinPersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    private func makeStorablePaste(
        title: String,
        content: String = "Content",
        timestamp: Double = 0,
        address: String = "alice",
        listed: Bool = false
    ) -> StorablePaste {
        StorablePaste(
            title: title,
            content: content,
            timestamp: timestamp,
            address: address,
            listed: listed
        )
    }

    private func fetchPastes(
        in persistenceService: any PastebinPersistenceServiceProtocol
    ) throws -> [Paste] {
        try persistenceService.container.mainContext.fetch(
            FetchDescriptor<Paste>(
                sortBy: [.init(\.address, order: .reverse), .init(\.title)]
            )
        )
    }
}

// swiftlint:enable identifier_name
