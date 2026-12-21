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
import StatusPersistenceService
import SwiftData
import Testing

@MainActor
struct StatusPersistenceServiceTests {

    @Test
    func `It should insert the stored statuses`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storeStatuses(
            statuses: [
                makeStorableStatus(
                    id: "status-1",
                    username: "alice",
                    timestamp: 1_700_000_000,
                    icon: "🚀",
                    content: "Shipping",
                    externalURL: URL(string: "https://social.example/@alice/1")
                ),
                makeStorableStatus(
                    id: "status-2",
                    username: "bob",
                    timestamp: 1_700_000_500,
                    icon: "☕️",
                    content: "Coffee",
                    externalURL: nil
                )
            ]
        )

        // Then
        let statuses = try fetchStatuses(in: persistenceService)

        #expect(
            statuses.map(\.username) == ["alice", "bob"],
            "It should insert one row per status"
        )
        #expect(
            statuses.map(\.statusID) == ["status-1", "status-2"],
            "It should keep the ID of each status"
        )
        #expect(
            statuses.map(\.timestamp) == [1_700_000_000, 1_700_000_500],
            "It should keep the timestamp of each status"
        )
        #expect(
            statuses.map(\.icon) == ["🚀", "☕️"],
            "It should keep the icon of each status"
        )
        #expect(
            statuses.map(\.content) == ["Shipping", "Coffee"],
            "It should keep the content of each status"
        )
        #expect(
            statuses.map(\.externalURL) == [URL(string: "https://social.example/@alice/1"), nil],
            "It should keep the external URL of each status, or none"
        )
    }

    @Test
    func `It should replace the status of a username and keep the others`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeStatuses(
            statuses: [
                makeStorableStatus(id: "status-1", username: "alice", content: "First"),
                makeStorableStatus(id: "status-2", username: "bob", content: "Hello")
            ]
        )

        // When
        try persistenceService.storeStatuses(
            statuses: [
                makeStorableStatus(id: "status-3", username: "alice", content: "Second")
            ]
        )

        // Then
        let statuses = try fetchStatuses(in: persistenceService)

        #expect(
            statuses.map { "\($0.username)/\($0.statusID)/\($0.content)" } == [
                "alice/status-3/Second",
                "bob/status-2/Hello"
            ],
            "It should keep one status per username, replace it with the newer one and leave other usernames untouched"
        )
    }

    @Test
    func `It should clear the statuses and the muted entries when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storeStatuses(
            statuses: [
                makeStorableStatus(id: "status-1", username: "alice"),
                makeStorableStatus(id: "status-2", username: "bob")
            ]
        )
        try persistenceService.muteAddress(address: "carol")
        try persistenceService.muteKeyword(keyword: "spoiler")

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait { (try? fetchStatuses(in: persistenceService).isEmpty) == true }

        // Then
        #expect(
            try fetchStatuses(in: persistenceService).isEmpty,
            "It should delete the statuses of every username"
        )
        #expect(
            try fetchMutedAddresses(in: persistenceService).isEmpty,
            "It should delete the muted addresses"
        )
        #expect(
            try fetchMutedKeywords(in: persistenceService).isEmpty,
            "It should delete the muted keywords"
        )
    }
}

// MARK: - Builders

extension StatusPersistenceServiceTests {

    func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any StatusPersistenceServiceProtocol {
        StatusPersistenceServiceFactory().makeStatusPersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    func fetchMutedAddresses(
        in persistenceService: any StatusPersistenceServiceProtocol
    ) throws -> [String] {
        try persistenceService.container.mainContext
            .fetch(FetchDescriptor<MutedAddress>(sortBy: [.init(\.address)]))
            .map(\.address)
    }

    func fetchMutedKeywords(
        in persistenceService: any StatusPersistenceServiceProtocol
    ) throws -> [String] {
        try persistenceService.container.mainContext
            .fetch(FetchDescriptor<MutedKeyword>(sortBy: [.init(\.keyword)]))
            .map(\.keyword)
    }

    func makeStorableStatus(
        id: String,
        username: String,
        timestamp: Double = 1_700_000_000,
        icon: String = "🚀",
        content: String = "Shipping",
        externalURL: URL? = nil
    ) -> StorableStatus {
        StorableStatus(
            id: id,
            username: username,
            timestamp: timestamp,
            icon: icon,
            content: content,
            externalURL: externalURL
        )
    }

    func fetchStatuses(
        in persistenceService: any StatusPersistenceServiceProtocol
    ) throws -> [Status] {
        try persistenceService.container.mainContext.fetch(
            FetchDescriptor<Status>(sortBy: [.init(\.username)])
        )
    }
}

// swiftlint:enable identifier_name
