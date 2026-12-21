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

import AuthSessionServiceTestSupport
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
import WeblogRepository

extension WeblogRepositoryTests {

    @Test(arguments: Operation.mutations)
    func `It should throw without calling the network when changing an entry while logged out`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(id: "world")])
        let repository = try makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false),
            seeding: ["bob": ["hello"]]
        )

        // When
        await #expect(
            throws: WeblogRepositoryError.notLoggedIn,
            "It should report that the user is logged out"
        ) {
            try await perform(operation, on: repository)
        }

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network"
        )
        #expect(
            try storedEntries(in: repository) == ["bob/hello"],
            "It should not change the store"
        )
    }

    @Test(arguments: Operation.mutations)
    func `It should forward the mutation and then refetch the given address`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(id: "world", address: "bob")])
        let repository = try makeRepository(
            networkService: networkService,
            seeding: ["alice": ["alices-post"], "bob": ["hello", "world"]]
        )

        // When
        try await perform(operation, on: repository)

        // Then
        #expect(
            networkService.calls == [operation.expectedCall, .fetchWeblogEntries(address: "bob")],
            "It should forward the arguments, then refetch the given address rather than the session one"
        )
        #expect(
            try storedEntries(in: repository) == ["alice/alices-post", "bob/world"],
            "It should replace the stored entries of the given address with the refetched list, which is how a deleted entry leaves the store"
        )
    }

    @Test(arguments: Operation.mutations)
    func `It should forward the mutation and refetch the given address without a session address`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(id: "world", address: "bob")])
        let repository = try makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet),
            seeding: ["bob": ["hello"]]
        )

        // When
        try await perform(operation, on: repository)

        // Then
        #expect(
            networkService.calls == [operation.expectedCall, .fetchWeblogEntries(address: "bob")],
            "It should not require a session address to change an entry and refetch"
        )
        #expect(
            try storedEntries(in: repository) == ["bob/world"],
            "It should replace the stored entries of the given address with the refetched list"
        )
    }

    @Test(arguments: Operation.mutations)
    func `It should succeed when the refetch after a successful mutation fails`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(
            entries: [makeEntryResponse(id: "world", address: "bob")],
            failingMethods: [.fetchWeblogEntries]
        )
        let repository = try makeRepository(
            networkService: networkService,
            seeding: ["bob": ["hello"]]
        )

        // When
        try await perform(operation, on: repository)

        // Then
        #expect(
            networkService.calls == [operation.expectedCall, .fetchWeblogEntries(address: "bob")],
            "It should have sent the mutation before the failing refetch"
        )
        #expect(
            try storedEntries(in: repository) == ["bob/hello"],
            "It should not touch the stored entries"
        )
    }
}

// swiftlint:enable identifier_name
