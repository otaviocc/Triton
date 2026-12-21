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
import MicroClient
import MicroClientTestSupport
import PicsNetworkService
import Testing

struct PicsNetworkServiceTests {

    @Test
    func `It should return the fetched pictures with every field mapped`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makePicturesData(pictures: [makeSunsetJSON(), makeHarbourJSON()])]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let pictures = try await networkService.fetchPictures(for: "alice")

        // Then
        #expect(
            pictures == [
                PictureResponse(
                    id: "pic-1",
                    address: "alice",
                    created: 1_700_000_001.5,
                    mime: "image/jpeg",
                    size: 2048,
                    url: "https://cdn.some.pics/alice/pic-1.jpg",
                    somePicsURL: "https://some.pics/alice/pic-1",
                    description: "Sunset over the bay",
                    alt: "An orange sun sinking into calm water",
                    tags: ["sunset", "bay"]
                ),
                PictureResponse(
                    id: "pic-2",
                    address: "alice-photos",
                    created: 1_600_000_002,
                    mime: "image/png",
                    size: 4096,
                    url: "https://cdn.some.pics/alice/pic-2.png",
                    somePicsURL: "https://some.pics/alice/pic-2",
                    description: nil,
                    alt: nil,
                    tags: []
                )
            ],
            "It should map every field of every picture in the response, keeping missing captions and alt text nil"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/address/alice/pics", body: nil)
            ],
            "It should request the pictures of the given address"
        )
    }

    @Test(arguments: [true, false])
    func `It should upload the picture and then set its metadata`(
        isHidden: Bool
    ) async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .upload("alice"): makeUploadOrEditData(id: "pic-42"),
                .edit("alice", "pic-42"): makeUploadOrEditData(id: "pic-42")
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        let imageData = Data([0x89, 0x50, 0x4E, 0x47])

        // When
        try await networkService.uploadPicture(
            address: "alice",
            data: imageData,
            caption: "Sunset",
            alt: "An orange sun",
            isHidden: isHidden,
            tags: ["sunset", "bay"]
        )

        // Then
        let requests = await networkClient.requests
        var expectedMetadata: [String: Any] = [
            "description": "Sunset",
            "alt_text": "An orange sun",
            "tags": "sunset,bay"
        ]

        if isHidden {
            expectedMetadata["hide_from_public"] = true
        }

        #expect(
            requests.map(\.method) == [.post, .put],
            "It should upload the picture before setting its metadata"
        )
        #expect(
            requests.map(\.path) == ["/address/alice/pics/upload", "/address/alice/pics/pic-42"],
            "It should upload to the given address and edit the picture with the ID the upload returned"
        )
        #expect(
            try decodeBody(of: requests.first) == ["pic": imageData.base64EncodedString()],
            "It should send the image data encoded in Base64"
        )
        #expect(
            try decodeBody(of: requests.last) == expectedMetadata as NSDictionary,
            "It should send the caption, alt text and comma-separated tags, and only send the hidden flag when it is true"
        )
    }

    @Test
    func `It should update the metadata of a picture without touching its visibility`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.edit("alice", "pic-1"): makeUploadOrEditData(id: "pic-1")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.updatePicture(
            address: "alice",
            pictureID: "pic-1",
            caption: "New caption",
            alt: "New alt text",
            tags: ["one", "two"]
        )

        // Then
        let requests = await networkClient.requests

        #expect(
            requests.map(\.method) == [.put],
            "It should only send the PUT request, without a follow-up GET"
        )
        #expect(
            requests.map(\.path) == ["/address/alice/pics/pic-1"],
            "It should edit the given picture of the given address"
        )
        #expect(
            try decodeBody(of: requests.first) == [
                "description": "New caption",
                "alt_text": "New alt text",
                "tags": "one,two"
            ],
            "It should send the caption, alt text and comma-separated tags without the hidden flag"
        )
    }

    @Test
    func `It should delete a picture without refetching the list`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock()
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.deletePicture(address: "alice", pictureID: "pic-1")

        // Then
        #expect(
            await networkClient.requests == [
                .init(method: .delete, path: "/address/alice/pics/pic-1", body: nil)
            ],
            "It should only send the DELETE request for the given picture, without a follow-up GET"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should throw when a request fails`(
        operation: Operation
    ) async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makePicturesData(pictures: [makeSunsetJSON()])],
            failingEndpoints: [operation.endpoint]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let request = { try await operation.perform(on: networkService) }

        // Then
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error instead of returning"
        ) {
            try await request()
        }
    }

    @Test(
        arguments: [
            (NetworkClientProtocolMock.Endpoint.upload("alice"), [HTTPMethod.post]),
            (.edit("alice", "pic-42"), [.post, .put])
        ]
    )
    func `It should throw and stop at the failing step when uploading fails`(
        failingEndpoint: NetworkClientProtocolMock.Endpoint,
        expectedMethods: [HTTPMethod]
    ) async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.upload("alice"): makeUploadOrEditData(id: "pic-42")],
            failingEndpoints: [failingEndpoint]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.uploadPicture(
                address: "alice",
                data: Data([0x01]),
                caption: "Sunset",
                alt: "An orange sun",
                isHidden: false,
                tags: []
            )
        }

        // Then
        #expect(
            await networkClient.requests.map(\.method) == expectedMethods,
            "It should send nothing after the failing step and not undo an upload that succeeded"
        )
    }

    // MARK: - Private

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any PicsNetworkServiceProtocol {
        PicsNetworkServiceFactory().makePicsNetworkService(
            networkClient: networkClient
        )
    }

    private func makeSunsetJSON() -> [String: Any] {
        [
            "id": "pic-1",
            "address": "alice",
            "created": 1_700_000_001.5,
            "mime": "image/jpeg",
            "size": 2048,
            "url": "https://cdn.some.pics/alice/pic-1.jpg",
            "some_pics_url": "https://some.pics/alice/pic-1",
            "description": "Sunset over the bay",
            "alt": "An orange sun sinking into calm water",
            "tags": ["sunset", "bay"]
        ]
    }

    private func makeHarbourJSON() -> [String: Any] {
        [
            "id": "pic-2",
            "address": "alice-photos",
            "created": 1_600_000_002,
            "mime": "image/png",
            "size": 4096,
            "url": "https://cdn.some.pics/alice/pic-2.png",
            "some_pics_url": "https://some.pics/alice/pic-2",
            "tags": [String]()
        ]
    }

    private func makePicturesData(
        pictures: [[String: Any]]
    ) -> Data {
        let response: [String: Any] = [
            "request": ["status_code": 200, "success": true],
            "response": ["message": "OK", "pics": pictures]
        ]

        return (try? JSONSerialization.data(withJSONObject: response)) ?? Data()
    }

    private func makeUploadOrEditData(
        id: String
    ) -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","id":"\#(id)"}}"#.utf8
        )
    }

    private func decodeBody(
        of request: NetworkClientProtocolMock.Request?
    ) throws -> NSDictionary? {
        guard let body = request?.body else { return nil }

        return try JSONSerialization.jsonObject(with: body) as? NSDictionary
    }
}

// MARK: - Nested types

extension PicsNetworkServiceTests {

    enum Operation: CaseIterable {

        case fetch
        case update
        case delete

        var endpoint: NetworkClientProtocolMock.Endpoint {
            switch self {
            case .fetch: .fetch("alice")
            case .update: .edit("alice", "pic-1")
            case .delete: .delete("alice", "pic-1")
            }
        }

        func perform(
            on networkService: any PicsNetworkServiceProtocol
        ) async throws {
            switch self {
            case .fetch:
                _ = try await networkService.fetchPictures(for: "alice")
            case .update:
                try await networkService.updatePicture(
                    address: "alice",
                    pictureID: "pic-1",
                    caption: "New caption",
                    alt: "New alt text",
                    tags: []
                )
            case .delete:
                try await networkService.deletePicture(address: "alice", pictureID: "pic-1")
            }
        }
    }
}

// MARK: - Private

private extension NetworkClientProtocolMock.Endpoint {

    static func fetch(
        _ address: String
    ) -> Self {
        .init(method: .get, path: "/address/\(address)/pics")
    }

    static func upload(
        _ address: String
    ) -> Self {
        .init(method: .post, path: "/address/\(address)/pics/upload")
    }

    static func edit(
        _ address: String,
        _ pictureID: String
    ) -> Self {
        .init(method: .put, path: "/address/\(address)/pics/\(pictureID)")
    }

    static func delete(
        _ address: String,
        _ pictureID: String
    ) -> Self {
        .init(method: .delete, path: "/address/\(address)/pics/\(pictureID)")
    }
}

// swiftlint:enable identifier_name
