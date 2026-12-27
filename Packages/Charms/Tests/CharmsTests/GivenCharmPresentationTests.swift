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

import CharmsPersistenceService
import Route
import Testing
@testable import Charms

@MainActor
struct GivenCharmPresentationTests {

    // MARK: - Tests

    @Test
    func `It should describe who gave a received charm`() {
        #expect(
            GivenCharm.make().personDescription == "from @bob",
            "It should name the sender"
        )
        #expect(
            GivenCharm.make(sender: nil, isSenderFormerMember: true).personDescription == "from a former member",
            "It should not need the address of a former member"
        )
        #expect(
            GivenCharm.make(sender: nil, isRecipientFormerMember: true).personDescription == nil,
            "It should omit a sender that the server withholds"
        )
    }

    @Test
    func `It should describe who received a sent charm`() {
        #expect(
            GivenCharm.make(direction: .sent).personDescription == "to @carol",
            "It should name the recipient"
        )
        #expect(
            GivenCharm.make(direction: .sent, recipient: nil, isRecipientFormerMember: true)
                .personDescription == "to a former member",
            "It should not need the address of a former member"
        )
        #expect(
            GivenCharm.make(direction: .sent, recipient: nil, isSenderFormerMember: true).personDescription == nil,
            "It should omit a recipient that the server withholds"
        )
    }

    @Test(arguments: [nil, ""] as [String?])
    func `It should show nothing about a missing note`(
        note: String?
    ) {
        // Given
        let charm = GivenCharm.make(note: note, isNotePrivate: true, isNoteHidden: true)

        // Then
        #expect(
            charm.visibleNote == nil,
            "It should treat an empty note as missing"
        )
        #expect(
            !charm.showsPrivateNoteIndicator && !charm.showsHiddenNoteIndicator,
            "It should not show note indicators without a note"
        )
        #expect(
            !charm.canToggleNoteVisibility && !charm.canDeleteNote,
            "It should not offer note actions without a note"
        )
    }

    @Test(arguments: [true, false], [true, false])
    func `It should show the state of the note`(
        isNotePrivate: Bool,
        isNoteHidden: Bool
    ) {
        // Given
        let charm = GivenCharm.make(note: "Thanks!", isNotePrivate: isNotePrivate, isNoteHidden: isNoteHidden)

        // Then
        #expect(
            charm.showsPrivateNoteIndicator == isNotePrivate,
            "It should mark a private note"
        )
        #expect(
            charm.showsHiddenNoteIndicator == isNoteHidden,
            "It should mark a hidden note"
        )
    }

    @Test
    func `It should offer note actions only for received notes`() {
        // Given
        let received = GivenCharm.make(note: "Thanks!")
        let receivedPrivately = GivenCharm.make(note: "Thanks!", isNotePrivate: true)
        let sent = GivenCharm.make(direction: .sent, note: "Thanks!")

        // Then
        #expect(
            received.canToggleNoteVisibility && received.canDeleteNote,
            "It should offer every note action for a received note"
        )
        #expect(
            !receivedPrivately.canToggleNoteVisibility && receivedPrivately.canDeleteNote,
            "It should only delete a private note"
        )
        #expect(
            !sent.canToggleNoteVisibility && !sent.canDeleteNote,
            "It should not change the note of a sent charm"
        )
    }

    @Test
    func `It should offer to give one back only to a known sender`() {
        #expect(
            GivenCharm.make().giveBackRoute == GiveCharm(recipient: "bob"),
            "It should give to the sender and leave the charm open"
        )
        #expect(
            GivenCharm.make(sender: nil).giveBackRoute == nil,
            "It should not offer it when the server withholds the sender"
        )
        #expect(
            GivenCharm.make(isSenderFormerMember: true).giveBackRoute == nil,
            "It should not offer it when the sender left omg.lol"
        )
        #expect(
            GivenCharm.make(direction: .sent).giveBackRoute == nil,
            "It should not offer it for a sent charm"
        )
    }

    @Test(arguments: [
        ("The Coffee Charm", "https://charms.lol/charmodex?q=coffee"),
        ("The Night Owl Charm", "https://charms.lol/charmodex?q=night%20owl"),
        ("The Brass & Woodwind Charm", "https://charms.lol/charmodex?q=brass%20%26%20woodwind"),
        ("The Caught 'em All Charm", "https://charms.lol/charmodex?q=caught%20'em%20all"),
        ("Early Bird", "https://charms.lol/charmodex?q=early%20bird")
    ])
    func `It should link to the Charmodex filtered by name`(
        name: String,
        expectedURL: String
    ) {
        // Given
        let charm = GivenCharm.make(name: name)

        // Then
        #expect(
            charm.charmodexURL.absoluteString == expectedURL,
            "It should search for the name without The and Charm"
        )
    }

    @Test
    func `It should share the charm without its note`() {
        #expect(
            GivenCharm.make(note: "Thanks!").statuslogMessage
                == "Check out this: [The Coffee Charm](https://charms.lol/charmodex?q=coffee)",
            "It should link to the Charmodex and leave the note out"
        )
    }
}

// swiftlint:enable identifier_name
