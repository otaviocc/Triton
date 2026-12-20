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
import PicsNetworkService
import PicsPersistenceService
import PicsRepository
import SessionServiceInterface
import SwiftData
import Testing

@MainActor
struct PicsRepositoryTests {

    @Test
    func `It should do nothing when logged out`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )

        // When
        try await repository.fetchPictures()
        try await repository.uploadPicture(
            address: "alice",
            data: Data([0x01]),
            caption: "Caption",
            alt: "Alt",
            isHidden: false,
            tags: []
        )
        try await repository.updatePicture(
            address: "alice",
            pictureID: "pic-1",
            caption: "Caption",
            alt: "Alt",
            tags: []
        )
        try await repository.deletePicture(address: "alice", pictureID: "pic-1")

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return from every method without calling the network"
        )
        #expect(
            try fetchPictures(in: repository).map(\.id) == ["pic-1"],
            "It should not delete the picture locally"
        )
    }

    @Test
    func `It should not fetch without an address`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchPictures()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should fetch the pictures of the current address and store every field`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock(
            pictures: [
                PictureResponse(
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
            ]
        )
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.fetchPictures()

        // Then
        let pictures = try fetchPictures(in: repository)
        let picture = try #require(pictures.first)

        #expect(
            networkService.calls == [.fetchPictures(address: "alice")],
            "It should fetch for the address in the session"
        )
        #expect(
            pictures.count == 1,
            "It should store every fetched picture"
        )
        #expect(
            picture.id == "pic-1"
                && picture.address == "alice"
                && picture.created == 1_700_000_001.5
                && picture.mime == "image/jpeg"
                && picture.size == 2048
                && picture.url == "https://cdn.some.pics/alice/pic-1.jpg"
                && picture.somePicsURL == "https://some.pics/alice/pic-1"
                && picture.caption == "Sunset over the bay"
                && picture.alt == "An orange sun"
                && picture.tags == ["sunset", "bay"],
            "It should store every field of the response, with the description as the caption"
        )
    }

    @Test
    func `It should replace the stored pictures of the current address only`() async throws {
        // Given
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: PicsNetworkServiceProtocolMock(pictures: [makePictureResponse(id: "pic-2")]),
            persistenceService: persistenceService,
            sessionService: SessionServiceProtocolMock(address: .address(current: "alice"))
        )

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )
        try persistenceService.storePictures(
            address: "bob",
            pictures: [makeStorablePicture(id: "pic-9", address: "bob")]
        )

        // When
        try await repository.fetchPictures()

        // Then
        #expect(
            try fetchPictures(in: repository).map { "\($0.address)/\($0.id)" } == [
                "alice/pic-2",
                "bob/pic-9"
            ],
            "It should drop the pictures of the current address the fetch no longer returns and keep other addresses"
        )
    }

    @Test
    func `It should forward the arguments when uploading, without fetching afterwards`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.uploadPicture(
            address: "bob",
            data: Data([0x01, 0x02]),
            caption: "Caption",
            alt: "Alt",
            isHidden: true,
            tags: ["one", "two"]
        )

        // Then
        #expect(
            networkService.calls == [
                .uploadPicture(
                    address: "bob",
                    data: Data([0x01, 0x02]),
                    caption: "Caption",
                    alt: "Alt",
                    isHidden: true,
                    tags: ["one", "two"]
                )
            ],
            "It should forward the arguments once, whatever the session address, and leave refetching to the caller"
        )
    }

    @Test
    func `It should forward the arguments when updating, without fetching afterwards`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.updatePicture(
            address: "bob",
            pictureID: "pic-9",
            caption: "Caption",
            alt: "Alt",
            tags: ["one"]
        )

        // Then
        #expect(
            networkService.calls == [
                .updatePicture(address: "bob", pictureID: "pic-9", caption: "Caption", alt: "Alt", tags: ["one"])
            ],
            "It should forward the arguments once, whatever the session address, and leave refetching to the caller"
        )
    }

    @Test
    func `It should delete the picture remotely and locally`() async throws {
        // Given
        let networkService = PicsNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        try persistenceService.storePictures(
            address: "bob",
            pictures: [
                makeStorablePicture(id: "pic-8", address: "bob"),
                makeStorablePicture(id: "pic-9", address: "bob")
            ]
        )

        // When
        try await repository.deletePicture(address: "bob", pictureID: "pic-8")

        // Then
        #expect(
            networkService.calls == [.deletePicture(address: "bob", pictureID: "pic-8")],
            "It should forward the address and picture ID"
        )
        #expect(
            try fetchPictures(in: repository).map(\.id) == ["pic-9"],
            "It should remove the deleted picture from the store"
        )
    }

    @Test
    func `It should be deallocated once it is no longer referenced`() async throws {
        // Given
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(
                networkService: PicsNetworkServiceProtocolMock(pictures: [makePictureResponse(id: "pic-1")])
            )
            weakRepository = repository as AnyObject

            try await repository.fetchPictures()

            #expect(
                try fetchPictures(in: repository).count == 1,
                "It should have stored the fetched picture"
            )
        }

        // When
        await wait { weakRepository == nil }

        // Then
        #expect(
            weakRepository == nil,
            "It should not be kept alive by the work it started"
        )
    }
}

// MARK: - Builders

extension PicsRepositoryTests {

    func makeRepository(
        networkService: PicsNetworkServiceProtocolMock,
        persistenceService: (any PicsPersistenceServiceProtocol)? = nil,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice"))
    ) -> any PicsRepositoryProtocol {
        PicsRepositoryFactory().makePicsRepository(
            networkService: networkService,
            persistenceService: persistenceService ?? makePersistenceService(),
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    func makePersistenceService() -> any PicsPersistenceServiceProtocol {
        PicsPersistenceServiceFactory().makePicsPersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )
    }

    func makePictureResponse(
        id: String
    ) -> PictureResponse {
        PictureResponse(
            id: id,
            address: "alice",
            created: 1_700_000_000,
            mime: "image/jpeg",
            size: 1024,
            url: "https://cdn.some.pics/alice/\(id).jpg",
            somePicsURL: "https://some.pics/alice/\(id)",
            tags: []
        )
    }

    func makeStorablePicture(
        id: String,
        address: String = "alice"
    ) -> StorablePicture {
        StorablePicture(
            id: id,
            address: address,
            created: 1_700_000_000,
            mime: "image/jpeg",
            size: 1024,
            url: "https://cdn.some.pics/\(address)/\(id).jpg",
            somePicsURL: "https://some.pics/\(address)/\(id)",
            tags: []
        )
    }

    func fetchPictures(
        in repository: any PicsRepositoryProtocol
    ) throws -> [SomePicture] {
        try repository.picturesContainer.mainContext.fetch(
            FetchDescriptor<SomePicture>(sortBy: [.init(\.address), .init(\.id)])
        )
    }
}

// swiftlint:enable identifier_name
