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
import NowNetworkService
import Testing

struct NowNetworkServiceTests {

    @Test
    func `It should yield the fetched now page into the stream`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makeNowPageData(content: "Reading", updated: 1_700_000_000, listed: 1)]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.nowStream().makeAsyncIterator()

        // When
        try await networkService.fetchNowPage(for: "alice")

        // Then
        let nowPage = await iterator.next()

        #expect(
            nowPage == FetchedNowPage(
                address: "alice",
                nowPage: NowResponse(markdownContent: "Reading", updated: 1_700_000_000, listed: 1)
            ),
            "It should map the content, update time and listed flag of the response and pair them with the address"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/address/alice/now", body: nil)
            ],
            "It should request the now page of the given address"
        )
    }

    @Test(
        arguments: [(true, 1), (false, 0)]
    )
    func `It should update the now page without refetching or yielding`(
        listed: Bool,
        expectedListed: Int
    ) async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .update("alice"): makeUpdateNowPageData(),
                .fetch("alice"): makeNowPageData(content: "Reading", updated: 2, listed: 0)
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.nowStream().makeAsyncIterator()

        // When
        try await networkService.updateNowPage(
            address: "alice",
            content: "Writing",
            listed: listed
        )

        let requestsAfterUpdate = await networkClient.requests
        try await networkService.fetchNowPage(for: "alice")

        // Then
        let nowPage = await iterator.next()

        #expect(
            requestsAfterUpdate.map(\.method) == [.post],
            "It should send a single POST request, without a follow-up GET"
        )
        #expect(
            requestsAfterUpdate.map(\.path) == ["/address/alice/now"],
            "It should update the now page of the given address"
        )
        #expect(
            try decodeBody(of: requestsAfterUpdate.first) == UpdateBody(content: "Writing", listed: expectedListed),
            "It should send the content and the listed flag as an integer"
        )
        #expect(
            nowPage == FetchedNowPage(
                address: "alice",
                nowPage: NowResponse(markdownContent: "Reading", updated: 2, listed: 0)
            ),
            "It should not yield anything for the update, so the first value is the later fetch"
        )
    }

    @Test
    func `It should throw and yield nothing when fetching fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makeNowPageData(content: "Reading", updated: 1, listed: 1)],
            failingEndpoints: [.fetch("alice")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.nowStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.fetchNowPage(for: "alice")
        }

        await networkClient.setFailing(false, for: .fetch("alice"))
        await networkClient.setResponse(
            makeNowPageData(content: "Writing", updated: 2, listed: 0),
            for: .fetch("alice")
        )
        try await networkService.fetchNowPage(for: "alice")

        // Then
        let nowPage = await iterator.next()

        #expect(
            nowPage == FetchedNowPage(
                address: "alice",
                nowPage: NowResponse(markdownContent: "Writing", updated: 2, listed: 0)
            ),
            "It should only yield the now page of the successful fetch"
        )
    }

    @Test
    func `It should throw and yield nothing when updating fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makeNowPageData(content: "Reading", updated: 1, listed: 1)],
            failingEndpoints: [.update("alice")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.nowStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.updateNowPage(
                address: "alice",
                content: "Writing",
                listed: true
            )
        }

        let requestsAfterFailure = await networkClient.requests.count
        try await networkService.fetchNowPage(for: "alice")

        // Then
        let nowPage = await iterator.next()

        #expect(
            requestsAfterFailure == 1,
            "It should not send any request after the failed update"
        )
        #expect(
            nowPage == FetchedNowPage(
                address: "alice",
                nowPage: NowResponse(markdownContent: "Reading", updated: 1, listed: 1)
            ),
            "It should only yield the now page of the successful fetch"
        )
    }

    // MARK: - Private

    private struct UpdateBody: Decodable, Equatable {

        let content: String
        let listed: Int
    }

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any NowNetworkServiceProtocol {
        NowNetworkServiceFactory().makeNowNetworkService(
            networkClient: networkClient
        )
    }

    private func makeNowPageData(
        content: String,
        updated: Int,
        listed: Int
    ) -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","now":{"content":"\#(content)","updated":\#(updated),"listed":\#(listed)}}}"#
                .utf8
        )
    }

    private func makeUpdateNowPageData() -> Data {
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
        .init(method: .get, path: "/address/\(address)/now")
    }

    static func update(
        _ address: String
    ) -> Self {
        .init(method: .post, path: "/address/\(address)/now")
    }
}

// swiftlint:enable identifier_name
