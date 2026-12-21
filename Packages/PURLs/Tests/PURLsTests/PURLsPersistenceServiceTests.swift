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
import PURLsPersistenceService
import SwiftData
import Testing

@MainActor
struct PURLsPersistenceServiceTests {

    @Test
    func `It should insert the stored PURLs`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storePURLs(
            address: "alice",
            purls: [makeStorablePURL(name: "blog"), makeStorablePURL(name: "code")]
        )

        // Then
        let purls = try fetchPURLs(in: persistenceService)

        #expect(
            purls.map(\.name) == ["blog", "code"],
            "It should insert one row per PURL"
        )
        #expect(
            purls.allSatisfy { $0.address == "alice" },
            "It should keep the address of each PURL"
        )
        #expect(
            purls.first?.url == URL(string: "https://example.com/blog"),
            "It should keep the URL of each PURL"
        )
        #expect(
            purls.first?.hostname == "example.com",
            "It should derive the hostname from the URL"
        )
    }

    @Test
    func `It should remove the PURLs a new list no longer contains`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePURLs(
            address: "alice",
            purls: [makeStorablePURL(name: "blog"), makeStorablePURL(name: "code")]
        )
        try persistenceService.storePURLs(
            address: "bob",
            purls: [makeStorablePURL(name: "blog", address: "bob")]
        )

        // When
        try persistenceService.storePURLs(
            address: "alice",
            purls: [makeStorablePURL(name: "code"), makeStorablePURL(name: "wiki")]
        )

        // Then
        let purls = try fetchPURLs(in: persistenceService)

        #expect(
            purls.filter { $0.address == "alice" }.map(\.name) == ["code", "wiki"],
            "It should replace the stored PURLs of the address with the new list"
        )
        #expect(
            purls.filter { $0.address == "bob" }.map(\.name) == ["blog"],
            "It should leave the PURLs of other addresses untouched"
        )
    }

    @Test
    func `It should remove every PURL of the address when storing an empty list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePURLs(
            address: "alice",
            purls: [makeStorablePURL(name: "blog")]
        )
        try persistenceService.storePURLs(
            address: "bob",
            purls: [makeStorablePURL(name: "blog", address: "bob")]
        )

        // When
        try persistenceService.storePURLs(address: "alice", purls: [])

        // Then
        let purls = try fetchPURLs(in: persistenceService)

        #expect(
            purls.map(\.address) == ["bob"],
            "It should only remove the PURLs of the given address"
        )
    }

    @Test
    func `It should delete a single PURL`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePURLs(
            address: "alice",
            purls: [makeStorablePURL(name: "blog"), makeStorablePURL(name: "code")]
        )
        try persistenceService.storePURLs(
            address: "bob",
            purls: [makeStorablePURL(name: "blog", address: "bob")]
        )

        // When
        try persistenceService.deletePURL(address: "alice", name: "blog")

        // Then
        let purls = try fetchPURLs(in: persistenceService)

        #expect(
            purls.map { "\($0.address)/\($0.name)" } == ["bob/blog", "alice/code"],
            "It should only delete the PURL with the given address and name"
        )
    }

    @Test
    func `It should clear the store when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storePURLs(
            address: "alice",
            purls: [makeStorablePURL(name: "blog")]
        )
        try persistenceService.storePURLs(
            address: "bob",
            purls: [makeStorablePURL(name: "code", address: "bob")]
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait { (try? fetchPURLs(in: persistenceService).isEmpty) == true }

        // Then
        #expect(
            try fetchPURLs(in: persistenceService).isEmpty,
            "It should delete the PURLs of every address"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any PURLsPersistenceServiceProtocol {
        PURLsPersistenceServiceFactory().makePURLsPersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    private func makeStorablePURL(
        name: String,
        address: String = "alice"
    ) -> StorablePURL {
        StorablePURL(
            name: name,
            url: URL(string: "https://example.com/\(name)")!,
            address: address
        )
    }

    private func fetchPURLs(
        in persistenceService: any PURLsPersistenceServiceProtocol
    ) throws -> [PURL] {
        try persistenceService.container.mainContext.fetch(
            FetchDescriptor<PURL>(
                sortBy: [.init(\.address, order: .reverse), .init(\.name)]
            )
        )
    }
}

// swiftlint:enable identifier_name
