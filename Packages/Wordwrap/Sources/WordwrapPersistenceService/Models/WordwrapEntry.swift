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
import SwiftData

/// A SwiftData model representing a Wordwrap entry stored in the local database.
///
/// This model is the persistent representation of Wordwrap entries in the app's local storage.
/// It's designed to maintain a complete collection of user's entries for offline access
/// and management. Each entry represents a short text with its publication settings
/// and metadata about when it was created and last updated.
///
/// The model uses SwiftData's `@Model` macro for automatic persistence capabilities and
/// includes unique constraints on the combination of address and entry identifier to prevent
/// duplicate entries within a user's collection. All properties are publicly readable but
/// privately settable to maintain data integrity.
///
/// Usage example:
/// ```swift
/// let descriptor = FetchDescriptor<WordwrapEntry>.makeDefault()
/// let entries = try modelContext.fetch(descriptor)
/// ```
@Model
public final class WordwrapEntry {

    // MARK: - Properties

    /// The unique identifier of the entry.
    ///
    /// This is assigned by the server when the entry is created
    /// (e.g., `2026-11-26_093015`). It's unique within the address
    /// scope and is used for referencing, updating, and deleting the entry
    /// in both UI components and database operations.
    public private(set) var entry: String

    /// The public URL of the entry.
    public private(set) var url: String

    /// The text content of the entry.
    ///
    /// The text is stored locally to enable offline access to entry data.
    public private(set) var text: String

    /// The timestamp when the entry was created.
    ///
    /// It's stored as a Double for efficient date calculations and sorting operations.
    public private(set) var created: Double

    /// The timestamp when the entry was last updated.
    @Attribute(originalName: "updated")
    public private(set) var updatedAt: Double

    /// The address associated with the entry.
    ///
    /// This identifies which user address the entry belongs to, enabling support
    /// for multiple addresses within the same app instance. It serves as part
    /// of the composite unique key along with the entry identifier.
    public private(set) var address: String

    /// The publication status of the entry.
    ///
    /// This boolean indicates whether the entry is published (true)
    /// or still a draft (false). Drafts are only accessible to the owner.
    public private(set) var published: Bool

    /// Whether other users can reply to the entry.
    public private(set) var allowReplies: Bool

    /// The URL of the Mastodon post the entry was cross-posted to, if any.
    public private(set) var mastodonURL: String?

    // MARK: - Unique constraints

    // Ensures each entry has a unique combination of address and identifier.
    //
    // This constraint prevents duplicate entries from being stored. The
    // combination of address and entry identifier uniquely identifies each
    // entry in the database, supporting multi-address entry management.
    #Unique<WordwrapEntry>([\.address, \.entry])

    // MARK: - Lifecycle

    /// Initializes a new entry with all required data.
    ///
    /// This initializer is typically used by the persistence service when
    /// converting from `StorableWordwrapEntry` objects during data synchronization.
    ///
    /// - Parameters:
    ///   - entry: The unique identifier of the entry.
    ///   - url: The public URL of the entry.
    ///   - text: The text content of the entry.
    ///   - created: The creation timestamp as Unix time.
    ///   - updatedAt: The last update timestamp as Unix time.
    ///   - address: The user address associated with the entry.
    ///   - published: Whether the entry is published (true) or a draft (false).
    ///   - allowReplies: Whether other users can reply to the entry.
    ///   - mastodonURL: The URL of the Mastodon post the entry was cross-posted to, if any.
    public init(
        entry: String,
        url: String,
        text: String,
        created: Double,
        updatedAt: Double,
        address: String,
        published: Bool,
        allowReplies: Bool,
        mastodonURL: String?
    ) {
        self.entry = entry
        self.url = url
        self.text = text
        self.created = created
        self.updatedAt = updatedAt
        self.address = address
        self.published = published
        self.allowReplies = allowReplies
        self.mastodonURL = mastodonURL
    }
}
