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

struct WordwrapRequestFactoryTests {

    @Test
    func `It should create entries request with correct configuration`() {
        // Given
        let address = "alice"

        // When
        let request = WordwrapRequestFactory.makeEntriesRequest(address: address)

        // Then
        #expect(
            request.path == "/address/alice/wordwrap/entries",
            "It should use correct API path with address"
        )

        #expect(
            request.method == .get,
            "It should use GET method"
        )
    }

    @Test
    func `It should create entry creation request with correct configuration`() {
        // Given
        let address = "bob"
        let text = "Hello from Wordwrap!"

        // When
        let request = WordwrapRequestFactory.makeCreateEntryRequest(
            address: address,
            text: text,
            isPublished: true,
            allowsReplies: false,
            crossPostsToMastodon: true
        )

        // Then
        #expect(
            request.path == "/address/bob/wordwrap/entries",
            "It should use correct API path with address"
        )

        #expect(
            request.method == .post,
            "It should use POST method"
        )

        #expect(
            request.body?.text == text,
            "It should include text in request body"
        )

        #expect(
            request.body?.published == true,
            "It should include published flag in request body"
        )

        #expect(
            request.body?.allowReplies == false,
            "It should include allow replies flag in request body"
        )

        #expect(
            request.body?.mastodon == true,
            "It should include mastodon flag in request body"
        )
    }

    @Test
    func `It should create entry update request with correct configuration`() {
        // Given
        let address = "charlie"
        let entry = "2026-11-26_093015"
        let text = "Hello again from Wordwrap!"

        // When
        let request = WordwrapRequestFactory.makeUpdateEntryRequest(
            address: address,
            entry: entry,
            text: text,
            isPublished: false,
            allowsReplies: true,
            crossPostsToMastodon: nil
        )

        // Then
        #expect(
            request.path == "/address/charlie/wordwrap/entries/2026-11-26_093015",
            "It should use correct API path with address and entry identifier"
        )

        #expect(
            request.method == .patch,
            "It should use PATCH method"
        )

        #expect(
            request.body?.text == text,
            "It should include text in request body"
        )

        #expect(
            request.body?.published == false,
            "It should include published flag in request body"
        )

        #expect(
            request.body?.allowReplies == true,
            "It should include allow replies flag in request body"
        )

        #expect(
            request.body?.mastodon == nil,
            "It should not include mastodon flag in request body"
        )
    }

    @Test
    func `It should encode entry requests using the API field names`() throws {
        // Given
        let createRequest = WordwrapRequestFactory.makeCreateEntryRequest(
            address: "alice",
            text: "Hello",
            isPublished: true,
            allowsReplies: true,
            crossPostsToMastodon: false
        )

        let updateRequest = WordwrapRequestFactory.makeUpdateEntryRequest(
            address: "alice",
            entry: "2026-11-26_093015",
            text: "Hello",
            isPublished: true,
            allowsReplies: true,
            crossPostsToMastodon: nil
        )

        // When
        let createJSON = try JSONSerialization.jsonObject(
            with: JSONEncoder().encode(createRequest.body)
        ) as? [String: Any]

        let updateJSON = try JSONSerialization.jsonObject(
            with: JSONEncoder().encode(updateRequest.body)
        ) as? [String: Any]

        // Then
        #expect(
            createJSON?.keys.sorted() == ["allow_replies", "mastodon", "published", "text"],
            "It should encode the create body with API field names"
        )

        #expect(
            updateJSON?.keys.sorted() == ["allow_replies", "published", "text"],
            "It should omit the mastodon field when it is nil"
        )
    }

    @Test
    func `It should create entry deletion request with correct configuration`() {
        // Given
        let address = "dave"
        let entry = "2026-11-26_093015"

        // When
        let request = WordwrapRequestFactory.makeDeleteEntryRequest(
            address: address,
            entry: entry
        )

        // Then
        #expect(
            request.path == "/address/dave/wordwrap/entries/2026-11-26_093015",
            "It should use correct API path with address and entry identifier"
        )

        #expect(
            request.method == .delete,
            "It should use DELETE method"
        )
    }

    @Test
    func `It should decode entries response`() throws {
        // Given
        let json = """
        {
            "request": {"status_code": 200, "success": true},
            "response": {
                "message": "Here are the published entries for adam.",
                "entries": [
                    {
                        "address": "adam", "entry": "2026-10-22_111427",
                        "url": "https://wordwrap.lol/adam/2026-10-22_111427",
                        "published": true, "timezone": "America/Kentucky/Louisville",
                        "created": "2026-10-22T11:14:27-04:00", "updated": "2026-10-22T11:14:27-04:00",
                        "text": "Testing replies on Wordwrap!", "font": "", "allow_replies": true,
                        "reply_to": {"address": "adam", "entry": "2026-10-22_110925", "url": "https://wordwrap.lol"},
                        "mastodon": null
                    },
                    {
                        "address": "adam", "entry": "2026-10-20_200251",
                        "url": "https://wordwrap.lol/adam/2026-10-20_200251",
                        "published": true, "timezone": "America/Kentucky/Louisville",
                        "created": "2026-10-20T20:02:51-04:00", "updated": "2026-10-20T20:02:51-04:00",
                        "text": "Testing cross-posting.", "font": "", "allow_replies": false,
                        "reply_to": null,
                        "mastodon": "https://social.lol/@neatnik/117475965111718771"
                    }
                ]
            }
        }
        """

        // When
        let response = try JSONDecoder().decode(
            WordwrapEntriesResponse.self,
            from: Data(json.utf8)
        )

        // Then
        let entries = response.response.entries

        #expect(
            entries.count == 2,
            "It should decode all entries"
        )

        #expect(
            entries.first?.allowReplies == true,
            "It should decode the allow replies flag"
        )

        #expect(
            entries.first?.mastodon == nil,
            "It should decode a missing Mastodon URL as nil"
        )

        #expect(
            entries.last?.mastodon == "https://social.lol/@neatnik/117475965111718771",
            "It should decode the Mastodon URL"
        )
    }
}
