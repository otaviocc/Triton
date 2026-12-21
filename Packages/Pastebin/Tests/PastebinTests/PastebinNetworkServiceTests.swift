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
@testable import PastebinNetworkService

struct PastebinNetworkServiceTests {

    @Test
    func `It should yield the fetched pastes into the stream`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .get, path: "/address/alice/pastebin"): makePastesData(
                    entries: [
                        #"{"title":"notes","content":"Notes","modified_on":100,"listed":1}"#,
                        #"{"title":"todo","content":"Todo","modified_on":200,"listed":0}"#
                    ]
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.pastesStream().makeAsyncIterator()

        // When
        try await networkService.fetchPastes(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched == FetchedPastes(
                address: "alice",
                pastes: [
                    PasteResponse(title: "notes", content: "Notes", modifiedOn: 100, listed: true),
                    PasteResponse(title: "todo", content: "Todo", modifiedOn: 200, listed: false)
                ]
            ),
            "It should map the title, content, modification time and listed flag and pair them with the address"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/address/alice/pastebin", body: nil)
            ],
            "It should request the pastes of the given address"
        )
    }

    @Test
    func `It should treat a paste without a listed flag as unlisted`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .get, path: "/address/alice/pastebin"): makePastesData(
                    entries: [#"{"title":"notes","content":"Notes","modified_on":100}"#]
                )
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.pastesStream().makeAsyncIterator()

        // When
        try await networkService.fetchPastes(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched?.pastes.map(\.listed) == [false],
            "It should map a missing listed flag to false"
        )
    }

    @Test
    func `It should create or update a paste without refetching the list`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .post, path: "/address/alice/pastebin"): makeCreateOrUpdatePasteData(title: "notes")
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.pastesStream().makeAsyncIterator()

        // When
        try await networkService.createOrUpdatePaste(
            address: "alice",
            title: "notes",
            content: "Notes",
            listed: true
        )

        // Then
        let requests = await networkClient.requests

        #expect(
            requests.map(\.method) == [.post],
            "It should only send the POST request, without a follow-up GET"
        )
        #expect(
            requests.map(\.path) == ["/address/alice/pastebin"],
            "It should post to the pastebin of the given address"
        )
        #expect(
            try decodeBody(of: requests.first) == RequestBody(title: "notes", content: "Notes", listed: true),
            "It should send the title, content and listed flag"
        )

        await networkClient.setResponse(
            makePastesData(entries: [#"{"title":"todo","content":"Todo","modified_on":1,"listed":0}"#]),
            for: .init(method: .get, path: "/address/alice/pastebin")
        )
        try await networkService.fetchPastes(for: "alice")

        #expect(
            await iterator.next()?.pastes.map(\.title) == ["todo"],
            "It should not yield anything into the stream when creating or updating"
        )
    }

    @Test
    func `It should delete a paste without refetching the list`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock()
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.deletePaste(address: "alice", title: "notes")

        // Then
        #expect(
            await networkClient.requests == [
                .init(method: .delete, path: "/address/alice/pastebin/notes", body: nil)
            ],
            "It should only send the DELETE request for the titled paste, without a follow-up GET"
        )
    }

    @Test
    func `It should throw and yield nothing when fetching fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .get, path: "/address/alice/pastebin"): makePastesData(
                    entries: [#"{"title":"notes","content":"Notes","modified_on":1,"listed":1}"#]
                )
            ],
            failingEndpoints: [.init(method: .get, path: "/address/alice/pastebin")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.pastesStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.fetchPastes(for: "alice")
        }

        await networkClient.setFailing(false, for: .init(method: .get, path: "/address/alice/pastebin"))
        try await networkService.fetchPastes(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched?.pastes.map(\.title) == ["notes"],
            "It should only yield the list of the successful fetch"
        )
    }

    @Test
    func `It should throw and yield nothing when creating or updating fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .init(method: .get, path: "/address/alice/pastebin"): makePastesData(
                    entries: [#"{"title":"todo","content":"Todo","modified_on":1,"listed":0}"#]
                )
            ],
            failingEndpoints: [.init(method: .post, path: "/address/alice/pastebin")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.pastesStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.createOrUpdatePaste(
                address: "alice",
                title: "notes",
                content: "Notes",
                listed: false
            )
        }

        let requestsAfterFailure = await networkClient.requests.count
        try await networkService.fetchPastes(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            requestsAfterFailure == 1,
            "It should not send another request after the failed one"
        )
        #expect(
            fetched?.pastes.map(\.title) == ["todo"],
            "It should only yield the list of the successful fetch"
        )
    }

    @Test
    func `It should throw when deleting fails`() async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            failingEndpoints: [.init(method: .delete, path: "/address/alice/pastebin/notes")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let deletion = { try await networkService.deletePaste(address: "alice", title: "notes") }

        // Then
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await deletion()
        }
    }

    // MARK: - Private

    private struct RequestBody: Decodable, Equatable {

        let title: String
        let content: String
        let listed: Bool
    }

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any PastebinNetworkServiceProtocol {
        PastebinNetworkServiceFactory().makePastebinNetworkService(
            networkClient: networkClient
        )
    }

    private func makePastesData(
        entries: [String]
    ) -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","pastebin":[\#(entries.joined(separator: ","))]}}"#
                .utf8
        )
    }

    private func makeCreateOrUpdatePasteData(
        title: String
    ) -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","title":"\#(title)"}}"#.utf8
        )
    }

    private func decodeBody(
        of request: NetworkClientProtocolMock.Request?
    ) throws -> RequestBody? {
        guard let body = request?.body else { return nil }

        return try JSONDecoder().decode(RequestBody.self, from: body)
    }
}

// swiftlint:enable identifier_name
