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
import PicsPersistenceService
import SwiftData
import Testing

@MainActor
struct PicsPersistenceServiceTests {

    @Test
    func `It should insert the stored pictures with every field`() throws {
        // Given
        let persistenceService = makePersistenceService()

        // When
        try persistenceService.storePictures(
            address: "alice",
            pictures: [
                makeSunsetPicture(),
                StorablePicture(
                    id: "pic-2",
                    address: "alice",
                    created: 1_600_000_002,
                    mime: "image/png",
                    size: 4096,
                    url: "https://cdn.some.pics/alice/pic-2.png",
                    somePicsURL: "https://some.pics/alice/pic-2",
                    tags: []
                )
            ]
        )

        // Then
        let pictures = try fetchPictures(in: persistenceService)
        let first = try #require(pictures.first)
        let last = try #require(pictures.last)

        #expect(
            pictures.map(\.id) == ["pic-1", "pic-2"],
            "It should insert one row per picture"
        )
        #expect(
            first.address == "alice"
                && first.created == 1_700_000_001.5
                && first.mime == "image/jpeg"
                && first.size == 2048
                && first.url == "https://cdn.some.pics/alice/pic-1.jpg"
                && first.somePicsURL == "https://some.pics/alice/pic-1"
                && first.caption == "Sunset over the bay"
                && first.alt == "An orange sun"
                && first.tags == ["sunset", "bay"],
            "It should keep every field of the picture, storing the description as the caption"
        )
        #expect(
            last.caption == nil && last.alt == nil && last.tags.isEmpty,
            "It should keep a missing caption and alt text nil"
        )
        #expect(
            try fetchTags(in: persistenceService) == ["alice/bay", "alice/sunset"],
            "It should store one tag row per tag title under the address"
        )
    }

    @Test
    func `It should replace the pictures of the address with the new list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1"), makeStorablePicture(id: "pic-2")]
        )
        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob")]
        )

        // When
        try persistenceService.storePictures(
            address: "alice",
            pictures: [
                makeStorablePicture(id: "pic-2", caption: "Edited caption"),
                makeStorablePicture(id: "pic-3")
            ]
        )

        // Then
        let pictures = try fetchPictures(in: persistenceService)

        #expect(
            pictures.filter { $0.address == "alice" }.map(\.id) == ["pic-2", "pic-3"],
            "It should remove the pictures the new list no longer contains and insert the new ones"
        )
        #expect(
            pictures.first { $0.id == "pic-2" }?.caption == "Edited caption",
            "It should replace the stored fields of a picture with the same ID"
        )
        #expect(
            pictures.filter { $0.address == "bob" }.map(\.id) == ["pic-9"],
            "It should leave the pictures of other addresses untouched"
        )
    }

    @Test
    func `It should remove every picture of the address when storing an empty list`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )
        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob")]
        )

        // When
        try persistenceService.storePictures(address: "alice", pictures: [])

        // Then
        #expect(
            try fetchPictures(in: persistenceService).map(\.address) == ["bob"],
            "It should only remove the pictures of the given address"
        )
    }

    @Test
    func `It should replace the tags of the address only, keeping the tags of other addresses`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1", tags: ["sunset", "bay"])]
        )
        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob", tags: ["cats", "bay"])]
        )

        // When
        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1", tags: ["bay", "dunes"])]
        )

        // Then
        #expect(
            try fetchTags(in: persistenceService) == ["alice/bay", "alice/dunes", "bob/bay", "bob/cats"],
            "It should replace the tags of alice, keep the tags of bob and let both hold a tag titled bay"
        )
        #expect(
            try persistenceService.container.mainContext
                .fetch(SomeTag.fetchDescriptor(for: "bob"))
                .map(\.title) == ["bay", "cats"],
            "It should fetch only the tags of the given address, sorted by title"
        )
        #expect(
            try fetchPictures(in: persistenceService).first { $0.id == "pic-9" }?.tags == ["cats", "bay"],
            "It should keep the tags stored on the pictures of the other address"
        )
    }

    @Test
    func `It should delete a single picture of the given address`() throws {
        // Given
        let persistenceService = makePersistenceService()

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1"), makeStorablePicture(id: "pic-2")]
        )
        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob")]
        )

        // When
        try persistenceService.deletePicture(address: "alice", pictureID: "pic-1")
        try persistenceService.deletePicture(address: "alice", pictureID: "pic-9")

        // Then
        #expect(
            try fetchPictures(in: persistenceService).map { "\($0.address)/\($0.id)" } == [
                "alice/pic-2",
                "bob/pic-9"
            ],
            "It should only delete the picture whose ID and address both match"
        )
    }

    @Test
    func `It should clear the store when the user logs out`() async throws {
        // Given
        let authSessionService = AuthSessionServiceProtocolMock()
        let persistenceService = makePersistenceService(authSessionService: authSessionService)

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1", tags: ["sunset"])]
        )
        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob", tags: ["cats"])]
        )

        await wait { authSessionService.logoutObserverCount == 1 }

        // When
        authSessionService.logOut()

        await wait {
            (try? fetchPictures(in: persistenceService).isEmpty) == true
                && (try? fetchTags(in: persistenceService).isEmpty) == true
        }

        // Then
        #expect(
            try fetchPictures(in: persistenceService).isEmpty,
            "It should delete the pictures of every address"
        )
        #expect(
            try fetchTags(in: persistenceService).isEmpty,
            "It should delete the tags of every address"
        )
    }

    // MARK: - Private

    private func makePersistenceService(
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any PicsPersistenceServiceProtocol {
        PicsPersistenceServiceFactory().makePicsPersistenceService(
            inMemory: true,
            authSessionService: authSessionService
        )
    }

    private func makeSunsetPicture() -> StorablePicture {
        StorablePicture(
            id: "pic-1",
            address: "alice",
            created: 1_700_000_001.5,
            mime: "image/jpeg",
            size: 2048,
            url: "https://cdn.some.pics/alice/pic-1.jpg",
            somePicsURL: "https://some.pics/alice/pic-1",
            description: "Sunset over the bay",
            alt: "An orange sun",
            tags: ["sunset", "bay"]
        )
    }

    private func makeStorablePicture(
        id: String,
        address: String = "alice",
        caption: String = "Caption",
        tags: [String] = []
    ) -> StorablePicture {
        StorablePicture(
            id: id,
            address: address,
            created: 1_700_000_000,
            mime: "image/jpeg",
            size: 1024,
            url: "https://cdn.some.pics/\(address)/\(id).jpg",
            somePicsURL: "https://some.pics/\(address)/\(id)",
            description: caption,
            alt: "Alt text",
            tags: tags
        )
    }

    private func fetchPictures(
        in persistenceService: any PicsPersistenceServiceProtocol
    ) throws -> [SomePicture] {
        try persistenceService.container.mainContext.fetch(
            FetchDescriptor<SomePicture>(sortBy: [.init(\.id)])
        )
    }

    private func fetchTags(
        in persistenceService: any PicsPersistenceServiceProtocol
    ) throws -> [String] {
        try persistenceService.container.mainContext
            .fetch(FetchDescriptor<SomeTag>(sortBy: [.init(\.address), .init(\.title)]))
            .map { "\($0.address)/\($0.title)" }
    }
}

// swiftlint:enable identifier_name
