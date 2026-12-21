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
@testable import WordwrapNetworkService

struct WordwrapNetworkServiceTests {

    // MARK: - Nested types

    private struct EntryBody: Decodable, Equatable {

        private enum CodingKeys: String, CodingKey {

            case text
            case published
            case allowReplies = "allow_replies"
            case mastodon
        }

        let text: String
        let published: Bool
        let allowReplies: Bool
        let mastodon: Bool?
    }

    // MARK: - Properties

    private static let entriesPath = "/address/alice/wordwrap/entries"
    private static let entryPath = "/address/alice/wordwrap/entries/2026-11-26_093015"

    static let entriesEndpoint = NetworkClientProtocolMock.Endpoint(method: .get, path: entriesPath)
    static let createEndpoint = NetworkClientProtocolMock.Endpoint(method: .post, path: entriesPath)
    static let updateEndpoint = NetworkClientProtocolMock.Endpoint(method: .patch, path: entryPath)
    static let deleteEndpoint = NetworkClientProtocolMock.Endpoint(method: .delete, path: entryPath)

    static let firstEntryJSON = #"""
    {"entry":"2026-11-26_093015","url":"https://wordwrap.lol/alice/2026-11-26_093015",\#
    "text":"First entry","published":true,"allow_replies":false,\#
    "mastodon":"https://mastodon.social/@alice/1",\#
    "created":"2026-10-22T11:14:27-04:00","updated":"2026-10-23T08:00:00Z"}
    """#

    static let secondEntryJSON = #"""
    {"entry":"2026-11-27_101500","url":"https://wordwrap.lol/alice/2026-11-27_101500",\#
    "text":"Second entry","published":false,"allow_replies":true,\#
    "created":"2026-11-01T00:00:00Z","updated":"2026-11-02T12:30:00Z"}
    """#

    private static let firstEntry = WordwrapEntryResponse(
        entry: "2026-11-26_093015",
        url: "https://wordwrap.lol/alice/2026-11-26_093015",
        text: "First entry",
        published: true,
        allowReplies: false,
        mastodonURL: "https://mastodon.social/@alice/1",
        created: 1_792_682_067,
        updated: 1_792_742_400
    )

    static let secondEntry = WordwrapEntryResponse(
        entry: "2026-11-27_101500",
        url: "https://wordwrap.lol/alice/2026-11-27_101500",
        text: "Second entry",
        published: false,
        allowReplies: true,
        mastodonURL: nil,
        created: 1_793_491_200,
        updated: 1_793_622_600
    )

    private static let createCases: [(Bool, Bool, Bool)] = [
        (true, false, false),
        (false, true, false),
        (false, false, true)
    ]

    private static let updateCases: [(Bool, Bool, Bool?)] = [
        (true, false, nil),
        (false, true, false),
        (false, false, true)
    ]

    // MARK: - Tests

    @Test
    func `It should yield the fetched entries into the stream`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [Self.entriesEndpoint: makeEntriesData([Self.firstEntryJSON, Self.secondEntryJSON])]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.entriesStream().makeAsyncIterator()

        // When
        try await networkService.fetchEntries(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched == makeFetchedEntries([Self.firstEntry, Self.secondEntry]),
            "It should map every field and ISO 8601 date of every entry and pair them with the address"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: Self.entriesPath, body: nil)
            ],
            "It should request the entries of the given address"
        )
    }

    @Test
    func `It should map dates that are not ISO 8601 to zero`() async throws {
        // Given
        let entryJSON = #"""
        {"entry":"2026-11-26_093015","text":"First entry","created":"yesterday","updated":"today"}
        """#
        let networkClient = NetworkClientProtocolMock(
            responses: [Self.entriesEndpoint: makeEntriesData([entryJSON])]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.entriesStream().makeAsyncIterator()

        // When
        try await networkService.fetchEntries(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched?.entries.map(\.created) == [0],
            "It should fall back to zero for a creation date it cannot parse"
        )
        #expect(
            fetched?.entries.map(\.updated) == [0],
            "It should fall back to zero for an update date it cannot parse"
        )
    }

    @Test(arguments: createCases)
    func `It should create an entry without refetching or yielding`(
        published: Bool,
        allowReplies: Bool,
        mastodon: Bool
    ) async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                Self.createEndpoint: makeMessageData(),
                Self.entriesEndpoint: makeEntriesData([Self.secondEntryJSON])
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.entriesStream().makeAsyncIterator()

        // When
        try await networkService.createEntry(
            address: "alice",
            text: "Hello, Wordwrap!",
            published: published,
            allowReplies: allowReplies,
            mastodon: mastodon
        )

        let requestsAfterCreation = await networkClient.requests
        try await networkService.fetchEntries(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            requestsAfterCreation.map(\.method) == [.post],
            "It should send a single POST request, without a follow-up GET"
        )
        #expect(
            requestsAfterCreation.map(\.path) == [Self.entriesPath],
            "It should create the entry on the given address"
        )
        #expect(
            try decodeBody(of: requestsAfterCreation.first) == EntryBody(
                text: "Hello, Wordwrap!",
                published: published,
                allowReplies: allowReplies,
                mastodon: mastodon
            ),
            "It should send the text, published flag, replies flag and Mastodon flag"
        )
        #expect(
            fetched == makeFetchedEntries([Self.secondEntry]),
            "It should not yield anything for the creation, so the first value is the later fetch"
        )
    }

    @Test(arguments: updateCases)
    func `It should update an entry without refetching or yielding`(
        published: Bool,
        allowReplies: Bool,
        mastodon: Bool?
    ) async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                Self.updateEndpoint: makeMessageData(),
                Self.entriesEndpoint: makeEntriesData([Self.secondEntryJSON])
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.entriesStream().makeAsyncIterator()

        // When
        try await networkService.updateEntry(
            address: "alice",
            entry: "2026-11-26_093015",
            text: "Edited entry",
            published: published,
            allowReplies: allowReplies,
            mastodon: mastodon
        )

        let requestsAfterUpdate = await networkClient.requests
        try await networkService.fetchEntries(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            requestsAfterUpdate.map(\.method) == [.patch],
            "It should send a single PATCH request, without a follow-up GET"
        )
        #expect(
            requestsAfterUpdate.map(\.path) == [Self.entryPath],
            "It should update the given entry of the given address"
        )
        #expect(
            try decodeBody(of: requestsAfterUpdate.first) == EntryBody(
                text: "Edited entry",
                published: published,
                allowReplies: allowReplies,
                mastodon: mastodon
            ),
            "It should send the text, published flag, replies flag and Mastodon flag"
        )
        #expect(
            try bodyKeys(of: requestsAfterUpdate.first).contains("mastodon") == (mastodon != nil),
            "It should leave the Mastodon flag out of the body only when it is nil"
        )
        #expect(
            fetched == makeFetchedEntries([Self.secondEntry]),
            "It should not yield anything for the update, so the first value is the later fetch"
        )
    }

    @Test
    func `It should delete an entry without refetching`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock()
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.deleteEntry(address: "alice", entry: "2026-11-26_093015")

        // Then
        #expect(
            await networkClient.requests == [
                .init(method: .delete, path: Self.entryPath, body: nil)
            ],
            "It should only send the DELETE request for the given entry, without a follow-up GET"
        )
    }

    // MARK: - Private

    private func makeMessageData() -> Data {
        Data(#"{"request":{"status_code":200,"success":true},"response":{"message":"OK"}}"#.utf8)
    }

    private func decodeBody(
        of request: NetworkClientProtocolMock.Request?
    ) throws -> EntryBody? {
        guard let body = request?.body else { return nil }

        return try JSONDecoder().decode(EntryBody.self, from: body)
    }

    private func bodyKeys(
        of request: NetworkClientProtocolMock.Request?
    ) throws -> Set<String> {
        guard let body = request?.body else { return [] }

        let object = try JSONSerialization.jsonObject(with: body) as? [String: Any]

        return Set(object?.keys.map(\.self) ?? [])
    }
}

// MARK: - Builders

extension WordwrapNetworkServiceTests {

    func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any WordwrapNetworkServiceProtocol {
        WordwrapNetworkServiceFactory().makeWordwrapNetworkService(
            networkClient: networkClient
        )
    }

    func makeFetchedEntries(
        _ entries: [WordwrapEntryResponse]
    ) -> FetchedWordwrapEntries {
        FetchedWordwrapEntries(
            address: "alice",
            entries: entries
        )
    }

    func makeEntriesData(
        _ entries: [String]
    ) -> Data {
        Data(
            #"""
            {"request":{"status_code":200,"success":true},\#
            "response":{"message":"OK","entries":[\#(entries.joined(separator: ","))]}}
            """#.utf8
        )
    }
}

// swiftlint:enable identifier_name
