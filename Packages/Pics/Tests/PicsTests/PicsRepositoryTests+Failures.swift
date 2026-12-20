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
import PicsRepository
import Testing

extension PicsRepositoryTests {

    @Test
    func `It should propagate the network error and keep the store when fetching fails`() async throws {
        // Given
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: PicsNetworkServiceProtocolMock(
                pictures: [makePictureResponse(id: "pic-2")],
                shouldFail: true
            ),
            persistenceService: persistenceService
        )

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )

        // When
        await #expect(
            throws: PicsNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.fetchPictures()
        }

        // Then
        #expect(
            try fetchPictures(in: repository).map(\.id) == ["pic-1"],
            "It should leave the stored pictures as they were"
        )
    }

    @Test
    func `It should propagate the network error when uploading fails`() async {
        // Given
        let repository = makeRepository(
            networkService: PicsNetworkServiceProtocolMock(shouldFail: true)
        )

        // When
        let upload = {
            try await repository.uploadPicture(
                address: "alice",
                data: Data([0x01]),
                caption: "Caption",
                alt: "Alt",
                isHidden: false,
                tags: []
            )
        }

        // Then
        await #expect(
            throws: PicsNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await upload()
        }
    }

    @Test
    func `It should propagate the network error when updating fails`() async {
        // Given
        let repository = makeRepository(
            networkService: PicsNetworkServiceProtocolMock(shouldFail: true)
        )

        // When
        let update = {
            try await repository.updatePicture(
                address: "alice",
                pictureID: "pic-1",
                caption: "Caption",
                alt: "Alt",
                tags: []
            )
        }

        // Then
        await #expect(
            throws: PicsNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await update()
        }
    }

    @Test
    func `It should keep the local picture when the remote deletion fails`() async throws {
        // Given
        let persistenceService = makePersistenceService()
        let repository = makeRepository(
            networkService: PicsNetworkServiceProtocolMock(shouldFail: true),
            persistenceService: persistenceService
        )

        try persistenceService.storePictures(
            address: "alice",
            pictures: [makeStorablePicture(id: "pic-1")]
        )

        // When
        await #expect(
            throws: PicsNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.deletePicture(address: "alice", pictureID: "pic-1")
        }

        // Then
        #expect(
            try fetchPictures(in: repository).map(\.id) == ["pic-1"],
            "It should not delete the picture locally"
        )
    }
}

// swiftlint:enable identifier_name
