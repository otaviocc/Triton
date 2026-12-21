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
import Testing
import WebpageNetworkService

struct WebpageNetworkServiceTests {

    @Test
    func `It should yield the fetched webpage into the stream`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makeWebpageData(content: "# Hello", modified: "1700000000")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.webpageStream().makeAsyncIterator()

        // When
        try await networkService.fetchWebpage(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched == makeFetchedWebpage(address: "alice", content: "# Hello", timestamp: 1_700_000_000),
            "It should map the content and the modification time of the response and pair them with the address"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/address/alice/web", body: nil)
            ],
            "It should request the webpage of the given address"
        )
    }

    @Test
    func `It should map a modification time that is not a number to zero`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makeWebpageData(content: "# Hello", modified: "2026-12-20 11:56:52")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.webpageStream().makeAsyncIterator()

        // When
        try await networkService.fetchWebpage(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched?.webpage.timestamp == 0,
            "It should fall back to a zero timestamp"
        )
    }

    @Test
    func `It should publish the webpage without refetching or yielding it`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .update("alice"): makeUpdateWebpageData(),
                .fetch("alice"): makeWebpageData(content: "# Fetched", modified: "1")
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.webpageStream().makeAsyncIterator()

        // When
        try await networkService.updateWebpage(address: "alice", content: "# Hello")

        let requests = await networkClient.requests
        try await networkService.fetchWebpage(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            requests.map(\.method) == [.post],
            "It should only send the POST request, without a follow-up GET"
        )
        #expect(
            requests.map(\.path) == ["/address/alice/web"],
            "It should publish to the given address"
        )
        #expect(
            try decodeBody(of: requests.first) == UpdateBody(content: "# Hello", publish: true),
            "It should send the content and ask to publish it"
        )
        #expect(
            fetched == makeFetchedWebpage(address: "alice", content: "# Fetched", timestamp: 1),
            "It should only yield the webpage of the later fetch"
        )
    }

    @Test
    func `It should throw and yield nothing when fetching fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makeWebpageData(content: "# Hello", modified: "1")],
            failingEndpoints: [.fetch("alice")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.webpageStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.fetchWebpage(for: "alice")
        }

        await networkClient.setFailing(false, for: .fetch("alice"))
        try await networkService.fetchWebpage(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched == makeFetchedWebpage(address: "alice", content: "# Hello", timestamp: 1),
            "It should only yield the webpage of the successful fetch"
        )
    }

    @Test
    func `It should throw and yield nothing when publishing fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makeWebpageData(content: "# Fetched", modified: "1")],
            failingEndpoints: [.update("alice")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.webpageStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.updateWebpage(address: "alice", content: "# Hello")
        }

        let requestsAfterFailure = await networkClient.requests.count
        try await networkService.fetchWebpage(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            requestsAfterFailure == 1,
            "It should not send anything after the failed POST"
        )
        #expect(
            fetched == makeFetchedWebpage(address: "alice", content: "# Fetched", timestamp: 1),
            "It should only yield the webpage of the successful fetch"
        )
    }

    // MARK: - Private

    private struct UpdateBody: Decodable, Equatable {

        let content: String
        let publish: Bool
    }

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any WebpageNetworkServiceProtocol {
        WebpageNetworkServiceFactory().makeWebpageNetworkService(
            networkClient: networkClient
        )
    }

    private func makeFetchedWebpage(
        address: String,
        content: String,
        timestamp: Double
    ) -> FetchedWebpage {
        FetchedWebpage(
            address: address,
            webpage: WebResponse(
                markdownContent: content,
                timestamp: timestamp
            )
        )
    }

    private func makeWebpageData(
        content: String,
        modified: String
    ) -> Data {
        let response: [String: Any] = [
            "request": ["status_code": 200, "success": true],
            "response": [
                "message": "OK",
                "content": content,
                "type": "profile",
                "theme": "default",
                "css": "",
                "head": "",
                "verified": 1,
                "pfp": "",
                "metadata": "{}",
                "branding": "default",
                "modified": modified
            ]
        ]

        return (try? JSONSerialization.data(withJSONObject: response)) ?? Data()
    }

    private func makeUpdateWebpageData() -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"Saved"}}"#.utf8
        )
    }

    private func decodeBody(
        of request: NetworkClientProtocolMock.Request?
    ) throws -> UpdateBody? {
        guard let body = request?.body else { return nil }

        return try JSONDecoder().decode(UpdateBody.self, from: body)
    }
}

// MARK: - Private

private extension NetworkClientProtocolMock.Endpoint {

    static func fetch(
        _ address: String
    ) -> Self {
        .init(method: .get, path: "/address/\(address)/web")
    }

    static func update(
        _ address: String
    ) -> Self {
        .init(method: .post, path: "/address/\(address)/web")
    }
}

// swiftlint:enable identifier_name
