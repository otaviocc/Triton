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
@testable import PURLsNetworkService

struct PURLsNetworkServiceTests {

    @Test
    func `It should yield the fetched PURLs into the stream`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makePURLsData(names: ["blog", "code"])]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.purlsStream().makeAsyncIterator()

        // When
        try await networkService.fetchPURLs(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched == makeFetchedPURLs(address: "alice", names: ["blog", "code"]),
            "It should map every PURL in the response and pair them with the address"
        )
        #expect(
            await networkClient.requests == [
                .init(method: .get, path: "/address/alice/purls", body: nil)
            ],
            "It should request the PURLs of the given address"
        )
    }

    @Test
    func `It should create a PURL and then yield the refetched list`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .create("alice"): makeCreatePURLData(name: "blog"),
                .fetch("alice"): makePURLsData(names: ["blog"])
            ]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.purlsStream().makeAsyncIterator()

        // When
        try await networkService.addPURL(
            address: "alice",
            name: "blog",
            url: "https://example.com/blog"
        )

        // Then
        let fetched = await iterator.next()
        let requests = await networkClient.requests

        #expect(
            requests.map(\.method) == [.post, .get],
            "It should create the PURL before refetching the list"
        )
        #expect(
            requests.map(\.path) == ["/address/alice/purl", "/address/alice/purls"],
            "It should create and refetch on the given address"
        )
        #expect(
            try decodeBody(of: requests.first) == [
                "address": "alice",
                "name": "blog",
                "url": "https://example.com/blog"
            ],
            "It should send the address, name and URL"
        )
        #expect(
            fetched == makeFetchedPURLs(address: "alice", names: ["blog"]),
            "It should yield the refetched list with its address"
        )
    }

    @Test
    func `It should delete a PURL without refetching the list`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock()
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.deletePURL(address: "alice", name: "blog")

        // Then
        #expect(
            await networkClient.requests == [
                .init(method: .delete, path: "/address/alice/purl/blog", body: nil)
            ],
            "It should only send the DELETE request for the named PURL, without a follow-up GET"
        )
    }

    @Test
    func `It should throw and yield nothing when fetching fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makePURLsData(names: ["blog"])],
            failingEndpoints: [.fetch("alice")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.purlsStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.fetchPURLs(for: "alice")
        }

        await networkClient.setFailing(false, for: .fetch("alice"))
        try await networkService.fetchPURLs(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            fetched == makeFetchedPURLs(address: "alice", names: ["blog"]),
            "It should only yield the list of the successful fetch"
        )
    }

    @Test
    func `It should throw and neither refetch nor yield when creating fails`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [.fetch("alice"): makePURLsData(names: ["code"])],
            failingEndpoints: [.create("alice")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.purlsStream().makeAsyncIterator()

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await networkService.addPURL(
                address: "alice",
                name: "blog",
                url: "https://example.com/blog"
            )
        }

        let requestsAfterFailure = await networkClient.requests.count
        try await networkService.fetchPURLs(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            requestsAfterFailure == 1,
            "It should not refetch the list after a failed creation"
        )
        #expect(
            fetched == makeFetchedPURLs(address: "alice", names: ["code"]),
            "It should only yield the list of the successful fetch"
        )
    }

    @Test
    func `It should succeed without yielding when the refetch fails after creating`() async throws {
        // Given
        let networkClient = NetworkClientProtocolMock(
            responses: [
                .create("alice"): makeCreatePURLData(name: "blog"),
                .fetch("alice"): makePURLsData(names: ["blog", "code"])
            ],
            failingEndpoints: [.fetch("alice")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)
        var iterator = networkService.purlsStream().makeAsyncIterator()

        // When
        try await networkService.addPURL(
            address: "alice",
            name: "blog",
            url: "https://example.com/blog"
        )

        let methodsAfterAdding = await networkClient.requests.map(\.method)
        await networkClient.setFailing(false, for: .fetch("alice"))
        try await networkService.fetchPURLs(for: "alice")

        // Then
        let fetched = await iterator.next()

        #expect(
            methodsAfterAdding == [.post, .get],
            "It should have sent the creation before the failing refetch"
        )
        #expect(
            fetched == makeFetchedPURLs(address: "alice", names: ["blog", "code"]),
            "It should only yield the list of the next successful fetch"
        )
    }

    @Test
    func `It should throw when deleting fails`() async {
        // Given
        let networkClient = NetworkClientProtocolMock(
            failingEndpoints: [.delete("alice", name: "blog")]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        let deletion = { try await networkService.deletePURL(address: "alice", name: "blog") }

        // Then
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should rethrow the client error"
        ) {
            try await deletion()
        }
    }

    // MARK: - Private

    private func makeNetworkService(
        networkClient: NetworkClientProtocolMock
    ) -> any PURLsNetworkServiceProtocol {
        PURLsNetworkServiceFactory().makePURLsNetworkService(
            networkClient: networkClient
        )
    }

    private func makeFetchedPURLs(
        address: String,
        names: [String]
    ) -> FetchedPURLs {
        FetchedPURLs(
            address: address,
            purls: names.map { name in
                PURLResponse(
                    name: name,
                    url: URL(string: "https://example.com/\(name)")!
                )
            }
        )
    }

    private func makePURLsData(
        names: [String]
    ) -> Data {
        let purls = names
            .map { #"{"name":"\#($0)","url":"https://example.com/\#($0)","counter":1}"# }
            .joined(separator: ",")

        return Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","purls":[\#(purls)]}}"#.utf8
        )
    }

    private func makeCreatePURLData(
        name: String
    ) -> Data {
        Data(
            #"{"request":{"status_code":200,"success":true},"response":{"message":"OK","name":"\#(name)","url":"https://example.com/\#(name)"}}"#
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

// MARK: - Private

private extension NetworkClientProtocolMock.Endpoint {

    static func fetch(
        _ address: String
    ) -> Self {
        .init(method: .get, path: "/address/\(address)/purls")
    }

    static func create(
        _ address: String
    ) -> Self {
        .init(method: .post, path: "/address/\(address)/purl")
    }

    static func delete(
        _ address: String,
        name: String
    ) -> Self {
        .init(method: .delete, path: "/address/\(address)/purl/\(name)")
    }
}

// swiftlint:enable identifier_name
