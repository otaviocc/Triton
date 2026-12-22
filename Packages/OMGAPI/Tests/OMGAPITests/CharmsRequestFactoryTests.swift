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
import Testing
@testable import OMGAPI

struct CharmsRequestFactoryTests {

    @Test
    func `It should create catalogue request with correct configuration`() {
        // When
        let request = CharmsRequestFactory.makeCharmsRequest()

        // Then
        #expect(
            request.path == "/charms",
            "It should use correct API path"
        )

        #expect(
            request.method == .get,
            "It should use GET method"
        )

        #expect(
            request.body == nil,
            "It should not have a request body"
        )
    }

    @Test
    func `It should create single charm request with correct configuration`() {
        // When
        let request = CharmsRequestFactory.makeCharmRequest(charm: "coffee")

        // Then
        #expect(
            request.path == "/charms/coffee",
            "It should use correct API path with charm"
        )

        #expect(
            request.method == .get,
            "It should use GET method"
        )

        #expect(
            request.body == nil,
            "It should not have a request body"
        )
    }

    @Test
    func `It should create received charms request with correct configuration`() {
        // When
        let request = CharmsRequestFactory.makeReceivedCharmsRequest(address: "alice")

        // Then
        #expect(
            request.path == "/address/alice/charms",
            "It should use correct API path with address"
        )

        #expect(
            request.method == .get,
            "It should use GET method"
        )

        #expect(
            request.body == nil,
            "It should not have a request body"
        )
    }

    @Test
    func `It should create sent charms request with correct configuration`() {
        // When
        let request = CharmsRequestFactory.makeSentCharmsRequest(address: "alice")

        // Then
        #expect(
            request.path == "/address/alice/charms/sent",
            "It should use correct API path with address"
        )

        #expect(
            request.method == .get,
            "It should use GET method"
        )

        #expect(
            request.body == nil,
            "It should not have a request body"
        )
    }

    @Test
    func `It should create give charm request with correct configuration`() throws {
        // When
        let request = CharmsRequestFactory.makeGiveCharmRequest(
            address: "alice",
            charm: "coffee",
            recipient: "bob",
            note: "Thanks!",
            isNotePrivate: true
        )

        // Then
        #expect(
            request.path == "/address/alice/charms",
            "It should use correct API path with address"
        )

        #expect(
            request.method == .post,
            "It should use POST method"
        )

        #expect(
            try encodedJSON(request.body)
                == #"{"charm":"coffee","note":"Thanks!","note_private":true,"to":"bob"}"#,
            "It should encode the body with API field names"
        )
    }

    @Test
    func `It should omit the note when giving a charm without one`() throws {
        // When
        let request = CharmsRequestFactory.makeGiveCharmRequest(
            address: "alice",
            charm: "coffee",
            recipient: "bob",
            note: nil,
            isNotePrivate: false
        )

        // Then
        #expect(
            try encodedJSON(request.body) == #"{"charm":"coffee","note_private":false,"to":"bob"}"#,
            "It should omit the note field when it is nil"
        )
    }

    @Test
    func `It should create settings request with correct configuration`() {
        // When
        let request = CharmsRequestFactory.makeSettingsRequest(address: "alice")

        // Then
        #expect(
            request.path == "/address/alice/charms/settings",
            "It should use correct API path with address"
        )

        #expect(
            request.method == .get,
            "It should use GET method"
        )

        #expect(
            request.body == nil,
            "It should not have a request body"
        )
    }

    @Test
    func `It should create settings update request with correct configuration`() {
        // When
        let request = CharmsRequestFactory.makeUpdateSettingsRequest(
            address: "alice",
            isPublic: true,
            showsSent: false
        )

        // Then
        #expect(
            request.path == "/address/alice/charms/settings",
            "It should use correct API path with address"
        )

        #expect(
            request.method == .patch,
            "It should use PATCH method"
        )
    }

    @Test(
        arguments: [
            (true, false, #"{"public":true,"show_sent":false}"#),
            (false, nil, #"{"public":false}"#),
            (nil, true, #"{"show_sent":true}"#),
            (nil, nil, "{}")
        ] as [(Bool?, Bool?, String)]
    )
    func `It should encode only the settings that are not nil`(
        isPublic: Bool?,
        showsSent: Bool?,
        expectedJSON: String
    ) throws {
        // When
        let request = CharmsRequestFactory.makeUpdateSettingsRequest(
            address: "alice",
            isPublic: isPublic,
            showsSent: showsSent
        )

        // Then
        #expect(
            try encodedJSON(request.body) == expectedJSON,
            "It should omit each setting that is nil"
        )
    }

    @Test
    func `It should create note update request with correct configuration`() throws {
        // When
        let request = CharmsRequestFactory.makeUpdateNoteRequest(
            address: "alice",
            id: 117,
            isHidden: true
        )

        // Then
        #expect(
            request.path == "/address/alice/charms/117",
            "It should use correct API path with address and charm identifier"
        )

        #expect(
            request.method == .patch,
            "It should use PATCH method"
        )

        #expect(
            try encodedJSON(request.body) == #"{"note_hidden":true}"#,
            "It should encode the body with API field names"
        )
    }

    @Test
    func `It should create note deletion request with correct configuration`() {
        // When
        let request = CharmsRequestFactory.makeDeleteNoteRequest(
            address: "alice",
            id: 98
        )

        // Then
        #expect(
            request.path == "/address/alice/charms/98/note",
            "It should use correct API path with address and charm identifier"
        )

        #expect(
            request.method == .delete,
            "It should use DELETE method"
        )

        #expect(
            request.body == nil,
            "It should not have a request body"
        )
    }

    // MARK: - Private

    private func encodedJSON(
        _ body: (some Encodable)?
    ) throws -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(#require(body))

        return try #require(String(bytes: data, encoding: .utf8))
    }
}
