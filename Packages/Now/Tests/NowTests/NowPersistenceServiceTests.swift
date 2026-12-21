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
import NowPersistenceService
import SwiftData
import Testing

@MainActor
struct NowPersistenceServiceTests {

    @Test
    func `It should insert the stored now page`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storeNowPage(
            nowPage: makeStorableNow(markdown: "Reading", timestamp: 1, listed: false, submitted: true)
        )

        // Then
        let nowPages = try fetchNowPages(in: persistenceService)

        #expect(
            nowPages.count == 1,
            "It should insert one row"
        )
        #expect(
            nowPages.first?.markdown == "Reading",
            "It should keep the markdown content"
        )
        #expect(
            nowPages.first?.timestamp == 1,
            "It should keep the timestamp"
        )
        #expect(
            nowPages.first?.listed == false,
            "It should keep the listed flag"
        )
        #expect(
            nowPages.first?.submitted == true,
            "It should keep the submitted flag"
        )
        #expect(
            nowPages.first?.address == "alice",
            "It should keep the address"
        )
    }

    @Test
    func `It should replace the stored now page with the same address and timestamp`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeNowPage(
            nowPage: makeStorableNow(markdown: "Reading", timestamp: 1, listed: false)
        )
        try persistenceService.storeNowPage(
            nowPage: makeStorableNow(markdown: "Reading", timestamp: 1, address: "bob")
        )

        // When
        try persistenceService.storeNowPage(
            nowPage: makeStorableNow(markdown: "Writing", timestamp: 1, listed: true)
        )

        // Then
        let nowPages = try fetchNowPages(in: persistenceService)

        #expect(
            nowPages.filter { $0.address == "alice" }.map(\.markdown) == ["Writing"],
            "It should keep a single row for the address and timestamp, with the new content"
        )
        #expect(
            nowPages.first { $0.address == "alice" }?.listed == true,
            "It should update the listed flag of the replaced row"
        )
        #expect(
            nowPages.filter { $0.address == "bob" }.map(\.markdown) == ["Reading"],
            "It should leave the now pages of other addresses untouched"
        )
    }

    @Test
    func `It should keep every version stored with a different timestamp`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeNowPage(
            nowPage: makeStorableNow(markdown: "Reading", timestamp: 1, address: "bob")
        )

        // When
        for timestamp in 1...4 {
            try persistenceService.storeNowPage(
                nowPage: makeStorableNow(markdown: "Version \(timestamp)", timestamp: Double(timestamp))
            )
        }

        // Then
        let nowPages = try fetchNowPages(in: persistenceService)
        let aliceVersions = nowPages.filter { $0.address == "alice" }.map(\.markdown)

        #expect(
            aliceVersions == ["Version 4", "Version 3", "Version 2", "Version 1"],
            "It should add a row per timestamp without pruning older versions"
        )
        #expect(
            nowPages.filter { $0.address == "bob" }.map(\.markdown) == ["Reading"],
            "It should leave the now pages of other addresses untouched"
        )
    }

    @Test
    func `It should clear the store when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storeNowPage(
            nowPage: makeStorableNow(markdown: "Reading", timestamp: 1)
        )
        try persistenceService.storeNowPage(
            nowPage: makeStorableNow(markdown: "Writing", timestamp: 2, address: "bob")
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait { (try? fetchNowPages(in: persistenceService).isEmpty) == true }

        // Then
        #expect(
            try fetchNowPages(in: persistenceService).isEmpty,
            "It should delete the now pages of every address"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any NowPersistenceServiceProtocol {
        NowPersistenceServiceFactory().makeNowPersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    private func makeStorableNow(
        markdown: String,
        timestamp: Double,
        listed: Bool = true,
        submitted: Bool = true,
        address: String = "alice"
    ) -> StorableNow {
        StorableNow(
            markdownContent: markdown,
            timestamp: timestamp,
            listed: listed,
            submitted: submitted,
            address: address
        )
    }

    private func fetchNowPages(
        in persistenceService: any NowPersistenceServiceProtocol
    ) throws -> [Now] {
        try persistenceService.container.mainContext.fetch(
            FetchDescriptor<Now>.makeDefault()
        )
    }
}

// swiftlint:enable identifier_name
