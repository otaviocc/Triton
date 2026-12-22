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

struct CharmsResponseTests {

    @Test
    func `It should decode catalogue response`() throws {
        // Given
        let json = """
        {
            "request": {"status_code": 200, "success": true},
            "response": {
                "message": "Here are all 1 charms in the Charmodex.",
                "charms": [
                    {
                        "id": "coffee", "name": "The Coffee Charm", "description": "For roasters.",
                        "category": "making-doing", "category_name": "Making & Doing",
                        "giveable": true, "automatic": false, "times_given": 21,
                        "url": "https://charms.lol/charmodex#coffee"
                    }
                ]
            }
        }
        """

        // When
        let response = try JSONDecoder().decode(
            CharmsResponse.self,
            from: Data(json.utf8)
        )

        // Then
        let charm = try #require(response.response.charms.first)

        #expect(
            charm.id == "coffee",
            "It should decode the charm identifier"
        )

        #expect(
            charm.categoryName == "Making & Doing",
            "It should decode the category name"
        )

        #expect(
            charm.giveable,
            "It should decode the giveable flag"
        )

        #expect(
            !charm.automatic,
            "It should decode the automatic flag"
        )

        #expect(
            charm.timesGiven == 21,
            "It should decode the times given"
        )

        #expect(
            charm.url.absoluteString == "https://charms.lol/charmodex#coffee",
            "It should decode the URL"
        )
    }

    @Test
    func `It should decode single charm response`() throws {
        // Given
        let json = """
        {
            "request": {"status_code": 200, "success": true},
            "response": {
                "message": "Here is The Coffee Charm.",
                "charm": {
                    "id": "coffee", "name": "The Coffee Charm", "description": "For roasters.",
                    "category": "making-doing", "category_name": "Making & Doing",
                    "giveable": true, "automatic": false, "times_given": 21,
                    "url": "https://charms.lol/charmodex#coffee", "svg": "<svg></svg>"
                }
            }
        }
        """

        // When
        let response = try JSONDecoder().decode(
            SingleCharmResponse.self,
            from: Data(json.utf8)
        )

        // Then
        #expect(
            response.response.charm.id == "coffee",
            "It should decode the charm identifier"
        )

        #expect(
            response.response.charm.svg == "<svg></svg>",
            "It should decode the artwork"
        )
    }

    @Test
    func `It should decode charm case response with every field`() throws {
        // Given
        let json = """
        {
            "request": {"status_code": 200, "success": true},
            "response": {
                "public": true,
                "charms": [
                    {
                        "id": 117, "charm": "coffee", "name": "The Coffee Charm",
                        "from": "bob", "to": "alice",
                        "from_former_member": true, "to_former_member": true,
                        "given": "2026-12-06T15:04:05+00:00", "timestamp": 1796569445,
                        "note": "Thanks!", "note_private": true, "note_hidden": true
                    }
                ]
            }
        }
        """

        // When
        let response = try JSONDecoder().decode(
            CharmCaseResponse.self,
            from: Data(json.utf8)
        )

        // Then
        let charm = try #require(response.response.charms.first)

        #expect(
            response.response.isPublic,
            "It should decode the public flag"
        )

        #expect(
            charm.id == 117,
            "It should decode the identifier"
        )

        #expect(
            charm.sender == "bob" && charm.recipient == "alice",
            "It should decode the sender and the recipient"
        )

        #expect(
            charm.given == "2026-12-06T15:04:05+00:00" && charm.timestamp == 1_796_569_445,
            "It should decode the given date and the timestamp"
        )

        #expect(
            charm.note == "Thanks!",
            "It should decode the note"
        )

        #expect(
            charm.fromFormerMember && charm.toFormerMember,
            "It should decode the former member flags"
        )

        #expect(
            charm.notePrivate && charm.noteHidden,
            "It should decode the note flags"
        )
    }

    @Test
    func `It should decode charm case response with null values and missing flags`() throws {
        // Given
        let json = """
        {
            "request": {"status_code": 200, "success": true},
            "response": {
                "public": false,
                "charms": [
                    {
                        "id": 98, "charm": "bug-hunter", "name": "The Bug Hunter Charm",
                        "from": null, "to": null,
                        "given": "2026-11-02T18:30:00+00:00", "timestamp": 1793644200,
                        "note": null
                    }
                ]
            }
        }
        """

        // When
        let response = try JSONDecoder().decode(
            CharmCaseResponse.self,
            from: Data(json.utf8)
        )

        // Then
        let charm = try #require(response.response.charms.first)

        #expect(
            charm.sender == nil,
            "It should decode a null sender as nil"
        )

        #expect(
            charm.recipient == nil,
            "It should decode a null recipient as nil"
        )

        #expect(
            charm.note == nil,
            "It should decode a null note as nil"
        )

        #expect(
            !charm.fromFormerMember && !charm.toFormerMember,
            "It should default missing former member flags to false"
        )

        #expect(
            !charm.notePrivate && !charm.noteHidden,
            "It should default missing note flags to false"
        )
    }

    @Test
    func `It should decode settings response`() throws {
        // Given
        let json = """
        {
            "request": {"status_code": 200, "success": true},
            "response": {
                "message": "Your Charm Case settings are saved.",
                "settings": {"public": true, "show_sent": false}
            }
        }
        """

        // When
        let response = try JSONDecoder().decode(
            CharmSettingsResponse.self,
            from: Data(json.utf8)
        )

        // Then
        #expect(
            response.response.settings.isPublic,
            "It should decode the public flag"
        )

        #expect(
            !response.response.settings.showSent,
            "It should decode the show sent flag"
        )
    }

    @Test
    func `It should decode message response`() throws {
        // Given
        let json = """
        {
            "request": {"status_code": 200, "success": true},
            "response": {
                "message": "The note is deleted.",
                "charm": {"id": 98, "charm": "bug-hunter", "note": null}
            }
        }
        """

        // When
        let response = try JSONDecoder().decode(
            CharmMessageResponse.self,
            from: Data(json.utf8)
        )

        // Then
        #expect(
            response.response.message == "The note is deleted.",
            "It should decode the message"
        )
    }
}
