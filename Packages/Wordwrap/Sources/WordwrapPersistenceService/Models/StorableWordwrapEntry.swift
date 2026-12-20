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

/// A data transfer object for Wordwrap entries intended for persistence operations.
///
/// This model serves as an intermediate representation between network responses
/// and SwiftData models for Wordwrap data. It's designed to be easily convertible
/// from `WordwrapEntryResponse` objects and into `WordwrapEntry` SwiftData models.
///
/// The model contains all essential entry data needed for local storage, including
/// the text, metadata, and publication settings. It's used by the persistence
/// service to create or update database records that maintain the user's entry
/// collection for offline access and management.
///
/// The model conforms to `Sendable` for safe usage across different concurrency contexts.
public struct StorableWordwrapEntry: Sendable {

    // MARK: - Properties

    /// The unique identifier of the entry.
    ///
    /// This is assigned by the server and is unique within the user's
    /// address. It's used for referencing the entry in database operations
    /// and UI components.
    let entry: String

    /// The public URL of the entry.
    let url: String

    /// The text content of the entry.
    let text: String

    /// The creation timestamp as a Unix timestamp.
    let created: Double

    /// The last update timestamp as a Unix timestamp.
    let updatedAt: Double

    /// The address associated with the entry.
    ///
    /// This identifies which user address the entry belongs to, enabling proper
    /// data organization and multi-address support in local storage. Combined
    /// with the entry identifier, it forms a unique identifier for entry storage.
    let address: String

    /// The publication status of the entry.
    ///
    /// This boolean indicates whether the entry is published (true)
    /// or still a draft (false).
    let published: Bool

    /// Whether other users can reply to the entry.
    let allowReplies: Bool

    /// The URL of the Mastodon post the entry was cross-posted to, if any.
    let mastodonURL: String?

    // MARK: - Lifecycle

    /// Initializes a new storable entry with all required data.
    ///
    /// This initializer is typically used when converting from network response
    /// models during the data synchronization process, or when creating entry
    /// objects programmatically for testing purposes.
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
