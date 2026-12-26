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
import StatusPersistenceService
import StatusRepository
import SwiftData
import Testing

extension StatusRepositoryTests {

    @Test
    func `It should not post when logged out`() async {
        // Given
        let networkService = StatusNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        await wait { networkService.calls == [.fetchStatuses] }

        // When
        await #expect(
            throws: StatusRepositoryError.notLoggedIn,
            "It should report that the user is logged out"
        ) {
            try await repository.postStatus(address: "alice", emoji: "🚀", content: "Shipping")
        }

        // Then
        #expect(
            networkService.calls == [.fetchStatuses],
            "It should not send the status to the network"
        )
    }

    @Test
    func `It should fetch and mute when logged out`() async throws {
        // Given
        let networkService = StatusNetworkServiceProtocolMock(
            statuses: [makeStatusResponse(id: "status-1", address: "alice")]
        )
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        await wait { (try? fetchStatuses(in: repository).count) == 1 }

        // When
        try await repository.fetchStatuses()
        try await repository.muteAddress(address: "alice")
        try await repository.muteAddress(address: "bob")
        try await repository.unmuteAddress(address: "alice")
        try await repository.muteKeyword(keyword: "spoiler")
        try await repository.muteKeyword(keyword: "crypto")
        try await repository.unmuteKeyword(keyword: "spoiler")

        // Then
        let context = repository.statusesContainer.mainContext

        #expect(
            networkService.calls == [.fetchStatuses, .fetchStatuses],
            "It should fetch on creation and on demand"
        )
        #expect(
            try context.fetch(MutedAddress.fetchDescriptor()).map(\.address) == ["bob"],
            "It should mute and unmute addresses"
        )
        #expect(
            try context.fetch(MutedKeyword.fetchDescriptor()).map(\.keyword) == ["crypto"],
            "It should mute and unmute keywords"
        )
    }
}

// swiftlint:enable identifier_name
