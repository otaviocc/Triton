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
import CharmsPersistenceService
import CharmsRepository
import Foundation
import SessionServiceInterface
import SessionServiceTestSupport
import SwiftData
import Testing
@testable import CharmsNetworkService

@MainActor
struct CharmsRepositoryTests {

    // MARK: - Tests

    @Test
    func `It should fetch nothing while logged out`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        try await repository.fetchCatalogue()
        try await repository.fetchCharmCase()
        try await repository.fetchArtwork(charmID: "coffee")

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should not fetch the charm case without an address`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchCharmCase()

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should return without calling the network"
        )
    }

    @Test
    func `It should fetch the catalogue without an address`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        try await repository.fetchCatalogue()

        // Then
        #expect(
            networkService.calls == [.fetchCatalogue],
            "It should fetch the catalogue, which belongs to no address"
        )
    }

    @Test
    func `It should fetch the received charms, sent charms and settings of the current address`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await repository.fetchCharmCase()

        // Then
        #expect(
            networkService.calls.count == 3 && Set(networkService.calls) == [
                .fetchReceivedCharms(address: "alice"),
                .fetchSentCharms(address: "alice"),
                .fetchSettings(address: "alice")
            ],
            "It should request each part once for the address in the session"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should send the change and refetch what it affects for the given address`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        try await operation.perform(on: repository)

        // Then
        #expect(
            networkService.calls == [operation.expectedCall] + operation.expectedRefetch,
            "It should forward every argument and refetch the given address, not the one in the session"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should throw without calling the network when changing something while logged out`(
        operation: Operation
    ) async {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            authSessionService: AuthSessionServiceProtocolMock(isLoggedIn: false)
        )

        // When
        await #expect(
            throws: CharmsRepositoryError.notLoggedIn,
            "It should report that the user is logged out"
        ) {
            try await operation.perform(on: repository)
        }

        // Then
        #expect(
            networkService.calls.isEmpty,
            "It should not call the network"
        )
    }

    @Test(arguments: Operation.allCases)
    func `It should rethrow the network error and not refetch when a change fails`(
        operation: Operation
    ) async {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock(failingMethods: [operation.expectedCall.method])
        let repository = makeRepository(networkService: networkService)

        // When
        await #expect(
            throws: CharmsNetworkServiceProtocolMock.Failure.self,
            "It should let the network error through"
        ) {
            try await operation.perform(on: repository)
        }

        // Then
        #expect(
            networkService.calls == [operation.expectedCall],
            "It should not refetch after a failed change"
        )
    }

    @Test(arguments: [Operation.giveCharm, .setNoteHidden, .deleteNote])
    func `It should succeed when the refetch after a change fails`(
        operation: Operation
    ) async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock(
            failingMethods: [.fetchReceivedCharms, .fetchSentCharms]
        )
        let repository = makeRepository(networkService: networkService)

        // When
        try await operation.perform(on: repository)

        // Then
        #expect(
            networkService.calls == [operation.expectedCall] + operation.expectedRefetch,
            "It should have sent the change before the failing refetch"
        )
    }

    @Test
    func `It should surface the message of a rejected gift and not refetch`() async {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock(
            failures: [.giveCharm: CharmsNetworkServiceError.rejected(message: "Not giveable.")]
        )
        let repository = makeRepository(networkService: networkService)

        // When
        await #expect(
            throws: CharmsRepositoryError.rejected(message: "Not giveable."),
            "It should throw an error of its own with the server's message"
        ) {
            try await Operation.giveCharm.perform(on: repository)
        }

        // Then
        #expect(
            networkService.calls == [Operation.giveCharm.expectedCall],
            "It should not refetch after a rejected gift"
        )
    }
}

// MARK: - Operation

extension CharmsRepositoryTests {

    enum Operation: CaseIterable {

        case giveCharm
        case setNoteHidden
        case deleteNote
        case updateSettings

        var expectedCall: CharmsNetworkServiceProtocolMock.Call {
            switch self {
            case .giveCharm:
                .giveCharm(address: "bob", charmID: "coffee", recipient: "carol", note: "Hi", isNotePrivate: true)
            case .setNoteHidden:
                .setNoteHidden(address: "bob", giftID: 117, isHidden: true)
            case .deleteNote:
                .deleteNote(address: "bob", giftID: 117)
            case .updateSettings:
                .updateSettings(address: "bob", isPublic: true, showsSentCharms: nil)
            }
        }

        var expectedRefetch: [CharmsNetworkServiceProtocolMock.Call] {
            switch self {
            case .giveCharm: [.fetchSentCharms(address: "bob")]
            case .deleteNote, .setNoteHidden: [.fetchReceivedCharms(address: "bob")]
            case .updateSettings: []
            }
        }

        func perform(
            on repository: any CharmsRepositoryProtocol
        ) async throws {
            switch self {
            case .giveCharm:
                try await repository.giveCharm(
                    address: "bob",
                    charmID: "coffee",
                    recipient: "carol",
                    note: "Hi",
                    isNotePrivate: true
                )
            case .setNoteHidden:
                try await repository.setNoteHidden(address: "bob", giftID: 117, isHidden: true)
            case .deleteNote:
                try await repository.deleteNote(address: "bob", giftID: 117)
            case .updateSettings:
                try await repository.updateSettings(address: "bob", isPublic: true, showsSentCharms: nil)
            }
        }
    }
}

// MARK: - Builders

extension CharmsRepositoryTests {

    func makeRepository(
        networkService: any CharmsNetworkServiceProtocol,
        authSessionService: AuthSessionServiceProtocolMock = AuthSessionServiceProtocolMock(),
        sessionService: SessionServiceProtocolMock = SessionServiceProtocolMock(address: .address(current: "alice"))
    ) -> any CharmsRepositoryProtocol {
        CharmsRepositoryFactory().makeCharmsRepository(
            networkService: networkService,
            persistenceService: CharmsPersistenceServiceFactory().makeCharmsPersistenceService(
                inMemory: true,
                authSessionService: authSessionService
            ),
            authSessionService: authSessionService,
            sessionService: sessionService
        )
    }

    func makeCharm(
        _ charmID: String
    ) -> CharmResponse {
        CharmResponse(
            id: charmID,
            name: "The Coffee Charm",
            details: "For roasters.",
            category: "making-doing",
            categoryName: "Making & Doing",
            isGiveable: true,
            isAutomatic: false,
            timesGiven: 21,
            url: URL(filePath: "/charmodex")
        )
    }

    func makeGivenCharm(
        _ giftID: Int
    ) -> GivenCharmResponse {
        GivenCharmResponse(
            id: giftID,
            charmID: "coffee",
            name: "The Coffee Charm",
            sender: "carol",
            recipient: "dave",
            isSenderFormerMember: true,
            isRecipientFormerMember: false,
            given: 1_796_569_445,
            note: "Thanks!",
            isNotePrivate: true,
            isNoteHidden: false
        )
    }

    func fetchAll<Model: PersistentModel>(
        _ model: Model.Type,
        in repository: any CharmsRepositoryProtocol
    ) -> [Model] {
        do {
            return try repository.charmsContainer.mainContext.fetch(FetchDescriptor<Model>())
        } catch {
            Issue.record(error)
            return []
        }
    }

    func fetchGivenCharms(
        in repository: any CharmsRepositoryProtocol
    ) -> [String] {
        fetchAll(GivenCharm.self, in: repository)
            .map { "\($0.address)/\($0.direction)/\($0.giftID)" }
            .sorted()
    }
}

// swiftlint:enable identifier_name
