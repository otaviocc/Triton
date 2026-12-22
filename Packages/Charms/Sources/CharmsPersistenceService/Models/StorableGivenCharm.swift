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

/// The values of a received or sent charm to store; the address and direction are given when storing the list.
public struct StorableGivenCharm: Sendable {

    // MARK: - Properties

    let giftID: Int
    let charmID: String
    let name: String
    let sender: String?
    let recipient: String?
    let isSenderFormerMember: Bool
    let isRecipientFormerMember: Bool
    let given: Double
    let note: String?
    let isNotePrivate: Bool
    let isNoteHidden: Bool

    // MARK: - Lifecycle

    public init(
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
