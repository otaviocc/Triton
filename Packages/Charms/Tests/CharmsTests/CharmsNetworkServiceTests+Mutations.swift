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
import MicroClientTestSupport
import Testing
@testable import CharmsNetworkService

extension CharmsNetworkServiceTests {

    // MARK: - Nested types

    private struct GiveBody: Decodable, Equatable {

        private enum CodingKeys: String, CodingKey {

            case charm
            case recipient = "to"
            case note
            case isNotePrivate = "note_private"
        }

        let charm: String
        let recipient: String
        let note: String?
        let isNotePrivate: Bool
    }

    // MARK: - Tests

    @Test
    func `It should send a settings change and yield the settings the server returns`() async throws {
        // Given
        let networkClient = makeNetworkClient(
            responses: [.updateSettings: #"{"settings":{"public":false,"show_sent":true}}"#]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.updateSettings(address: "alice", isPublic: false, showsSentCharms: nil)

        // Then
        #expect(
            await networkClient.requests == [
                .init(
                    method: .patch,
                    path: "/address/alice/charms/settings",
                    body: Data(#"{"public":false}"#.utf8)
                )
            ],
            "It should only send the changed setting, without a follow-up GET"
        )
        #expect(
            await firstContent(of: networkService) == .settings(
                address: "alice",
                settings: CharmCaseSettingsResponse(isPublic: false, showsSentCharms: true)
            ),
            "It should yield both settings from the response"
        )
    }

    @Test
    func `It should send the charm to give`() async throws {
        // Given
        let networkClient = makeNetworkClient(responses: [.give: Self.messageJSON])
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.giveCharm(
            address: "alice",
            charmID: "coffee",
            recipient: "bob",
            note: "Thanks!",
            isNotePrivate: true
        )

        // Then
        let request = try #require(await networkClient.requests.first)
        let body = try #require(request.body)

        #expect(
            request.method == .post && request.path == "/address/alice/charms",
            "It should post to the charms of the giving address"
        )
        #expect(
            try JSONDecoder().decode(GiveBody.self, from: body) == GiveBody(
                charm: "coffee",
                recipient: "bob",
                note: "Thanks!",
                isNotePrivate: true
            ),
            "It should send every argument"
        )
    }

    @Test
    func `It should send the note changes`() async throws {
        // Given
        let networkClient = makeNetworkClient(
            responses: [.updateNote: Self.messageJSON, .deleteNote: Self.messageJSON]
        )
        let networkService = makeNetworkService(networkClient: networkClient)

        // When
        try await networkService.setNoteHidden(address: "alice", giftID: 117, isHidden: true)
        try await networkService.deleteNote(address: "alice", giftID: 117)

        // Then
        #expect(
            await networkClient.requests == [
                .init(
                    method: .patch,
                    path: "/address/alice/charms/117",
                    body: Data(#"{"note_hidden":true}"#.utf8)
                ),
                .init(method: .delete, path: "/address/alice/charms/117/note", body: nil)
            ],
            "It should address the gift by its identifier"
        )
    }
}

// swiftlint:enable identifier_name
