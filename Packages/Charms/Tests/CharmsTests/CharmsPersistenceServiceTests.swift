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
import Foundation
import SwiftData
import Testing

@MainActor
struct CharmsPersistenceServiceTests {

    // MARK: - Tests

    @Test
    func `It should replace the catalogue with the new list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeCatalogue(
            [makeCharm("coffee", name: "Old"), makeCharm("retired")]
        )

        // When
        try persistenceService.storeCatalogue(
            [makeCharm("coffee", name: "New"), makeCharm("tea", name: "Tea")]
        )

        // Then
        let charms = try persistenceService.container.mainContext.fetch(.makeDefault() as FetchDescriptor<Charm>)

        #expect(
            charms.map(\.charmID) == ["coffee", "tea"],
            "It should remove the charms that are no longer listed and keep one row per charm"
        )
        #expect(
            charms.map(\.name) == ["New", "Tea"],
            "It should update a charm that is stored again"
        )
    }

    @Test
    func `It should keep the artwork when the catalogue is refreshed`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeCatalogue([makeCharm("coffee")])
        try persistenceService.storeArtwork(StorableCharmArtwork(charmID: "coffee", svg: "<svg></svg>"))

        // When
        try persistenceService.storeCatalogue([makeCharm("coffee")])
        try persistenceService.storeCatalogue([])

        // Then
        #expect(
            try fetchAll(Charm.self, in: persistenceService).isEmpty,
            "It should clear the catalogue"
        )
        #expect(
            try fetchAll(CharmArtwork.self, in: persistenceService).map(\.svg) == ["<svg></svg>"],
            "It should not touch the artwork"
        )
    }

    @Test
    func `It should keep one artwork per charm and report it as stored`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storeArtwork(StorableCharmArtwork(charmID: "coffee", svg: "old"))
        try persistenceService.storeArtwork(StorableCharmArtwork(charmID: "coffee", svg: "new"))

        // Then
        #expect(
            try fetchAll(CharmArtwork.self, in: persistenceService).map(\.svg) == ["new"],
            "It should replace the artwork"
        )
        #expect(
            try persistenceService.hasArtwork(charmID: "coffee"),
            "It should find the stored artwork"
        )
        #expect(
            try !persistenceService.hasArtwork(charmID: "tea"),
            "It should not find the artwork of another charm"
        )
    }

    @Test
    func `It should replace the given charms of the address and direction only`() throws {
        // Given
        let persistenceService = makePersistenceService()

        for (address, direction) in [("alice", CharmDirection.received), ("alice", .sent), ("bob", .received)] {
            try persistenceService.storeGivenCharms(
                address: address,
                direction: direction,
                charms: [makeGivenCharm(1, note: "Old"), makeGivenCharm(2, note: "Old")]
            )
        }

        // When
        try persistenceService.storeGivenCharms(
            address: "alice",
            direction: .received,
            charms: [makeGivenCharm(2, note: "New"), makeGivenCharm(3, note: "New")]
        )

        // Then
        #expect(
            try fetchGivenCharms(in: persistenceService) == [
                "alice/received/2/New",
                "alice/received/3/New",
                "alice/sent/1/Old",
                "alice/sent/2/Old",
                "bob/received/1/Old",
                "bob/received/2/Old"
            ],
            "It should update, add and remove rows of the given address and direction and leave the others alone"
        )
    }

    @Test
    func `It should clear the stored note when the gift no longer has one`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeGivenCharms(
            address: "alice",
            direction: .received,
            charms: [makeGivenCharm(1, note: "Thanks!")]
        )

        // When
        try persistenceService.storeGivenCharms(
            address: "alice",
            direction: .received,
            charms: [makeGivenCharm(1, note: nil)]
        )

        // Then
        let charms = try ModelContext(persistenceService.container).fetch(FetchDescriptor<GivenCharm>())

        #expect(
            charms.map(\.giftID) == [1],
            "It should keep the gift"
        )
        #expect(
            charms.map(\.note) == [nil],
            "It should not keep the old note in the store"
        )
    }

    @Test
    func `It should only clear the address and direction an empty list is stored for`() throws {
        // Given
        let persistenceService = makePersistenceService()

        for (address, direction) in [("alice", CharmDirection.received), ("alice", .sent), ("bob", .sent)] {
            try persistenceService.storeGivenCharms(
                address: address,
                direction: direction,
                charms: [makeGivenCharm(1, note: "Old")]
            )
        }

        // When
        try persistenceService.storeGivenCharms(address: "alice", direction: .sent, charms: [])

        // Then
        #expect(
            try fetchGivenCharms(in: persistenceService) == ["alice/received/1/Old", "bob/sent/1/Old"],
            "It should keep the rows of the other direction and of the other address"
        )
    }

    @Test
    func `It should keep one row of settings per address`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeSettings(makeSettings("alice", isPublic: false, showsSentCharms: true))
        try persistenceService.storeSettings(makeSettings("bob", isPublic: false, showsSentCharms: false))

        // When
        try persistenceService.storeSettings(makeSettings("alice", isPublic: true, showsSentCharms: false))

        // Then
        let settings = try fetchAll(CharmCaseSettings.self, in: persistenceService)
            .sorted { $0.address < $1.address }

        #expect(
            settings.map(\.address) == ["alice", "bob"],
            "It should replace the settings of an address instead of duplicating them"
        )
        #expect(
            settings.map { [$0.isPublic, $0.showsSentCharms] } == [[true, false], [false, false]],
            "It should only change the settings of the given address"
        )
    }

    @Test
    func `It should clear the store when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storeCatalogue([makeCharm("coffee")])
        try persistenceService.storeArtwork(StorableCharmArtwork(charmID: "coffee", svg: "<svg></svg>"))
        try persistenceService.storeGivenCharms(
            address: "alice",
            direction: .received,
            charms: [makeGivenCharm(1, note: nil)]
        )
        try persistenceService.storeSettings(makeSettings("alice", isPublic: true, showsSentCharms: true))

        #expect(
            try countRows(in: persistenceService) == [1, 1, 1, 1],
            "It should start with a row of every model"
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait { (try? countRows(in: persistenceService)) == [0, 0, 0, 0] }

        // Then
        #expect(
            try countRows(in: persistenceService) == [0, 0, 0, 0],
            "It should delete the catalogue, the artwork, the given charms and the settings"
        )
    }
}

// MARK: - Builders

extension CharmsPersistenceServiceTests {

    func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any CharmsPersistenceServiceProtocol {
        CharmsPersistenceServiceFactory().makeCharmsPersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    func makeCharm(
        _ charmID: String,
        name: String = "Charm",
        category: String = "making-doing"
    ) -> StorableCharm {
        StorableCharm(
            charmID: charmID,
            name: name,
            details: "Details",
            category: category,
            categoryName: "Category",
            isGiveable: true,
            isAutomatic: false,
            timesGiven: 1,
            url: URL(filePath: "/charmodex")
        )
    }

    func makeGivenCharm(
        _ giftID: Int,
        note: String? = nil,
        given: Double = 100
    ) -> StorableGivenCharm {
        StorableGivenCharm(
            giftID: giftID,
            charmID: "coffee",
            name: "The Coffee Charm",
            sender: "bob",
            recipient: "alice",
            isSenderFormerMember: false,
            isRecipientFormerMember: false,
            given: given,
            note: note,
            isNotePrivate: false,
            isNoteHidden: false
        )
    }

    func makeSettings(
        _ address: String,
        isPublic: Bool,
        showsSentCharms: Bool
    ) -> StorableCharmCaseSettings {
        StorableCharmCaseSettings(
            address: address,
            isPublic: isPublic,
            showsSentCharms: showsSentCharms
        )
    }

    func fetchAll<Model: PersistentModel>(
        _ model: Model.Type,
        in persistenceService: any CharmsPersistenceServiceProtocol
    ) throws -> [Model] {
        try persistenceService.container.mainContext.fetch(FetchDescriptor<Model>())
    }

    func fetchGivenCharms(
        in persistenceService: any CharmsPersistenceServiceProtocol
    ) throws -> [String] {
        try fetchAll(GivenCharm.self, in: persistenceService)
            .map { "\($0.address)/\($0.direction)/\($0.giftID)/\($0.note ?? "")" }
            .sorted()
    }

    func countRows(
        in persistenceService: any CharmsPersistenceServiceProtocol
    ) throws -> [Int] {
        try [
            fetchAll(Charm.self, in: persistenceService).count,
            fetchAll(CharmArtwork.self, in: persistenceService).count,
            fetchAll(GivenCharm.self, in: persistenceService).count,
            fetchAll(CharmCaseSettings.self, in: persistenceService).count
        ]
    }
}

// swiftlint:enable identifier_name
