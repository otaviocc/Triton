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
import SwiftData
import Testing
import WebpagePersistenceService

@MainActor
struct WebpagePersistenceServiceTests {

    @Test
    func `It should insert the stored webpage`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# Hello", timestamp: 100)
        )

        // Then
        let webpages = try fetchWebpages(in: persistenceService)

        #expect(
            webpages.count == 1,
            "It should insert one row"
        )
        #expect(
            webpages.first?.address == "alice",
            "It should keep the address of the webpage"
        )
        #expect(
            webpages.first?.markdown == "# Hello",
            "It should keep the content of the webpage"
        )
        #expect(
            webpages.first?.timestamp == 100,
            "It should keep the timestamp of the webpage"
        )
    }

    @Test
    func `It should replace the stored webpage with the same address and timestamp`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# Draft", timestamp: 100)
        )
        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# Bob", timestamp: 100, address: "bob")
        )

        // When
        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# Final", timestamp: 100)
        )

        // Then
        let webpages = try fetchWebpages(in: persistenceService)

        #expect(
            webpages.filter { $0.address == "alice" }.map(\.markdown) == ["# Final"],
            "It should keep a single row per address and timestamp, with the latest content"
        )
        #expect(
            webpages.filter { $0.address == "bob" }.map(\.markdown) == ["# Bob"],
            "It should leave the webpages of other addresses untouched"
        )
    }

    @Test
    func `It should keep every version with a different timestamp`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# First", timestamp: 100)
        )
        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# Bob", timestamp: 150, address: "bob")
        )

        // When
        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# Second", timestamp: 200)
        )

        // Then
        let webpages = try fetchWebpages(in: persistenceService)

        #expect(
            webpages.filter { $0.address == "alice" }.map(\.markdown) == ["# Second", "# First"],
            "It should add a new version instead of replacing the previous one"
        )
        #expect(
            webpages.filter { $0.address == "bob" }.map(\.markdown) == ["# Bob"],
            "It should leave the webpages of other addresses untouched"
        )
    }

    @Test
    func `It should clear the store when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# Alice", timestamp: 100)
        )
        try persistenceService.storeWebpage(
            webpage: makeStorableWebpage(markdown: "# Bob", timestamp: 200, address: "bob")
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait { (try? fetchWebpages(in: persistenceService).isEmpty) == true }

        // Then
        #expect(
            try fetchWebpages(in: persistenceService).isEmpty,
            "It should delete the webpages of every address"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any WebpagePersistenceServiceProtocol {
        WebpagePersistenceServiceFactory().makeWebpagePersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    private func makeStorableWebpage(
        markdown: String,
        timestamp: Double,
        address: String = "alice"
    ) -> StorableWebpage {
        StorableWebpage(
            markdownContent: markdown,
            timestamp: timestamp,
            address: address
        )
    }

    private func fetchWebpages(
        in persistenceService: any WebpagePersistenceServiceProtocol
    ) throws -> [Webpage] {
        try persistenceService.container.mainContext.fetch(
            FetchDescriptor<Webpage>.makeDefault()
        )
    }
}

// swiftlint:enable identifier_name
