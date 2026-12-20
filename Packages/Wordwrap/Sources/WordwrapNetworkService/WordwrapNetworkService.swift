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
import MicroClient
import OMGAPI

/// A protocol for network operations related to Wordwrap functionality.
///
/// This protocol defines the interface for managing Wordwrap entries on a remote server,
/// providing functionality to create, fetch, update, and delete short text entries.
/// Entries can be drafts or published, can optionally accept replies, and can be
/// cross-posted to Mastodon.
///
/// The protocol supports both streaming updates for real-time synchronization and individual
/// CRUD operations for entry management. It handles communication with the Wordwrap API and
/// provides data transformation from API responses to client-friendly models.
public protocol WordwrapNetworkServiceProtocol: AnyObject, Sendable {

    /// Provides a stream of entry collection updates.
    ///
    /// This method returns an AsyncStream that emits a `FetchedWordwrapEntries` value, pairing
    /// the fetched `WordwrapEntryResponse` objects with the address they were fetched for,
    /// whenever entry collections are fetched. This enables reactive UI updates and real-time
    /// synchronization between network operations and local storage.
    ///
    /// - Returns: An `AsyncStream<FetchedWordwrapEntries>` that emits entry collection updates.
    func entriesStream() -> AsyncStream<FetchedWordwrapEntries>

    /// Fetches all entries for a specific address and emits them through the stream.
    ///
    /// This method retrieves all entries associated with the given address from the
    /// remote server and emits the results through the entries stream. The fetched
    /// entries include both published entries and drafts owned by the address.
    ///
    /// - Parameter address: The address to fetch entries for.
    /// - Throws: Network errors, API errors, or decoding errors if the fetch operation fails.
    func fetchEntries(
        for address: String
    ) async throws

    /// Creates a new entry on the remote server.
    ///
    /// The server assigns the identifier of the new entry.
    ///
    /// - Parameters:
    ///   - address: The address where the entry should be created.
    ///   - text: The text content of the entry.
    ///   - published: Whether the entry is published (true) or saved as a draft (false).
    ///   - allowReplies: Whether other users can reply to the entry.
    ///   - mastodon: Whether the entry is cross-posted to Mastodon.
    /// - Throws: Network errors, validation errors, or API errors if the operation fails.
    func createEntry(
        address: String,
        text: String,
        published: Bool,
        allowReplies: Bool,
        mastodon: Bool
    ) async throws

    /// Updates an existing entry on the remote server.
    ///
    /// - Parameters:
    ///   - address: The address where the entry is located.
    ///   - entry: The identifier of the entry to update.
    ///   - text: The text content of the entry.
    ///   - published: Whether the entry is published (true) or saved as a draft (false).
    ///   - allowReplies: Whether other users can reply to the entry.
    ///   - mastodon: Whether the entry is cross-posted to Mastodon, or `nil` to leave it unchanged.
    /// - Throws: Network errors, validation errors, or API errors if the operation fails.
    func updateEntry(
        address: String,
        entry: String,
        text: String,
        published: Bool,
        allowReplies: Bool,
        mastodon: Bool?
    ) async throws

    /// Deletes an existing entry from the remote server.
    ///
    /// This method removes the entry with the specified identifier from the given address.
    /// Once deleted, the entry will no longer be accessible and cannot be recovered
    /// through the API.
    ///
    /// Note: This method only handles the remote deletion. Local storage cleanup
    /// should be handled separately by the calling code.
    ///
    /// - Parameters:
    ///   - address: The address where the entry is located.
    ///   - entry: The identifier of the entry to delete.
    /// - Throws: Network errors, authentication errors, or API errors if the deletion fails.
    func deleteEntry(
        address: String,
        entry: String
    ) async throws
}

actor WordwrapNetworkService: WordwrapNetworkServiceProtocol {

    // MARK: - Properties

    private let networkClient: NetworkClientProtocol
    private let entriesStreamContinuation: AsyncStream<FetchedWordwrapEntries>.Continuation
    private let entriesAsyncStream: AsyncStream<FetchedWordwrapEntries>

    // MARK: - Lifecycle

    init(
        networkClient: NetworkClientProtocol
    ) {
        self.networkClient = networkClient

        let (stream, continuation) = AsyncStream<FetchedWordwrapEntries>.makeStream()
        entriesAsyncStream = stream
        entriesStreamContinuation = continuation
    }

    // MARK: - Public

    nonisolated func entriesStream() -> AsyncStream<FetchedWordwrapEntries> {
        entriesAsyncStream
    }

    func fetchEntries(
        for address: String
    ) async throws {
        let entries = try await fetchEntries(
            address: address
        )

        entriesStreamContinuation.yield(
            FetchedWordwrapEntries(
                address: address,
                entries: entries
            )
        )
    }

    func createEntry(
        address: String,
        text: String,
        published: Bool,
        allowReplies: Bool,
        mastodon: Bool
    ) async throws {
        _ = try await networkClient.run(
            WordwrapRequestFactory.makeCreateEntryRequest(
                address: address,
                text: text,
                isPublished: published,
                allowsReplies: allowReplies,
                crossPostsToMastodon: mastodon
            )
        )
    }

    func updateEntry(
        address: String,
        entry: String,
        text: String,
        published: Bool,
        allowReplies: Bool,
        mastodon: Bool?
    ) async throws {
        _ = try await networkClient.run(
            WordwrapRequestFactory.makeUpdateEntryRequest(
                address: address,
                entry: entry,
                text: text,
                isPublished: published,
                allowsReplies: allowReplies,
                crossPostsToMastodon: mastodon
            )
        )
    }

    func deleteEntry(
        address: String,
        entry: String
    ) async throws {
        _ = try await networkClient.run(
            WordwrapRequestFactory.makeDeleteEntryRequest(
                address: address,
                entry: entry
            )
        )
    }

    // MARK: - Private

    private func fetchEntries(
        address: String
    ) async throws -> [WordwrapEntryResponse] {
        let request = WordwrapRequestFactory.makeEntriesRequest(
            address: address
        )

        let response = try await networkClient.run(
            request
        )

        return response.value.response.entries.map(WordwrapEntryResponse.init)
    }
}

// MARK: - Private

private extension WordwrapEntryResponse {

    /// Initializes the `WordwrapEntryResponse` model from the network response
    /// model, so that the client doesn't depend on network models.
    ///
    /// - Parameter entryResponse: The network model to be mapped.
    init(
        entryResponse: WordwrapEntriesResponse.Response.EntryResponse
    ) {
        entry = entryResponse.entry
        url = entryResponse.url
        text = entryResponse.text
        published = entryResponse.published
        allowReplies = entryResponse.allowReplies
        mastodonURL = entryResponse.mastodon
        created = Self.makeTimestamp(from: entryResponse.created)
        updated = Self.makeTimestamp(from: entryResponse.updated)
    }

    /// Converts an ISO 8601 date string (e.g., `2026-10-22T11:14:27-04:00`)
    /// into a Unix timestamp.
    ///
    /// - Parameter string: The ISO 8601 date string.
    /// - Returns: The Unix timestamp, or `0` if the string can't be parsed.
    static func makeTimestamp(
        from string: String
    ) -> Double {
        let date = try? Date(
            string,
            strategy: .iso8601
        )

        return date?.timeIntervalSince1970 ?? 0
    }
}
