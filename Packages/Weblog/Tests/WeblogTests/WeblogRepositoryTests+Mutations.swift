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

import SessionServiceInterface
import Testing

extension WeblogRepositoryTests {

    @Test(arguments: Operation.mutations)
    func `It should forward the mutation and then refetch the current address`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(id: "world")])
        let repository = try makeRepository(
            networkService: networkService,
            seeding: ["alice": ["hello", "world"]]
        )

        // When
        try await perform(operation, on: repository)

        // Then
        #expect(
            networkService.calls == [operation.expectedCall, .fetchWeblogEntries(address: "alice")],
            "It should forward the arguments, then refetch the session address rather than the given one"
        )
        #expect(
            try storedEntries(in: repository) == ["alice/world"],
            "It should replace the stored entries with the refetched list, which is how a deleted entry leaves the store"
        )
    }

    @Test(arguments: Operation.mutations)
    func `It should forward the mutation but skip the refetch without an address`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(id: "world")])
        let repository = try makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet),
            seeding: ["alice": ["hello"]]
        )

        // When
        try await perform(operation, on: repository)

        // Then
        #expect(
            networkService.calls == [operation.expectedCall],
            "It should call the network, which has no address guard on mutations, and not refetch"
        )
        #expect(
            try storedEntries(in: repository) == ["alice/hello"],
            "It should keep the stored entries, because only the refetch changes them"
        )
    }

    @Test(arguments: Operation.mutations)
    func `It should propagate the error when the refetch after a successful mutation fails`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(
            entries: [makeEntryResponse(id: "world")],
            failingMethods: [.fetchWeblogEntries]
        )
        let repository = try makeRepository(
            networkService: networkService,
            seeding: ["alice": ["hello"]]
        )

        // When
        await #expect(
            throws: WeblogNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the refetch error to the caller even though the mutation succeeded"
        ) {
            try await perform(operation, on: repository)
        }

        // Then
        #expect(
            networkService.calls == [operation.expectedCall, .fetchWeblogEntries(address: "alice")],
            "It should have sent the mutation before the failing refetch"
        )
        #expect(
            try storedEntries(in: repository) == ["alice/hello"],
            "It should not touch the stored entries"
        )
    }
}

// swiftlint:enable identifier_name
