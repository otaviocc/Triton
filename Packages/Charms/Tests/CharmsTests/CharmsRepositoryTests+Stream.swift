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
import MicroClientTestSupport
import SessionServiceInterface
import SessionServiceTestSupport
import Testing
@testable import CharmsNetworkService

extension CharmsRepositoryTests {

    // MARK: - Tests

    @Test
    func `It should store every field of the emitted catalogue`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(networkService: networkService)

        // When
        networkService.emit(.catalogue([makeCharm("coffee")]))
        await wait { !fetchAll(Charm.self, in: repository).isEmpty }

        // Then
        let charm = try #require(fetchAll(Charm.self, in: repository).first)

        #expect(
            [charm.charmID, charm.name, charm.details, charm.category, charm.categoryName] == [
                "coffee",
                "The Coffee Charm",
                "For roasters.",
                "making-doing",
                "Making & Doing"
            ],
            "It should store the texts of the charm"
        )
        #expect(
            charm.isGiveable && !charm.isAutomatic,
            "It should store the flags of the charm"
        )
        #expect(
            charm.timesGiven == 21 && charm.url.path() == "/charmodex",
            "It should store the count and the URL of the charm"
        )
    }

    @Test
    func `It should store every field of the emitted charms under their fetched address and direction`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let repository = makeRepository(
            networkService: networkService,
            sessionService: SessionServiceProtocolMock(address: .notSet)
        )

        // When
        networkService.emit(.receivedCharms(address: "bob", charms: [makeGivenCharm(1)]))
        networkService.emit(.sentCharms(address: "bob", charms: [makeGivenCharm(1), makeGivenCharm(2)]))
        await wait { fetchGivenCharms(in: repository).count == 3 }

        // Then
        let charm = try #require(fetchAll(GivenCharm.self, in: repository).first)

        #expect(
            fetchGivenCharms(in: repository) == ["bob/received/1", "bob/sent/1", "bob/sent/2"],
            "It should store each list under its direction and address, not the one in the session"
        )
        #expect(
            [charm.charmID, charm.name, charm.sender, charm.recipient, charm.note] == [
                "coffee",
                "The Coffee Charm",
                "carol",
                "dave",
                "Thanks!"
            ],
            "It should store the texts of the charm"
        )
        #expect(
            charm.given == 1_796_569_445,
            "It should store when the charm was given"
        )
        #expect(
            charm.isSenderFormerMember && !charm.isRecipientFormerMember,
            "It should store the former member flags"
        )
        #expect(
            charm.isNotePrivate && !charm.isNoteHidden,
            "It should store the note flags"
        )
    }

    @Test
    func `It should store late content under the address it was fetched for`() async throws {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let sessionService = SessionServiceProtocolMock(address: .address(current: "alice"))
        let repository = makeRepository(networkService: networkService, sessionService: sessionService)

        // When
        await sessionService.setSelectedAddress("bob")
        networkService.emit(.receivedCharms(address: "alice", charms: [makeGivenCharm(1)]))
        networkService.emit(
            .settings(address: "alice", settings: CharmCaseSettingsResponse(isPublic: true, showsSentCharms: false))
        )
        await wait { !fetchAll(CharmCaseSettings.self, in: repository).isEmpty }

        // Then
        let settings = try #require(fetchAll(CharmCaseSettings.self, in: repository).first)

        #expect(
            fetchGivenCharms(in: repository) == ["alice/received/1"],
            "It should not store the charms under the new session address"
        )
        #expect(
            settings.address == "alice" && settings.isPublic && !settings.showsSentCharms,
            "It should not store the settings under the new session address"
        )
    }

    @Test
    func `It should skip the content the stream emits while logged out`() async {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        let authSessionService = AuthSessionServiceProtocolMock(isLoggedIn: false)
        let repository = makeRepository(networkService: networkService, authSessionService: authSessionService)

        networkService.emit(.receivedCharms(address: "alice", charms: [makeGivenCharm(1)]))
        networkService.emit(.catalogue([makeCharm("coffee")]))
        networkService.emit(.catalogue([makeCharm("coffee")]))
        await wait { authSessionService.isLoggedInReadCount >= 3 }

        // When
        authSessionService.logIn()
        networkService.emit(.sentCharms(address: "bob", charms: [makeGivenCharm(2)]))
        await wait { fetchGivenCharms(in: repository).contains("bob/sent/2") }

        // Then
        #expect(
            fetchGivenCharms(in: repository) == ["bob/sent/2"],
            "It should only store the list emitted after logging in"
        )
        #expect(
            fetchAll(Charm.self, in: repository).isEmpty,
            "It should not store the catalogue emitted while logged out"
        )
    }

    @Test(arguments: [NetworkClientProtocolMock.Endpoint.received, .sent, .settings])
    func `It should store the other parts of the charm case when one fails, and still throw`(
        failingEndpoint: NetworkClientProtocolMock.Endpoint
    ) async {
        // Given
        let networkClient = CharmsNetworkServiceTests().makeNetworkClient(
            responses: [
                .received: CharmsNetworkServiceTests.charmCaseJSON,
                .sent: CharmsNetworkServiceTests.charmCaseJSON,
                .settings: #"{"settings":{"public":true,"show_sent":false}}"#
            ]
        )
        await networkClient.setFailing(true, for: failingEndpoint)
        let repository = makeRepository(
            networkService: CharmsNetworkServiceFactory().makeCharmsNetworkService(networkClient: networkClient)
        )

        // When
        await #expect(
            throws: NetworkClientProtocolMock.Failure.self,
            "It should throw the error of the failed part"
        ) {
            try await repository.fetchCharmCase()
        }

        let expectedCharms = (failingEndpoint == .received ? [] : ["alice/received/117", "alice/received/98"])
            + (failingEndpoint == .sent ? [] : ["alice/sent/117", "alice/sent/98"])
        let expectedSettings = failingEndpoint == .settings ? [] : ["alice"]

        await wait {
            fetchGivenCharms(in: repository) == expectedCharms
                && fetchAll(CharmCaseSettings.self, in: repository).map(\.address) == expectedSettings
        }

        // Then
        #expect(
            fetchGivenCharms(in: repository) == expectedCharms,
            "It should store the lists that were fetched"
        )
        #expect(
            fetchAll(CharmCaseSettings.self, in: repository).map(\.address) == expectedSettings,
            "It should store the settings when they were fetched"
        )
    }

    @Test
    func `It should be deallocated while it is still observing the network stream`() async {
        // Given
        let networkService = CharmsNetworkServiceProtocolMock()
        weak var weakRepository: AnyObject?

        do {
            let repository = makeRepository(networkService: networkService)
            weakRepository = repository as AnyObject

            networkService.emit(.catalogue([makeCharm("coffee")]))
            await wait { !fetchAll(Charm.self, in: repository).isEmpty }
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
