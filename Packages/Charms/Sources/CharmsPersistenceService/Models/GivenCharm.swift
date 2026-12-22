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

import SwiftData

/// A charm an address received or gave, stored in the local database.
@Model
public final class GivenCharm {

    // MARK: - Properties

    /// The address whose Charm Case the row belongs to.
    public private(set) var address: String

    /// The raw value of the `CharmDirection`, kept as a `String` so that predicates can compare it.
    public private(set) var direction: String

    /// The identifier of the gift, not of the charm.
    public private(set) var giftID: Int

    /// The catalogue identifier of the charm that was given.
    public private(set) var charmID: String

    public private(set) var name: String

    /// The address that gave the charm, or `nil` when the server withholds it.
    public private(set) var sender: String?

    /// The address that received the charm, or `nil` when the server withholds it.
    public private(set) var recipient: String?

    public private(set) var isSenderFormerMember: Bool
    public private(set) var isRecipientFormerMember: Bool

    /// The Unix timestamp of when the charm was given.
    public private(set) var given: Double

    public private(set) var note: String?

    /// Whether the sender prevented the note from ever being public.
    public private(set) var isNotePrivate: Bool

    /// Whether the recipient hid the note.
    public private(set) var isNoteHidden: Bool

    // MARK: - Unique constraints

    #Unique<GivenCharm>([\.address, \.direction, \.giftID])

    // MARK: - Lifecycle

    public init(
        address: String,
        direction: CharmDirection,
        giftID: Int,
        charmID: String,
        name: String,
        sender: String?,
        recipient: String?,
        isSenderFormerMember: Bool,
        isRecipientFormerMember: Bool,
        given: Double,
        note: String?,
        isNotePrivate: Bool,
        isNoteHidden: Bool
    ) {
        self.address = address
        self.direction = direction.rawValue
        self.giftID = giftID
        self.charmID = charmID
        self.name = name
        self.sender = sender
        self.recipient = recipient
        self.isSenderFormerMember = isSenderFormerMember
        self.isRecipientFormerMember = isRecipientFormerMember
        self.given = given
        self.note = note
        self.isNotePrivate = isNotePrivate
        self.isNoteHidden = isNoteHidden
    }
}
