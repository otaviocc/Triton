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
import Route
import SwiftData
import Testing
@testable import Charms

@MainActor
struct CharmItemTests {

    // MARK: - Tests

    @Test(
        arguments: [
            (0, "Given 0 times"),
            (1, "Given once"),
            (12, "Given 12 times")
        ]
    )
    func `It should describe how often a charm was given`(
        timesGiven: Int,
        expected: String
    ) {
        #expect(
            CharmItem(charm: .make("coffee", timesGiven: timesGiven)).timesGivenDescription == expected,
            "It should count the times given"
        )
    }

    @Test
    func `It should offer to give only a giveable charm`() {
        #expect(
            CharmItem(charm: .make("coffee")).giveRoute == GiveCharm(charmID: "coffee"),
            "It should preselect the charm and leave the recipient open"
        )
        #expect(
            CharmItem(charm: .make("early", isGiveable: false)).giveRoute == nil,
            "It should not offer a charm that members cannot give"
        )
    }

    @Test(
        arguments: [
            makeCharm(name: "New"),
            makeCharm(details: "New"),
            makeCharm(categoryName: "New"),
            makeCharm(isGiveable: false),
            makeCharm(timesGiven: 1)
        ]
    )
    func `It should change when a refresh updates a stored charm`(
        update: StorableCharm
    ) throws {
        // Given
        let persistenceService = CharmsPersistenceServiceFactory().makeCharmsPersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )
        let context = persistenceService.container.mainContext

        try persistenceService.storeCatalogue([Self.makeCharm()])
        let charms = try context.fetch(FetchDescriptor<Charm>())
        let items = charms.map(CharmItem.init)

        // When
        try persistenceService.storeCatalogue([update])
        let updatedCharms = try context.fetch(FetchDescriptor<Charm>())

        // Then
        #expect(
            updatedCharms == charms,
            "It should compare the models by identity, so they cannot reveal the change"
        )
        #expect(
            updatedCharms.map(CharmItem.init) != items,
            "It should reveal the change, so that sections and search results are recomputed"
        )
    }

    // MARK: - Private

    private nonisolated static func makeCharm(
        name: String = "Name",
        details: String = "Details",
        categoryName: String = "Category",
        isGiveable: Bool = true,
        timesGiven: Int = 0
    ) -> StorableCharm {
        StorableCharm(
            charmID: "coffee",
            name: name,
            details: details,
            category: "category",
            categoryName: categoryName,
            isGiveable: isGiveable,
            isAutomatic: false,
            timesGiven: timesGiven,
            url: URL(string: "https://charms.lol/charmodex#coffee")!
        )
    }
}

// swiftlint:enable identifier_name
