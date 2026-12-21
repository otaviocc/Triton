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

import MicroClientTestSupport
import Testing
import WordwrapNetworkService

extension WordwrapNetworkServiceTests {

    // MARK: - Tests

    @Test
    func `It should throw and yield nothing when fetching fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [Self.entriesEndpoint: makeEntriesData([Self.firstEntryJSON])],
            failingEndpoints: [Self.entriesEndpoint]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.entriesStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.fetchEntries(for: "alice")
        }

        await networkClient.setResponse(makeEntriesData([Self.secondEntryJSON]), for: Self.entriesEndpoint)
        await networkClient.setFailing(false, for: Self.entriesEndpoint)
        try await networkService.fetchEntries(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched == makeFetchedEntries([Self.secondEntry]),
            "It should only yield the entries of the successful fetch"
        )
    }

    @Test(
        arguments: [createEndpoint, updateEndpoint, deleteEndpoint]
    )
    func `It should throw and yield nothing when a mutation fails`(
        failingEndpoint: NetworkClientProtocolMock.Endpoint
    ) async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [Self.entriesEndpoint: makeEntriesData([Self.secondEntryJSON])],
            failingEndpoints: [failingEndpoint]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.entriesStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await mutate(networkService, failingEndpoint)
        }

        let requestsAfterFailure = await networkClient.requests
        try await networkService.fetchEntries(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            requestsAfterFailure.map(\.method) == [failingEndpoint.method],
            "It should only send the failing request, without a follow-up GET"
        )
        #expect(
            fetched == makeFetchedEntries([Self.secondEntry]),
            "It should not yield anything for the failed mutation, so the first value is the later fetch"
        )
    }

    // MARK: - Private

    private func mutate(
        _ networkService: any WordwrapNetworkServiceProtocol,
        _ endpoint: NetworkClientProtocolMock.Endpoint
    ) async throws {
        switch endpoint.method {
        case .post:
            try await networkService.createEntry(
                address: "alice",
                text: "Hello, Wordwrap!",
                published: true,
                allowReplies: false,
                mastodon: false
            )
        case .patch:
            try await networkService.updateEntry(
                address: "alice",
                entry: "2026-11-26_093015",
                text: "Edited entry",
                published: true,
                allowReplies: false,
                mastodon: nil
            )
        default:
            try await networkService.deleteEntry(address: "alice", entry: "2026-11-26_093015")
        }
    }
}

// swiftlint:enable identifier_name
