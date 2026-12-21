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
import StatusNetworkService
import Testing

struct StatusNetworkServiceTests {

    @Test
    func `It should return the mapped latest statuses`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.init(method: .get, path: "/statuslog/latest"): makeStatusesData()]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let statuses = try await networkService.fetchStatuses()

        // Then
        #expect(
            statuses.map(\.id) == ["status-1", "status-2"],
            "It should map the ID of every status in response order"
        )
        #expect(
            statuses.map(\.address) == ["alice", "bob"],
            "It should map the address of every status"
        )
        #expect(
            statuses.map(\.timestamp) == ["1700000000", "1700000500"],
            "It should map the creation time to the timestamp"
        )
        #expect(
            statuses.map(\.emojiIcon) == ["🚀", "☕️"],
            "It should map the emoji to the emoji icon"
        )
        #expect(
            statuses.map(\.markdownContent) == ["Shipping **today**", "Coffee time"],
            "It should map the content to the Markdown content"
        )
        #expect(
            statuses.map(\.externalURL) == [URL(string: "https://social.example/@alice/1"), nil],
            "It should map the external URL and keep a missing one as nil"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/statuslog/latest", body: nil)
            ],
            "It should request the latest statuses once"
        )
    }

    @Test
    func `It should post the status to the given address without refetching`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.init(method: .post, path: "/address/alice/statuses"): makeShareStatusData()]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.postStatus(
            address: "alice",
            emoji: "🚀",
            content: "Shipping"
        )

        // Then
        let requests = await networkClient.requests

        #expect(
            requests.map(\.method) == [.post],
            "It should send a single POST, without a follow-up GET"
        )
        #expect(
            requests.map(\.path) == ["/address/alice/statuses"],
            "It should post to the statuses of the given address"
        )
        #expect(
            try decodeBody(of: requests.first) == ["emoji": "🚀", "content": "Shipping"],
            "It should send the emoji and the content"
        )
    }

    @Test
    func `It should throw when fetching fails`() async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.init(method: .get, path: "/statuslog/latest"): makeStatusesData()],
            failingEndpoints: [.init(method: .get, path: "/statuslog/latest")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let fetch = { try await networkService.fetchStatuses() }

        // Then
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error instead of returning statuses"
        ) {
            try await fetch()
        }
    }

    @Test
    func `It should throw when posting fails`() async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.init(method: .post, path: "/address/alice/statuses"): makeShareStatusData()],
            failingEndpoints: [.init(method: .post, path: "/address/alice/statuses")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.postStatus(
                address: "alice",
                emoji: "🚀",
                content: "Shipping"
            )
        }

        // Then
        #expect(
            await networkClient.requests.count == 1,
            "It should not send any other request after the failure"
        )
    }

    // MARK: - Private

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any StatusNetworkServiceProtocol {
        StatusNetworkServiceFactory().makeStatusNetworkService(
            networkClient: networkClient
        )
    }

    private func makeStatusesData() -> Data {
        let statuses = [
            #"{"id":"status-1","address":"alice","created":"1700000000","relative_time":"1 hour ago","#
                + #""emoji":"🚀","content":"Shipping **today**","external_url":"https://social.example/@alice/1"}"#,
            #"{"id":"status-2","address":"bob","created":"1700000500","relative_time":"2 hours ago","#
                + #""emoji":"☕️","content":"Coffee time"}"#
        ].joined(separator: ",")

        return Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","statuses":[\#(statuses)]}}"#
                .utf8
        )
    }

    private func makeShareStatusData() -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","id":"status-1","#
                .appending(#""status":"Shipping","url":"https://alice.status.lol/status-1"}}"#)
                .utf8
        )
    }

    private func decodeBody(
        of request: NetworkClientProtocolMock.Request?
    ) throws -> [String: String]? {
        guard let body = request?.body else { return nil }

        return try JSONDecoder().decode([String: String].self, from: body)
    }
}

// swiftlint:enable identifier_name
