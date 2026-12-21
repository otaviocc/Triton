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
    func `It should persist every field of the emitted entries under their fetched address`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit(FetchedWordwrapEntries(address: "alice", entries: Self.emittedEntries))

        await wait { (try? fetchEntries(in: repository).count) == 2 }

        // Then
        let entries = try fetchEntries(in: repository)

        #expect(
            entries.map(\.entry) == ["one", "two"],
            "It should store every emitted entry"
        )
        #expect(
            entries.map(\.address) == ["alice", "alice"],
            "It should store the entries under the address they were fetched for"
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
        #expect(
            entries.map(\.updatedAt) == [200, 400],
            "It should store the update time of each entry"
        )
        #expect(
            try countEntries(updatedAt: 200, in: repository) == 1 && countEntries(updatedAt: 400, in: repository) == 1,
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
    func `It should store a list that arrives late under the address it was fetched for`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(
            networkService: networkService,
            sessionService: sessionService
        )

        networkService.emit(makeFetchedEntries(address: "alice", entries: ["one"]))
        await wait { (try? fetchEntries(in: repository).isEmpty) == false }

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit(makeFetchedEntries(address: "alice", entries: ["one", "two"]))

        await wait { (try? fetchEntries(in: repository).count) == 2 }

        // Then
        #expect(
            try fetchEntries(in: repository).map { "\($0.address)/\($0.entry)" } == ["alice/one", "alice/two"],
            "It should store the late list under the address it was fetched for, not the new session address"
        )
    }

    @Test
    func `It should skip the lists the stream emits while logged out`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: authSessionService
        )

        networkService.emit(makeFetchedEntries(address: "alice", entries: ["one"]))
        networkService.emit(makeFetchedEntries(address: "alice", entries: ["one"]))
        await wait { authSessionService.isLoggedInReadCount >= 2 }

        // When
        await authSessionService.setAccessToken("token")
        networkService.emit(makeFetchedEntries(address: "bob", entries: ["two"]))

        await wait { (try? fetchEntries(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchEntries(in: repository).map { "\($0.address)/\($0.entry)" } == ["bob/two"],
            "It should only store the list emitted after logging in"
        )
    }

    @Test
    func `It should store the lists the stream emits even when the session has no address`() async throws {
        // Given
        let networkService = WordwrapNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        networkService.emit(makeFetchedEntries(address: "bob", entries: ["two"]))

        await wait { (try? fetchEntries(in: repository).isEmpty) == false }

        // Then
        #expect(
            try fetchEntries(in: repository).map { "\($0.address)/\($0.entry)" } == ["bob/two"],
            "It should store the list under the address it was fetched for"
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

            networkService.emit(makeFetchedEntries(address: "alice", entries: ["one"]))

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
