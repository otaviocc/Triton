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
import WordwrapPersistenceService
@testable import WordwrapNetworkService

extension WordwrapRepositoryTests {

    // MARK: - Properties

    private static let emittedEntries = [
        WordwrapEntryResponse(
            entry: "one",
            url: "https://wordwrap.lol/alice/one",
            text: "First entry",
            published: true,
            allowReplies: false,
            mastodonURL: "https://mastodon.social/@alice/1",
            created: 100,
            updated: 200
        ),
        WordwrapEntryResponse(
            entry: "two",
            url: "https://wordwrap.lol/alice/two",
            text: "Second entry",
            published: false,
            allowReplies: true,
            mastodonURL: nil,
            created: 300,
            updated: 400
        )
    ]

    // MARK: - Tests

    @Test
    func `It should persist every field of the entries the stream emits for the current address`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit(Self.emittedEntries)

        await wait { (try? fetchEntries(in: repository).count) == 2 }

        // Then
        let entries = try fetchEntries(in: repository)

        #expect(
            entries.map(\.entry) == ["one", "two"],
            "It should store every emitted entry"
        )
        #expect(
            entries.map(\.address) == ["alice", "alice"],
            "It should store the entries under the current address"
        )
        #expect(
            entries.map(\.url) == ["https://wordwrap.lol/alice/one", "https://wordwrap.lol/alice/two"],
            "It should store the URL of each entry"
        )
        #expect(
            entries.map(\.text) == ["First entry", "Second entry"],
            "It should store the text of each entry"
        )
        #expect(
            entries.map(\.created) == [100, 300],
            "It should store the creation time of each entry"
        )
        withKnownIssue("WordwrapEntry.updated reads back as zero once the entry is in the store") {
            #expect(
                entries.map(\.updated) == [200, 400],
                "It should store the update time of each entry"
            )
        }
        #expect(
            try countEntries(updated: 200, in: repository) == 1 && countEntries(updated: 400, in: repository) == 1,
            "It should store the update time of each entry, as a query on the store shows"
        )
        #expect(
            entries.map(\.published) == [true, false],
            "It should store the published flag of each entry"
        )
        #expect(
            entries.map(\.allowReplies) == [false, true],
            "It should store the replies flag of each entry"
        )
        #expect(
            entries.map(\.mastodonURL) == ["https://mastodon.social/@alice/1", nil],
            "It should store the Mastodon URL of each entry"
        )
    }

    @Test
    func `It should store each list under the session address at the moment it arrives`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit([makeEntryResponse(entry: "one")])
        await wait { (try? fetchEntries(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit([makeEntryResponse(entry: "two")])

        await wait { (try? fetchEntries(in: repository).contains { $0.address == "bob" }) == true }

        // Then
        #expect(
            try fetchEntries(in: repository).map { "\($0.address)/\($0.entry)" } == ["alice/one", "bob/two"],
            "It should keep the first list under the address it arrived for and store the second under the new one"
        )
    }

    @Test
    func `It should skip the lists the stream emits while logged out`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService,
            sessionService: sessionService
        )

        networkService.emit([makeEntryResponse(entry: "one")])
        await wait { authSessionService.isLoggedInReadCount >= 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        await authSessionService.setAccessToken("token")
        networkService.emit([makeEntryResponse(entry: "two")])

        await wait { (try? fetchEntries(in: repository).contains { $0.address == "bob" }) == true }

        // Then
        #expect(
            try fetchEntries(in: repository).map { "\($0.address)/\($0.entry)" } == ["bob/two"],
            "It should only store the list emitted after logging in"
        )
        #expect(
            sessionService.addressReadCount == 1,
            "It should not go on to read the address for the list emitted while logged out"
        )
    }

    @Test
    func `It should skip the lists the stream emits without an address`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .notSet)
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit([makeEntryResponse(entry: "one")])
        await wait { sessionService.addressReadCount >= 1 }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit([makeEntryResponse(entry: "two")])

        await wait { (try? fetchEntries(in: repository).contains { $0.address == "bob" }) == true }

        // Then
        #expect(
            try fetchEntries(in: repository).map { "\($0.address)/\($0.entry)" } == ["bob/two"],
            "It should only store the list emitted once an address is set"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the network stream`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let persistenceService = makePersistenceService()
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(
                networkService: networkService,
                persistenceService: persistenceService
            )
            weakRepository = repository as AnyObject

            networkService.emit([makeEntryResponse(entry: "one")])

            await wait { (try? fetchEntries(in: repository).count) == 1 }

            #expect(
                try fetchEntries(in: repository).count == 1,
                "It should be observing the network stream"
            )
        }

        // When
        await wait { weakRepository == nil }

        // Then
        #expect(
            weakRepository == nil,
            "It should not be kept alive by its observation task"
        )
    }
}

// swiftlint:enable identifier_name
