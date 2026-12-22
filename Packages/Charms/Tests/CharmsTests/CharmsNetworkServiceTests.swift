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
@testable import CharmsNetworkService

struct CharmsNetworkServiceTests {

    // MARK: - Tests

    @Test
    func `It should yield the fetched catalogue into the stream`() async throws {
        // Given
        let networkService = makeNetworkService(
            responses: [
                .catalogue: #"""
                {"charms":[{"id":"coffee","name":"The Coffee Charm","description":"For roasters.",\#
                "category":"making-doing","category_name":"Making & Doing","giveable":true,"automatic":false,\#
                "times_given":21,"url":"https://charms.lol/charmodex#coffee"}]}
                """#
            ]
        )

        // When
        try await networkService.fetchCatalogue()

        // Then
        #expect(
            try await firstContent(of: networkService) == .catalogue(
                [
                    CharmResponse(
                        id: "coffee",
                        name: "The Coffee Charm",
                        details: "For roasters.",
                        category: "making-doing",
                        categoryName: "Making & Doing",
                        isGiveable: true,
                        isAutomatic: false,
                        timesGiven: 21,
                        url: #require(URL(string: "https://charms.lol/charmodex#coffee"))
                    )
                ]
            ),
            "It should map every field of the charm"
        )
    }

    @Test
    func `It should yield the fetched artwork under the requested identifier`() async throws {
        // Given
        let networkService = makeNetworkService(
            responses: [
                .artwork: #"""
                {"charm":{"id":"Coffee","name":"The Coffee Charm","description":"For roasters.",\#
                "category":"making-doing","category_name":"Making & Doing","giveable":true,"automatic":false,\#
                "times_given":21,"url":"https://charms.lol/charmodex#coffee","svg":"<svg></svg>"}}
                """#
            ]
        )

        // When
        try await networkService.fetchArtwork(charmID: "coffee")

        // Then
        #expect(
            await firstContent(of: networkService) == .artwork(
                CharmArtworkResponse(charmID: "coffee", svg: "<svg></svg>")
            ),
            "It should pair the artwork with the identifier it was requested for"
        )
    }

    @Test
    func `It should yield the fetched received charms with their address`() async throws {
        // Given
        let networkService = makeNetworkService(responses: [.received: Self.charmCaseJSON])

        // When
        try await networkService.fetchReceivedCharms(for: "alice")

        // Then
        #expect(
            await firstContent(of: networkService) == .receivedCharms(address: "alice", charms: Self.givenCharms),
            "It should map every field and pair the charms with the address"
        )
    }

    @Test
    func `It should yield the fetched sent charms with their address`() async throws {
        // Given
        let networkService = makeNetworkService(responses: [.sent: Self.charmCaseJSON])

        // When
        try await networkService.fetchSentCharms(for: "alice")

        // Then
        #expect(
            await firstContent(of: networkService) == .sentCharms(address: "alice", charms: Self.givenCharms),
            "It should map every field and pair the charms with the address"
        )
    }

    @Test
    func `It should yield the fetched settings with their address`() async throws {
        // Given
        let networkService = makeNetworkService(
            responses: [.settings: #"{"settings":{"public":true,"show_sent":false}}"#]
        )

        // When
        try await networkService.fetchSettings(for: "alice")

        // Then
        #expect(
            await firstContent(of: networkService) == .settings(
                address: "alice",
                settings: CharmCaseSettingsResponse(isPublic: true, showsSentCharms: false)
            ),
            "It should pair the settings with the address"
        )
    }
}

// MARK: - Operation

extension CharmsNetworkServiceTests {

    enum Operation: CaseIterable {

        case fetchCatalogue
        case fetchArtwork
        case fetchReceivedCharms
        case fetchSentCharms
        case fetchSettings
        case giveCharm
        case setNoteHidden
        case deleteNote
        case updateSettings

        var endpoint: NetworkClientProtocolMock.Endpoint {
            switch self {
            case .fetchCatalogue: .catalogue
            case .fetchArtwork: .artwork
            case .fetchReceivedCharms: .received
            case .fetchSentCharms: .sent
            case .fetchSettings: .settings
            case .giveCharm: .give
            case .setNoteHidden: .updateNote
            case .deleteNote: .deleteNote
            case .updateSettings: .updateSettings
            }
        }

        func perform(
            on networkService: any CharmsNetworkServiceProtocol
        ) async throws {
            switch self {
            case .fetchCatalogue:
                try await networkService.fetchCatalogue()
            case .fetchArtwork:
                try await networkService.fetchArtwork(charmID: "coffee")
            case .fetchReceivedCharms:
                try await networkService.fetchReceivedCharms(for: "alice")
            case .fetchSentCharms:
                try await networkService.fetchSentCharms(for: "alice")
            case .fetchSettings:
                try await networkService.fetchSettings(for: "alice")
            case .giveCharm:
                try await networkService.giveCharm(
                    address: "alice",
                    charmID: "coffee",
                    recipient: "bob",
                    note: nil,
                    isNotePrivate: false
                )
            case .setNoteHidden:
                try await networkService.setNoteHidden(address: "alice", giftID: 117, isHidden: true)
            case .deleteNote:
                try await networkService.deleteNote(address: "alice", giftID: 117)
            case .updateSettings:
                try await networkService.updateSettings(address: "alice", isPublic: true, showsSentCharms: true)
            }
        }
    }
}

// MARK: - Builders

extension CharmsNetworkServiceTests {

    static let messageJSON = #"{"message":"Done."}"#

    static let charmCaseJSON = #"""
    {"public":true,"charms":[\#
    {"id":117,"charm":"coffee","name":"The Coffee Charm","from":"bob","to":"alice",\#
    "from_former_member":true,"to_former_member":false,\#
    "given":"2026-12-06T15:04:05+00:00","timestamp":1796569445,\#
    "note":"Thanks!","note_private":true,"note_hidden":false},\#
    {"id":98,"charm":"bug-hunter","name":"The Bug Hunter Charm","from":null,"to":null,\#
    "from_former_member":false,"to_former_member":true,\#
    "given":"2026-11-02T18:30:00+00:00","timestamp":1793644200,\#
    "note":null,"note_private":false,"note_hidden":true}]}
    """#

    static let givenCharms = [
        GivenCharmResponse(
            id: 117,
            charmID: "coffee",
            name: "The Coffee Charm",
            sender: "bob",
            recipient: "alice",
            isSenderFormerMember: true,
            isRecipientFormerMember: false,
            given: 1_796_569_445,
            note: "Thanks!",
            isNotePrivate: true,
            isNoteHidden: false
        ),
        GivenCharmResponse(
            id: 98,
            charmID: "bug-hunter",
            name: "The Bug Hunter Charm",
            sender: nil,
            recipient: nil,
            isSenderFormerMember: false,
            isRecipientFormerMember: true,
            given: 1_793_644_200,
            note: nil,
            isNotePrivate: false,
            isNoteHidden: true
        )
    ]

    func makeNetworkClient(
        responses: [NetworkClientProtocolMock.Endpoint: String]
    ) -> NetworkClientProtocolMock {
        NetworkClientProtocolMock(
            responses: responses.mapValues { response in
                Data(#"{"request":{"status_code":200,"success":true},"response":\#(response)}"#.utf8)
            }
        )
    }

    func makeNetworkService(
        networkClient: any NetworkClientProtocol
    ) -> any CharmsNetworkServiceProtocol {
        CharmsNetworkServiceFactory().makeCharmsNetworkService(networkClient: networkClient)
    }

    func makeNetworkService(
        responses: [NetworkClientProtocolMock.Endpoint: String]
    ) -> any CharmsNetworkServiceProtocol {
        makeNetworkService(networkClient: makeNetworkClient(responses: responses))
    }

    @MainActor
    func firstContent(
        of networkService: any CharmsNetworkServiceProtocol,
        sourceLocation: SourceLocation = #_sourceLocation
    ) async -> FetchedCharmsContent? {
        var content: FetchedCharmsContent?

        let task = Task {
            for await fetched in networkService.contentStream() {
                content = fetched
                break
            }
        }

        await wait(sourceLocation: sourceLocation) { content != nil }
        task.cancel()

        return content
    }
}

extension NetworkClientProtocolMock.Endpoint {

    static let catalogue = Self(method: .get, path: "/charms")
    static let artwork = Self(method: .get, path: "/charms/coffee")
    static let received = Self(method: .get, path: "/address/alice/charms")
    static let sent = Self(method: .get, path: "/address/alice/charms/sent")
    static let settings = Self(method: .get, path: "/address/alice/charms/settings")
    static let give = Self(method: .post, path: "/address/alice/charms")
    static let updateSettings = Self(method: .patch, path: "/address/alice/charms/settings")
    static let updateNote = Self(method: .patch, path: "/address/alice/charms/117")
    static let deleteNote = Self(method: .delete, path: "/address/alice/charms/117/note")
}

// swiftlint:enable identifier_name
