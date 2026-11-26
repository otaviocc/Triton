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

import MicroClient

/// A factory for creating Wordwrap-related API requests.
///
/// `WordwrapRequestFactory` provides static methods for creating pre-configured
/// network requests to interact with the OMG.LOL Wordwrap feature. Wordwrap
/// allows users to publish short text entries, each available at its own
/// URL under `wordwrap.lol`.
///
/// Entries can be saved as drafts or published, can optionally accept
/// replies, and can be cross-posted to Mastodon.
///
/// ## Usage Example
/// ```swift
/// // Get all entries for a user
/// let entriesRequest = WordwrapRequestFactory.makeEntriesRequest(address: "alice")
/// let entries = try await networkClient.run(entriesRequest)
///
/// // Create a new entry
/// let createRequest = WordwrapRequestFactory.makeCreateEntryRequest(
///     address: "alice",
///     text: "Hello from Wordwrap!",
///     isPublished: true,
///     allowsReplies: false,
///     crossPostsToMastodon: false
/// )
/// try await networkClient.run(createRequest)
///
/// // Delete an entry
/// let deleteRequest = WordwrapRequestFactory.makeDeleteEntryRequest(
///     address: "alice",
///     entry: "2026-11-26_093015"
/// )
/// try await networkClient.run(deleteRequest)
/// ```
///
/// ## Content Management
/// Entries are identified by a timestamp-based identifier assigned by the
/// server when the entry is created (e.g., `2026-11-26_093015`).
public enum WordwrapRequestFactory {

    /// Creates a request to retrieve all Wordwrap entries for a specific user.
    ///
    /// This method builds a GET request to fetch the list of entries created
    /// by the specified user. Unauthenticated requests return published
    /// entries only; authenticated requests also include drafts.
    ///
    /// - Parameter address: The user address (username) whose entries to retrieve
    /// - Returns: A configured network request for retrieving all user entries
    public static func makeEntriesRequest(
        address: String
    ) -> NetworkRequest<VoidRequest, WordwrapEntriesResponse> {
        .init(
            path: "/address/\(address)/wordwrap/entries",
            method: .get
        )
    }

    /// Creates a request to create a new Wordwrap entry.
    ///
    /// This method builds a POST request to create a new entry. The server
    /// assigns the entry identifier, and the entry becomes accessible at a
    /// URL based on the user's address and that identifier.
    ///
    /// The `isPublished` parameter controls whether the entry is published
    /// immediately or saved as a draft.
    ///
    /// This request requires authentication as it creates content on behalf
    /// of the authenticated user.
    ///
    /// - Parameters:
    ///   - address: The user address (username) to create the entry for
    ///   - text: The text content of the entry
    ///   - isPublished: Whether the entry is published or saved as a draft
    ///   - allowsReplies: Whether other users can reply to the entry
    ///   - crossPostsToMastodon: Whether the entry is cross-posted to Mastodon
    /// - Returns: A configured network request for creating an entry
    public static func makeCreateEntryRequest(
        address: String,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool
    ) -> NetworkRequest<CreateWordwrapEntryRequest, CreateOrUpdateWordwrapEntryResponse> {
        let payload = CreateWordwrapEntryRequest(
            text: text,
            published: isPublished,
            allowReplies: allowsReplies,
            mastodon: crossPostsToMastodon
        )

        return .init(
            path: "/address/\(address)/wordwrap/entries",
            method: .post,
            body: payload
        )
    }

    /// Creates a request to update an existing Wordwrap entry.
    ///
    /// This method builds a PATCH request to update the entry with the given
    /// identifier. The `crossPostsToMastodon` parameter is optional: when
    /// `nil` it's omitted from the request and the entry's Mastodon state
    /// is left untouched.
    ///
    /// This request requires authentication as it modifies content on behalf
    /// of the authenticated user.
    ///
    /// - Parameters:
    ///   - address: The user address (username) who owns the entry
    ///   - entry: The identifier of the entry to update
    ///   - text: The text content of the entry
    ///   - isPublished: Whether the entry is published or saved as a draft
    ///   - allowsReplies: Whether other users can reply to the entry
    ///   - crossPostsToMastodon: Whether the entry is cross-posted to Mastodon, or `nil` to leave it unchanged
    /// - Returns: A configured network request for updating an entry
    public static func makeUpdateEntryRequest(
        address: String,
        entry: String,
        text: String,
        isPublished: Bool,
        allowsReplies: Bool,
        crossPostsToMastodon: Bool?
    ) -> NetworkRequest<UpdateWordwrapEntryRequest, CreateOrUpdateWordwrapEntryResponse> {
        let payload = UpdateWordwrapEntryRequest(
            text: text,
            published: isPublished,
            allowReplies: allowsReplies,
            mastodon: crossPostsToMastodon
        )

        return .init(
            path: "/address/\(address)/wordwrap/entries/\(entry)",
            method: .patch,
            body: payload
        )
    }

    /// Creates a request to delete a specific Wordwrap entry.
    ///
    /// This method builds a DELETE request to remove an entry. Once deleted,
    /// the entry URL will no longer be accessible, and any linked Mastodon
    /// post is deleted too.
    ///
    /// This request requires authentication as it modifies the user's content.
    /// The operation is irreversible.
    ///
    /// - Parameters:
    ///   - address: The user address (username) who owns the entry
    ///   - entry: The identifier of the entry to delete
    /// - Returns: A configured network request for deleting the specified entry
    public static func makeDeleteEntryRequest(
        address: String,
        entry: String
    ) -> NetworkRequest<VoidRequest, VoidResponse> {
        .init(
            path: "/address/\(address)/wordwrap/entries/\(entry)",
            method: .delete
        )
    }
}
