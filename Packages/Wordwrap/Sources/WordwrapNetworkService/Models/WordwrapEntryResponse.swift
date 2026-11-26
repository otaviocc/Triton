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

import Foundation

/// A response model representing a Wordwrap entry fetched from the network.
///
/// This model serves as the data transfer object between the network layer and client code
/// for Wordwrap operations. It represents a short text entry stored on the remote server,
/// containing both the text and metadata about the entry.
///
/// Each entry is identified by a server-assigned, timestamp-based identifier which is
/// unique within the user's address scope. Entries can be drafts or published, can
/// optionally accept replies, and can be cross-posted to Mastodon.
///
/// The model conforms to `Identifiable` for use in SwiftUI lists and collections,
/// `Equatable` for value comparison, and `Sendable` for safe concurrent usage.
public struct WordwrapEntryResponse: Identifiable, Equatable, Sendable {

    /// The unique identifier of the entry.
    ///
    /// This is assigned by the server when the entry is created
    /// (e.g., `2026-11-26_093015`) and is used for referencing,
    /// updating, and deleting the entry.
    public let entry: String

    /// The public URL of the entry.
    public let url: String

    /// The text content of the entry.
    public let text: String

    /// The publication status of the entry.
    ///
    /// This boolean indicates whether the entry is published (true)
    /// or still a draft (false).
    public let published: Bool

    /// Whether other users can reply to the entry.
    public let allowReplies: Bool

    /// The URL of the Mastodon post the entry was cross-posted to, if any.
    public let mastodonURL: String?

    /// The timestamp when the entry was created as a Unix timestamp.
    public let created: Double

    /// The timestamp when the entry was last updated as a Unix timestamp.
    public let updated: Double

    /// The unique identifier for SwiftUI list operations.
    ///
    /// This computed property uses the entry identifier, since entry
    /// identifiers are guaranteed to be unique within a user's address.
    public var id: String {
        entry
    }
}
