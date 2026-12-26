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
import StatusPersistenceService
import StatusRepository
import SwiftData
import Testing
@testable import StatusNetworkService

@MainActor
struct StatusRepositoryTests {

    @Test
    func `It should fetch and persist the statuses as soon as it is created`() async throws {
        // Given
        let networkService = StatusNetworkServiceProtocolMock(
            statuses: [
                makeStatusResponse(
                    id: "status-1",
                    address: "alice",
                    timestamp: "1700000000",
                    emojiIcon: "🚀",
                    markdownContent: "Shipping",
                    externalURL: URL(string: "https://social.example/@alice/1")
                ),
                makeStatusResponse(
                    id: "status-2",
                    address: "bob",
                    timestamp: "1700000500.5",
                    emojiIcon: "☕️",
                    markdownContent: "Coffee"
                )
            ]
        )

        // When
        let repository = makeRepository(networkService: networkService)

        await wait { (try? fetchStatuses(in: repository).count) == 2 }

        // Then
        let statuses = try fetchStatuses(in: repository)

        #expect(
            networkService.calls == [.fetchStatuses],
            "It should fetch the statuses once on creation"
        )
        #expect(
            statuses.map(\.username) == ["alice", "bob"],
            "It should store the address as the username"
        )
        #expect(
            statuses.map(\.statusID) == ["status-1", "status-2"],
            "It should store the ID as the status ID"
        )
        #expect(
            statuses.map(\.timestamp) == [1_700_000_000, 1_700_000_500.5],
            "It should convert the timestamp string to a number"
        )
        #expect(
            statuses.map(\.icon) == ["🚀", "☕️"],
            "It should store the emoji icon as the icon"
        )
        #expect(
            statuses.map(\.content) == ["Shipping", "Coffee"],
            "It should store the Markdown content as the content"
        )
        #expect(
            statuses.map(\.externalURL) == [URL(string: "https://social.example/@alice/1"), nil],
            "It should store the external URL, or none"
        )
    }

    @Test
    func `It should store a timestamp that is not a number as zero`() async throws {
        // Given
        let networkService = StatusNetworkServiceProtocolMock(
            statuses: [makeStatusResponse(id: "status-1", address: "alice", timestamp: "yesterday")]
        )

        // When
        let repository = makeRepository(networkService: networkService)

        await wait { (try? fetchStatuses(in: repository).count) == 1 }

        // Then
        #expect(
            try fetchStatuses(in: repository).map(\.timestamp) == [0],
            "It should fall back to zero when the timestamp cannot be parsed"
        )
    }

    @Test
    func `It should persist the statuses it fetches on demand`() async throws {
        // Given
        let networkService = StatusNetworkServiceProtocolMock(
            statuses: [makeStatusResponse(id: "status-1", address: "alice")]
        )
        let repository = makeRepository(networkService: networkService)

        await wait { (try? fetchStatuses(in: repository).count) == 1 }

        networkService.setStatuses([
            makeStatusResponse(id: "status-2", address: "alice"),
            makeStatusResponse(id: "status-3", address: "bob")
        ])

        // When
        try await repository.fetchStatuses()

        // Then
        #expect(
            networkService.calls == [.fetchStatuses, .fetchStatuses],
            "It should fetch again after the initial fetch"
        )
        #expect(
            try fetchStatuses(in: repository).map { "\($0.username)/\($0.statusID)" } == [
                "alice/status-2",
                "bob/status-3"
            ],
            "It should store the fetched statuses, replacing the older status of the same username"
        )
    }

    @Test
    func `It should recover from a failing initial fetch`() async throws {
        // Given
        let networkService = StatusNetworkServiceProtocolMock(
            statuses: [makeStatusResponse(id: "status-1", address: "alice")],
            failingMethods: [.fetchStatuses]
        )
        let repository = makeRepository(networkService: networkService)

        await wait { networkService.calls == [.fetchStatuses] }

        #expect(
            try fetchStatuses(in: repository).isEmpty,
            "It should store nothing when the initial fetch fails"
        )

        // When
        networkService.setFailing(false, for: .fetchStatuses)
        try await repository.fetchStatuses()

        // Then
        #expect(
            try fetchStatuses(in: repository).map(\.statusID) == ["status-1"],
            "It should store the statuses of the next fetch"
        )
    }

    @Test
    func `It should propagate the network error when fetching fails`() async throws {
        // Given
        let networkService = StatusNetworkServiceProtocolMock(
            statuses: [makeStatusResponse(id: "status-1", address: "alice")]
        )
        let repository = makeRepository(networkService: networkService)

        await wait { (try? fetchStatuses(in: repository).count) == 1 }

        networkService.setStatuses([makeStatusResponse(id: "status-2", address: "alice")])
        networkService.setFailing(true, for: .fetchStatuses)

        // When
        await #expect(
            throws: StatusNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await repository.fetchStatuses()
        }

        // Then
        #expect(
            try fetchStatuses(in: repository).map(\.statusID) == ["status-1"],
            "It should keep the stored statuses"
        )
    }

    @Test
    func `It should forward the status to post without refetching`() async throws {
        // Given
        let networkService = StatusNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        await wait { networkService.calls == [.fetchStatuses] }

        // When
        try await repository.postStatus(address: "alice", emoji: "🚀", content: "Shipping")

        // Then
        #expect(
            networkService.calls == [
                .fetchStatuses,
                .postStatus(address: "alice", emoji: "🚀", content: "Shipping")
            ],
            "It should forward the address, emoji and content once, leaving the refetch to the caller"
        )
    }

    @Test
    func `It should propagate the network error when posting fails`() async {
        // Given
        let networkService = StatusNetworkServiceProtocolMock(failingMethods: [.postStatus])
        let repository = makeRepository(networkService: networkService)

        // When
        let post = { try await repository.postStatus(address: "alice", emoji: "🚀", content: "Shipping") }

        // Then
        await #expect(
            throws: StatusNetworkServiceProtocolMock.Failure.self,
            "It should rethrow the network service error"
        ) {
            try await post()
        }
    }

    @Test
    func `It should mute and unmute addresses in the store`() async throws {
        // Given
        let repository = makeRepository(networkService: StatusNetworkServiceProtocolMock())

        // When
        try await repository.muteAddress(address: "alice")
        try await repository.muteAddress(address: "bob")
        try await repository.unmuteAddress(address: "alice")

        // Then
        #expect(
            try repository.statusesContainer.mainContext
                .fetch(MutedAddress.fetchDescriptor())
                .map(\.address) == ["bob"],
            "It should store the muted addresses and delete the unmuted one"
        )
    }

    @Test
    func `It should mute and unmute keywords in the store`() async throws {
        // Given
        let repository = makeRepository(networkService: StatusNetworkServiceProtocolMock())

        // When
        try await repository.muteKeyword(keyword: "spoiler")
        try await repository.muteKeyword(keyword: "crypto")
        try await repository.unmuteKeyword(keyword: "spoiler")

        // Then
        #expect(
            try repository.statusesContainer.mainContext
                .fetch(MutedKeyword.fetchDescriptor())
                .map(\.keyword) == ["crypto"],
            "It should store the muted keywords and delete the unmuted one"
        )
    }

    @Test
    func `It should expose the container of the persistence service`() {
        // Given
        let persistenceService = makePersistenceService()

        // When
        let repository = makeRepository(
            networkService: StatusNetworkServiceProtocolMock(),
            persistenceService: persistenceService
        )

        // Then
        #expect(
            repository.statusesContainer === persistenceService.container,
            "It should read the statuses from the persistence service container"
        )
    }

    @Test
    func `It should be deallocated while it is still syncing periodically`() async throws {
        // Given
        let networkService = StatusNetworkServiceProtocolMock(
            statuses: [makeStatusResponse(id: "status-1", address: "alice")]
        )
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(networkService: networkService)
            weakRepository = repository as AnyObject

            await wait { (try? fetchStatuses(in: repository).count) == 1 }

            #expect(
                try fetchStatuses(in: repository).count == 1,
                "It should have started syncing"
            )
        }

        // When
        await wait { weakRepository == nil }

        // Then
        #expect(
            weakRepository == nil,
            "It should not be kept alive by its sync task"
        )
    }
}

// MARK: - Builders

extension StatusRepositoryTests {

    func makeRepository(
        networkService: StatusNetworkServiceProtocolMock,
        persistenceService: (any StatusPersistenceServiceProtocol)? = nil,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock()
    ) -> any StatusRepositoryProtocol {
        StatusRepositoryFactory().makeStatusRepository(
            networkService: networkService,
            persistenceService: persistenceService ?? makePersistenceService(),
            authSessionService: authSessionService
        )
    }

    func makePersistenceService() -> any StatusPersistenceServiceProtocol {
        StatusPersistenceServiceFactory().makeStatusPersistenceService(
            inMemory: true,
            authSessionService: AuthSessionServiceProtocolMock()
        )
    }

    func makeStatusResponse(
        id: String,
        address: String,
        timestamp: String = "1700000000",
        emojiIcon: String = "🚀",
        markdownContent: String = "Shipping",
        externalURL: URL? = nil
    ) -> StatusResponse {
        StatusResponse(
            id: id,
            address: address,
            timestamp: timestamp,
            emojiIcon: emojiIcon,
            markdownContent: markdownContent,
            externalURL: externalURL
        )
    }

    func fetchStatuses(
        in repository: any StatusRepositoryProtocol
    ) throws -> [Status] {
        try repository.statusesContainer.mainContext.fetch(
            FetchDescriptor<Status>(sortBy: [.init(\.username)])
        )
    }
}

// swiftlint:enable identifier_name
