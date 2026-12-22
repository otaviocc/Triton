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

import CharmsPersistenceService
import Foundation
import SwiftData
import Testing

extension CharmsPersistenceServiceTests {

    // MARK: - Tests

    @Test
    func `It should fetch the catalogue by category and then by name`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeCatalogue(
            [
                makeCharm("1", name: "Tea", category: "food"),
                makeCharm("2", name: "Zine", category: "art"),
                makeCharm("3", name: "Coffee", category: "food")
            ]
        )

        // When
        let charms = try persistenceService.container.mainContext.fetch(.makeDefault() as FetchDescriptor<Charm>)

        // Then
        #expect(
            charms.map(\.name) == ["Zine", "Coffee", "Tea"],
            "It should sort by category first and by name inside a category"
        )
    }

    @Test
    func `It should fetch the charms of an address and direction, newest first`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeGivenCharms(
            address: "alice",
            direction: .received,
            charms: [
                makeGivenCharm(4, given: 100),
                makeGivenCharm(1, given: 200),
                makeGivenCharm(3, given: 200),
                makeGivenCharm(2, given: 300)
            ]
        )
        try persistenceService.storeGivenCharms(
            address: "alice",
            direction: .sent,
            charms: [makeGivenCharm(5, given: 400)]
        )
        try persistenceService.storeGivenCharms(
            address: "bob",
            direction: .received,
            charms: [makeGivenCharm(6, given: 400)]
        )

        // When
        let received = try persistenceService.container.mainContext.fetch(.make(for: "alice", direction: .received))
        let sent = try persistenceService.container.mainContext.fetch(.make(for: "alice", direction: .sent))

        // Then
        #expect(
            received.map(\.giftID) == [2, 3, 1, 4],
            "It should sort by date and break ties by gift identifier, both newest first"
        )
        #expect(
            sent.map(\.giftID) == [5],
            "It should only fetch the charms of the address and direction"
        )
    }

    @Test
    func `It should fetch the settings of an address`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeSettings(makeSettings("alice", isPublic: true, showsSentCharms: true))
        try persistenceService.storeSettings(makeSettings("bob", isPublic: true, showsSentCharms: true))

        // When
        let descriptor: FetchDescriptor<CharmCaseSettings> = .make(for: "bob")
        let settings = try persistenceService.container.mainContext.fetch(descriptor)

        // Then
        #expect(
            settings.map(\.address) == ["bob"],
            "It should leave out the settings of other addresses"
        )
    }

    @Test
    func `It should fetch all the artwork`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeArtwork(StorableCharmArtwork(charmID: "coffee", svg: "1"))
        try persistenceService.storeArtwork(StorableCharmArtwork(charmID: "tea", svg: "2"))

        // When
        let descriptor: FetchDescriptor<CharmArtwork> = .makeDefault()
        let artwork = try persistenceService.container.mainContext.fetch(descriptor)

        // Then
        #expect(
            Set(artwork.map(\.charmID)) == ["coffee", "tea"],
            "It should fetch the artwork of every charm"
        )
    }

    @Test
    func `It should fetch the artwork of a charm`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeArtwork(StorableCharmArtwork(charmID: "coffee", svg: "1"))
        try persistenceService.storeArtwork(StorableCharmArtwork(charmID: "tea", svg: "2"))

        // When
        let descriptor: FetchDescriptor<CharmArtwork> = .make(for: "tea")
        let artwork = try persistenceService.container.mainContext.fetch(descriptor)

        // Then
        #expect(
            artwork.map(\.svg) == ["2"],
            "It should leave out the artwork of other charms"
        )
    }
}

// swiftlint:enable identifier_name
