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

/// A charm one address gave to another, fetched from the network.
public struct GivenCharmResponse: Identifiable, Equatable, Sendable {

    /// The identifier of the gift, not of the charm.
    public let id: Int

    /// The catalogue identifier of the charm that was given.
    public let charmID: String

    public let name: String

    /// The address that gave the charm, or `nil` when the server withholds it.
    public let sender: String?

    /// The address that received the charm, or `nil` when the server withholds it.
    public let recipient: String?

    public let isSenderFormerMember: Bool
    public let isRecipientFormerMember: Bool

    /// The Unix timestamp of when the charm was given.
    public let given: Double

    public let note: String?

    /// Whether the sender prevented the note from ever being public.
    public let isNotePrivate: Bool

    /// Whether the recipient hid the note.
    public let isNoteHidden: Bool
}
