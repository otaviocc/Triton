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
import Foundation
import SessionServiceInterface
import SessionServiceTestSupport
import SwiftData
import Testing
import WeblogNetworkService
import WeblogPersistenceService
import WeblogRepository

@MainActor
struct WeblogRepositoryTests {

    @Test
    func `It should not fetch when logged out`() async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock()
        let repository = try makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        try await repository.fetchEntries()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should not fetch without an address`() async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock()
        let repository = try makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchEntries()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should fetch the entries of the current address and store every field`() async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(
            entries: [
                EntryResponse(
                    id: "entry-id",
                    location: "/entry-location",
                    date: 1_700_000_123,
                    status: "entry-status",
                    title: "entry-title",
                    body: "entry-body",
                    address: "alice",
                    tags: ["entry-tag-1", "entry-tag-2"]
                )
            ]
        )
        let repository = try makeRepository(networkService: networkService)

        // When
        try await repository.fetchEntries()

        // Then
        let entries = try fetchEntries(in: repository)
        let entry = entries.first

        #expect(
            networkService.calls == [.fetchWeblogEntries(address: "alice")],
            "It should fetch for the address in the session"
        )
        #expect(
            entries.count == 1 && entry?.id == "entry-id" && entry?.address == "alice",
            "It should store the fetched entry with its ID and address"
        )
        #expect(
            entry?.title == "entry-title" && entry?.body == "entry-body",
            "It should store the title and body of the fetched entry"
        )
        #expect(
            entry?.date == 1_700_000_123 && entry?.status == "entry-status" && entry?.location == "/entry-location",
            "It should store the date, status and location of the fetched entry"
        )
        #expect(
            entry?.tags == ["entry-tag-1", "entry-tag-2"],
            "It should store the tags of the fetched entry"
        )
    }

    @Test
    func `It should replace the stored entries of the current address with the fetched list`() async throws {
        // Given
        let repository = try makeRepository(
            networkService: WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(id: "world")]),
            seeding: ["alice": ["hello", "world"], "bob": ["bobs-post"]]
        )

        // When
        try await repository.fetchEntries()

        // Then
        #expect(
            try storedEntries(in: repository) == ["alice/world", "bob/bobs-post"],
            "It should remove the entries of the current address the fetched list no longer contains, and only those"
        )
    }

    @Test
    func `It should store each fetched entry under the address the response carries`() async throws {
        // Given
        let repository = try makeRepository(
            networkService: WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(
                id: "bobs-post",
                address: "bob"
            )]),
            seeding: ["alice": ["hello"]]
        )

        // When
        try await repository.fetchEntries()

        // Then
        #expect(
            try storedEntries(in: repository) == ["bob/bobs-post"],
            "It should prune the current address but keep the address of the response on the stored entry"
        )
    }

    @Test
    func `It should store the fetched entries under the address they were fetched for`() async throws {
        // Given
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let networkService = WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(id: "world")]) {
            await sessionService.setSelectedAddress("bob")
        }
        let repository = try makeRepository(
            networkService: networkService,
            sessionService: sessionService,
            seeding: ["alice": ["hello"], "bob": ["bobs-post"]]
        )

        // When
        try await repository.fetchEntries()

        // Then
        #expect(
            networkService.calls == [.fetchWeblogEntries(address: "alice")],
            "It should fetch for the address in the session when the fetch starts"
        )
        #expect(
            sessionService.addressSnapshot == .address(current: "bob"),
            "It should have changed the session address while the fetch was in flight"
        )
        #expect(
            try storedEntries(in: repository) == ["alice/world", "bob/bobs-post"],
            "It should replace the entries of the fetched address and leave the newly selected address untouched"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should propagate the network error and stop when the operation fails`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = WeblogNetworkServiceProtocolMock(
            entries: [makeEntryResponse(id: "world")],
            failingMethods: [operation.expectedCall.method]
        )
        let repository = try makeRepository(
            networkService: networkService,
            seeding: ["alice": ["hello"]]
        )

        // When
        await #expect(
            throws: WeblogNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await perform(operation, on: repository)
        }

        // Then
        #expect(
            networkService.calls == [operation.expectedCall],
            "It should not make any other network call after the failure"
        )
        #expect(
            try storedEntries(in: repository) == ["alice/hello"],
            "It should not touch the stored entries"
        )
    }

    @Test
    func `It should be deallocated once released`() async throws {
        // Given
        weak var weakRepository: AnyObject?

        do {
            let repository = try makeRepository(
                networkService: WeblogNetworkServiceProtocolMock(entries: [makeEntryResponse(id: "hello")])
            )
            weakRepository = repository as AnyObject

            try await repository.fetchEntries()

            #expect(
                try storedEntries(in: repository) == ["alice/hello"],
                "It should have fetched and stored the entries"
            )
        }

        // When
        await wait { weakRepository == nil }

        // Then
        #expect(
            weakRepository == nil,
            "It should not be kept alive once released"
        )
    }
}

// MARK: - Operation

extension WeblogRepositoryTests {

    enum Operation: CaseIterable {

        case fetch
        case create
        case update
        case delete

        static let mutations: [Operation] = [.create, .update, .delete]
        static let saveDate = Date(timeIntervalSince1970: 1_700_000_000)

        var expectedCall: WeblogNetworkServiceProtocolMock.Call {
            switch self {
            case .fetch:
                .fetchWeblogEntries(address: "alice")
            case .create:
                .createWeblogEntry(
                    address: "bob",
                    content: "Hello",
                    status: "Live",
                    tags: ["swift"],
                    date: Self.saveDate
                )
            case .update:
                .updateWeblogEntry(
                    address: "bob",
                    entryID: "abc",
                    content: "Hello",
                    status: "Live",
                    tags: ["swift"],
                    date: Self.saveDate
                )
            case .delete:
                .deleteWeblogEntry(address: "bob", entryID: "hello")
            }
        }
    }
}

// MARK: - Builders

extension WeblogRepositoryTests {

    func makeRepository(
        networkService: WeblogNetworkServiceProtocolMock,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice")),
        seeding seededEntries: [String: [String]] = [:]
    ) throws -> any WeblogRepositoryProtocol {
        let persistenceService = WeblogPersistenceServiceFactory().makeWeblogPersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )

        for (address, ids) in seededEntries.sorted(by: { $0.key < $1.key }) {
            try persistenceService.storeEntries(
                address: address,
                entries: ids.map { makeStorableEntry(id: $0, address: address) }
            )
        }

        return WeblogRepositoryFactory().makeWeblogRepository(
            networkService: networkService,
            persistenceService: persistenceService,
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    func perform(
        _ operation: Operation,
        on repository: any WeblogRepositoryProtocol
    ) async throws {
        switch operation {
        case .fetch:
            try await repository.fetchEntries()
        case .create, .update:
            try await repository.createOrUpdateEntry(
                address: "bob",
                entryID: operation == .update ? "abc" : nil,
                body: "Hello",
                status: "Live",
                tags: ["swift"],
                date: Operation.saveDate
            )
        case .delete:
            try await repository.deleteEntry(address: "bob", entryID: "hello")
        }
    }

    func makeEntryResponse(
        id: String,
        address: String = "alice"
    ) -> EntryResponse {
        EntryResponse(
            id: id,
            location: "/\(id)",
            date: 1_700_000_000,
            status: "Live",
            title: "Title \(id)",
            body: "Body \(id)",
            address: address
        )
    }

    func makeStorableEntry(
        id: String,
        address: String
    ) -> StorableEntry {
        StorableEntry(
            id: id,
            title: "Title \(id)",
            body: "Body \(id)",
            date: 1_700_000_000,
            status: "Live",
            location: "/\(id)",
            address: address,
            tags: []
        )
    }

    func fetchEntries(
        in repository: any WeblogRepositoryProtocol
    ) throws -> [WeblogEntry] {
        try repository.entriesContainer.mainContext.fetch(
            FetchDescriptor<WeblogEntry>(
                sortBy: [.init(\.address), .init(\.id)]
            )
        )
    }

    func storedEntries(
        in repository: any WeblogRepositoryProtocol
    ) throws -> [String] {
        try fetchEntries(in: repository).map { "\($0.address)/\($0.id)" }
    }
}

// swiftlint:enable identifier_name
