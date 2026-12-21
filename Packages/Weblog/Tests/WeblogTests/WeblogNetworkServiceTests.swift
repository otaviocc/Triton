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
import FoundationExtensions
import MicroClient
import MicroClientTestSupport
import Testing
import WeblogNetworkService

struct WeblogNetworkServiceTests {

    // MARK: - Nested types

    enum Operation: CaseIterable {

        case fetchEntries
        case fetchEntry
        case createEntry
        case updateEntry
        case deleteEntry

        var path: String {
            switch self {
            case .fetchEntries: "/address/alice/weblog/entries"
            case .fetchEntry, .updateEntry: "/address/alice/weblog/entry/abc"
            case .createEntry: "/address/alice/weblog/entry"
            case .deleteEntry: "/address/alice/weblog/delete/abc"
            }
        }

        var method: HTTPMethod {
            switch self {
            case .fetchEntries, .fetchEntry: .get
            case .createEntry, .updateEntry: .post
            case .deleteEntry: .delete
            }
        }

        var endpoint: NetworkClientProtocolMock.Endpoint {
            .init(method: method, path: path)
        }
    }

    // MARK: - Tests

    @Test
    func `It should return the fetched posts mapped from the response`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .get, path: "/address/alice/weblog/entries"): makeEntriesData(
                    entries: [
                        makeEntryJSON(
                            id: "hello",
                            type: "post",
                            metadata: #"{\"tags\":{\"0\":\"swift\",\"1\":\"ios\"}}"#
                        ),
                        makeEntryJSON(id: "world", type: "post")
                    ]
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let entries = try await networkService.fetchWeblogEntries(for: "alice")

        // Then
        #expect(
            entries == [
                makeEntryResponse(id: "hello", tags: ["ios", "swift"]),
                makeEntryResponse(id: "world")
            ],
            "It should map every field of each post, including its sorted tags"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/address/alice/weblog/entries", body: nil)
            ],
            "It should request the entries of the given address once"
        )
    }

    @Test
    func `It should leave out the entries that are not posts`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .get, path: "/address/alice/weblog/entries"): makeEntriesData(
                    entries: [
                        makeEntryJSON(id: "hello", type: "post"),
                        makeEntryJSON(id: "about", type: "page"),
                        makeEntryJSON(id: "config", type: "configuration")
                    ]
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let entries = try await networkService.fetchWeblogEntries(for: "alice")

        // Then
        #expect(
            entries.map(\.id) == ["hello"],
            "It should only return the entries of type post"
        )
    }

    @Test
    func `It should return a single fetched entry mapped from the response`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .get, path: "/address/alice/weblog/entry/abc"): makeSingleEntryData(
                    entry: makeEntryJSON(id: "abc", type: "page")
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let entry = try await networkService.fetchWeblogEntry(for: "alice", entryID: "abc")

        // Then
        #expect(
            entry == makeEntryResponse(id: "abc"),
            "It should map every field of the entry, whatever its type"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/address/alice/weblog/entry/abc", body: nil)
            ],
            "It should request the entry by address and ID"
        )
    }

    @Test
    func `It should create an entry and return it without refetching`() async throws {
        // Given
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .post, path: "/address/alice/weblog/entry"): makeCreateOrUpdateData(id: "hello")
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let entry = try await networkService.createWeblogEntry(
            address: "alice",
            content: "Hello, world",
            status: "Live",
            tags: ["swift", "ios"],
            date: date
        )

        // Then
        let requests = await networkClient.requests

        #expect(
            requests.map(\.method) == [.post],
            "It should only send one POST request, without a follow-up GET"
        )
        #expect(
            requests.map(\.path) == ["/address/alice/weblog/entry"],
            "It should create the entry on the given address"
        )
        #expect(
            requests.first?.body == "Hello, world".weblogEntryBody(date: date, status: "Live", tags: ["swift", "ios"]),
            "It should send the content with the date, status and tags as frontmatter"
        )
        #expect(
            entry == makeEntryResponse(id: "hello"),
            "It should map the created entry, keep the given address and leave the tags empty"
        )
    }

    @Test
    func `It should update an entry and return it without refetching`() async throws {
        // Given
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .post, path: "/address/alice/weblog/entry/abc"): makeCreateOrUpdateData(id: "abc")
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let entry = try await networkService.updateWeblogEntry(
            address: "alice",
            entryID: "abc",
            content: "Hello again",
            status: "Draft",
            tags: [],
            date: date
        )

        // Then
        let requests = await networkClient.requests

        #expect(
            requests.map(\.method) == [.post],
            "It should only send one POST request, without a follow-up GET"
        )
        #expect(
            requests.map(\.path) == ["/address/alice/weblog/entry/abc"],
            "It should update the entry with the given ID on the given address"
        )
        #expect(
            requests.first?.body == "Hello again".weblogEntryBody(date: date, status: "Draft", tags: []),
            "It should send the content with the date and status as frontmatter"
        )
        #expect(
            entry == makeEntryResponse(id: "abc"),
            "It should map the updated entry, keep the given address and leave the tags empty"
        )
    }

    @Test
    func `It should delete an entry without refetching`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock()
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.deleteWeblogEntry(address: "alice", entryID: "abc")

        // Then
        #expect(
            await networkClient.requests == [
                .init(method: .delete, path: "/address/alice/weblog/delete/abc", body: nil)
            ],
            "It should only send the DELETE request for the entry, without a follow-up GET"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should throw when the client fails`(
        operation: Operation
    ) async {
        // Given
        let networkClient = NetworkClientProtocolMock(failingEndpoints: [operation.endpoint])
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await perform(operation, on: networkService)
        }

        // Then
        #expect(
            await networkClient.requests.map(\.path) == [operation.path],
            "It should not send any other request after the failure"
        )
    }
}

// MARK: - Private

private extension WeblogNetworkServiceTests {

    func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any WeblogNetworkServiceProtocol {
        WeblogNetworkServiceFactory().makeWeblogNetworkService(
            networkClient: networkClient
        )
    }

    func perform(
        _ operation: Operation,
        on networkService: any WeblogNetworkServiceProtocol
    ) async throws {
        switch operation {
        case .fetchEntries:
            _ = try await networkService.fetchWeblogEntries(for: "alice")
        case .fetchEntry:
            _ = try await networkService.fetchWeblogEntry(for: "alice", entryID: "abc")
        case .createEntry:
            _ = try await networkService.createWeblogEntry(
                address: "alice",
                content: "Hello",
                status: "Live",
                tags: [],
                date: Date(timeIntervalSince1970: 0)
            )
        case .updateEntry:
            _ = try await networkService.updateWeblogEntry(
                address: "alice",
                entryID: "abc",
                content: "Hello",
                status: "Live",
                tags: [],
                date: Date(timeIntervalSince1970: 0)
            )
        case .deleteEntry:
            try await networkService.deleteWeblogEntry(address: "alice", entryID: "abc")
        }
    }

    func makeEntryResponse(
        id: String,
        tags: [String] = []
    ) -> EntryResponse {
        EntryResponse(
            id: id,
            location: "/\(id)",
            date: 1_700_000_000,
            status: "Live",
            title: "Title \(id)",
            body: "Body \(id)",
            address: "alice",
            tags: tags
        )
    }

    func makeEntryJSON(
        id: String,
        type: String,
        metadata: String = "{}"
    ) -> String {
        #"{"entry":"\#(id)","address":"alice","location":"/\#(id)","title":"Title \#(id)","date":1700000000,"type":"\#(type)","status":"Live","source":"","body":"Body \#(id)","output":"","metadata":"\#(metadata)"}"#
    }

    func makeEntriesData(
        entries: [String]
    ) -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","entries":[\#(entries.joined(separator: ","))]}}"#
                .utf8
        )
    }

    func makeSingleEntryData(
        entry: String
    ) -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","entry":\#(entry)}}"#.utf8
        )
    }

    func makeCreateOrUpdateData(
        id: String
    ) -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","entry":{"location":"/\#(id)","title":"Title \#(id)","date":1700000000,"type":"post","status":"Live","body":"Body \#(id)","source":"","output":"","entry":"\#(id)"}}}"#
                .utf8
        )
    }
}

// swiftlint:enable identifier_name
