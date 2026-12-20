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

/// A protocol for network operations related to Permanent URL (PURL) management.
///
/// This protocol defines the interface for managing PURLs on a remote server, providing
/// functionality to create, fetch, and delete permanent URLs. PURLs are short, memorable
/// URLs that redirect to longer target URLs, providing a stable way to share and manage
/// web links that may change over time.
///
/// The protocol supports both streaming updates for real-time synchronization and individual
/// operations for PURL management. It handles communication with the PURL API and provides
/// data transformation from API responses to client-friendly models.
public protocol PURLsNetworkServiceProtocol: AnyObject, Sendable {

    /// Provides a stream of PURL collection updates.
    ///
    /// This method returns an AsyncStream that emits a `FetchedPURLs` value, pairing the
    /// fetched `PURLResponse` objects with the address they were fetched for, whenever PURL
    /// collections are fetched or modified. This enables reactive UI updates and real-time
    /// synchronization between network operations and local storage.
    ///
    /// The stream emits updates when PURLs are fetched or when new PURLs are created,
    /// ensuring that observers receive the most current PURL collection state.
    ///
    /// - Returns: An `AsyncStream<FetchedPURLs>` that emits PURL collection updates.
    func purlsStream() -> AsyncStream<FetchedPURLs>

    /// Fetches all PURLs for a specific address and emits them through the stream.
    ///
    /// This method retrieves all PURLs associated with the given address from the
    /// remote server and emits the results through the PURLs stream. The fetched
    /// PURLs represent all permanent URLs currently configured for the address.
    ///
    /// - Parameter address: The address to fetch PURLs for.
    /// - Throws: Network errors, API errors, or decoding errors if the fetch operation fails.
    func fetchPURLs(
        for address: String
    ) async throws

    /// Creates a new PURL and refreshes the collection.
    ///
    /// This method creates a new permanent URL on the remote server with the specified
    /// name and target URL. After successful creation, it fetches and emits the updated
    /// PURL collection through the stream. The refetch is best-effort: if it fails, the
    /// method still succeeds, emits nothing, and the collection catches up on the next fetch.
    ///
    /// The PURL name must be unique within the address and will be used as the
    /// permanent identifier for the redirect.
    ///
    /// - Parameters:
    ///   - address: The address where the PURL should be created.
    ///   - name: The unique name/identifier for the PURL.
    ///   - url: The target URL that the PURL should redirect to.
    /// - Throws: Network errors, validation errors, or API errors if the creation request fails.
    func addPURL(
        address: String,
        name: String,
        url: String
    ) async throws

    /// Deletes an existing PURL from the remote server.
    ///
    /// This method removes a PURL with the specified name from the given address.
    /// Once deleted, the permanent URL will no longer redirect to its target URL
    /// and will become unavailable.
    ///
    /// Note: This method only handles the remote deletion. Local storage cleanup
    /// should be handled separately by the calling code.
    ///
    /// - Parameters:
    ///   - address: The address where the PURL is located.
    ///   - name: The name/identifier of the PURL to delete.
    /// - Throws: Network errors, authentication errors, or API errors if the deletion fails.
    func deletePURL(
        address: String,
        name: String
    ) async throws
}

actor PURLsNetworkService: PURLsNetworkServiceProtocol {

    // MARK: - Properties

    private let networkClient: NetworkClientProtocol
    private let purlsStreamContinuation: AsyncStream<FetchedPURLs>.Continuation
    private let purlsAsyncStream: AsyncStream<FetchedPURLs>

    // MARK: - Lifecycle

    init(
        networkClient: NetworkClientProtocol
    ) {
        self.networkClient = networkClient

        let (stream, continuation) = AsyncStream<FetchedPURLs>.makeStream()
        purlsAsyncStream = stream
        purlsStreamContinuation = continuation
    }

    // MARK: - Public

    nonisolated func purlsStream() -> AsyncStream<FetchedPURLs> {
        purlsAsyncStream
    }

    func fetchPURLs(
        for address: String
    ) async throws {
        try await fetchAndYieldPURLs(
            address: address
        )
    }

    func addPURL(
        address: String,
        name: String,
        url: String
    ) async throws {
        _ = try await createPURL(
            address: address,
            name: name,
            url: url
        )

        try? await fetchAndYieldPURLs(
            address: address
        )
    }

    func deletePURL(
        address: String,
        name: String
    ) async throws {
        _ = try await networkClient.run(
            PURLsRequestFactory.makeDeletePURLRequest(
                address: address,
                name: name
            )
        )
    }

    // MARK: - Private

    private func fetchAndYieldPURLs(
        address: String
    ) async throws {
        let purls = try await fetchPURLs(
            address: address
        )

        purlsStreamContinuation.yield(
            FetchedPURLs(
                address: address,
                purls: purls
            )
        )
    }

    private func fetchPURLs(
        address: String
    ) async throws -> [PURLResponse] {
        let request = PURLsRequestFactory.makeAllPURLsRequest(
            address: address
        )

        let response = try await networkClient.run(
            request
        )

        return response.value.response.purls.map(PURLResponse.init)
    }

    private func createPURL(
        address: String,
        name: String,
        url: String
    ) async throws -> CreatePURLResponse {
        let request = PURLsRequestFactory.makeCreatePURLRequest(
            address: address,
            name: name,
            url: url
        )

        let response = try await networkClient.run(
            request
        )

        return response.value
    }
}

// MARK: - Private

private extension PURLResponse {

    /// Initializes the `PURLResponse` model from the network response
    /// model, so that the client doesn't depend on network models.
    ///
    /// - Parameter purlResponse: The network model to be mapped.
    init(
        purlResponse: PURLsResponse.Response.PURLResponse
    ) {
        name = purlResponse.name
        url = purlResponse.url
    }
}
