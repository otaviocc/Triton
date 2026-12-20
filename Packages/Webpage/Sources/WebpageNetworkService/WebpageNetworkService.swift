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

/// A protocol for network operations related to webpage content management.
///
/// This protocol defines the interface for fetching and updating webpage content on a remote server.
/// It provides both synchronous operations and streaming capabilities to observe webpage changes
/// in real-time. Implementations handle network communication and data transformation from
/// API responses to client-friendly models.
///
/// The protocol supports the webpage editing workflow where users can fetch current content,
/// make modifications, and publish updates back to the server.
public protocol WebpageNetworkServiceProtocol: AnyObject, Sendable {

    /// Provides a stream of webpage content changes.
    ///
    /// This method returns an AsyncStream that emits a `FetchedWebpage` value, pairing the
    /// fetched `WebResponse` with the address it was fetched for, whenever webpage content
    /// is fetched. This enables reactive UI updates and real-time synchronization between
    /// the network and persistence layers.
    ///
    /// The stream continues indefinitely until the service is deallocated.
    ///
    /// - Returns: An `AsyncStream<FetchedWebpage>` that emits webpage updates.
    func webpageStream() -> AsyncStream<FetchedWebpage>

    /// Fetches the current webpage content for a specific address.
    ///
    /// This method retrieves the latest webpage content from the remote server
    /// and emits the result through the webpage stream. The fetched content
    /// includes both the markdown content and the last modification timestamp.
    ///
    /// - Parameter address: The address to fetch webpage content for.
    /// - Throws: Network errors, API errors, or decoding errors if the fetch operation fails.
    func fetchWebpage(
        for address: String
    ) async throws

    /// Updates the webpage content for a specific address.
    ///
    /// This method uploads new content to the remote server and publishes it immediately.
    /// The update operation replaces the entire webpage content with the provided text.
    ///
    /// Note: This method performs the update but does not emit results through the stream.
    /// Typically, a fetch operation should follow to get the updated content and timestamp.
    ///
    /// - Parameters:
    ///   - address: The address where the webpage should be updated.
    ///   - content: The new markdown content to publish.
    /// - Throws: Network errors, authentication errors, or API errors if the update fails.
    func updateWebpage(
        address: String,
        content: String
    ) async throws
}

actor WebpageNetworkService: WebpageNetworkServiceProtocol {

    // MARK: - Properties

    private let networkClient: NetworkClientProtocol
    private let webpageStreamContinuation: AsyncStream<FetchedWebpage>.Continuation
    private let webpageAsyncStream: AsyncStream<FetchedWebpage>

    // MARK: - Lifecycle

    init(
        networkClient: NetworkClientProtocol
    ) {
        self.networkClient = networkClient

        let (stream, continuation) = AsyncStream<FetchedWebpage>.makeStream()
        webpageAsyncStream = stream
        webpageStreamContinuation = continuation
    }

    // MARK: - Public

    nonisolated func webpageStream() -> AsyncStream<FetchedWebpage> {
        webpageAsyncStream
    }

    func fetchWebpage(
        for address: String
    ) async throws {
        let response = try await networkClient.run(
            WebpageRequestFactory.makeWebpageRequest(
                address: address
            )
        )

        let webpage = WebResponse(
            webResponse: response.value.response
        )

        webpageStreamContinuation.yield(
            FetchedWebpage(
                address: address,
                webpage: webpage
            )
        )
    }

    func updateWebpage(
        address: String,
        content: String
    ) async throws {
        _ = try await networkClient.run(
            WebpageRequestFactory.makeUpdateWebpageRequest(
                address: address,
                content: content,
                publish: true
            )
        )
    }
}

// MARK: - Private

private extension WebResponse {

    /// Initializes the `WebResponse` model from the network response
    /// model, so that the client doesn't depend on network models.
    ///
    /// - Parameter webResponse: The network model to be mapped.
    init(
        webResponse: WebpageResponse.Response
    ) {
        markdownContent = webResponse.content
        timestamp = Double(webResponse.modified) ?? 0
    }
}
