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

/// A network client that reports a 401 to `onUnauthorized` with the token the rejected request was sent with.
public struct UnauthorizedResponseNetworkClient: NetworkClientProtocol {

    // MARK: - Properties

    private let client: any NetworkClientProtocol
    private let tokenProvider: @Sendable () async -> String?
    private let onUnauthorized: @Sendable (String) async -> Void

    // MARK: - Lifecycle

    /// Creates a client that reads the token through `tokenProvider` before each request.
    public init(
        client: any NetworkClientProtocol,
        tokenProvider: @escaping @Sendable () async -> String?,
        onUnauthorized: @escaping @Sendable (String) async -> Void
    ) {
        self.client = client
        self.tokenProvider = tokenProvider
        self.onUnauthorized = onUnauthorized
    }

    // MARK: - Public

    public func run<ResponseModel>(
        _ networkRequest: NetworkRequest<some Any, ResponseModel>
    ) async throws -> NetworkResponse<ResponseModel> {
        let token = await tokenProvider()

        do {
            return try await client.run(networkRequest)
        } catch {
            if let token,
               case let NetworkClientError.unacceptableStatusCode(statusCode, _, _) = error,
               statusCode == 401
            {
                await onUnauthorized(token)
            }

            throw error
        }
    }
}

public extension NetworkClientProtocol {

    /// Wraps this client so a 401 is reported to `onUnauthorized` with the token the request was sent with.
    func reportingUnauthorizedResponses(
        tokenProvider: @escaping @Sendable () async -> String?,
        onUnauthorized: @escaping @Sendable (String) async -> Void
    ) -> UnauthorizedResponseNetworkClient {
        .init(
            client: self,
            tokenProvider: tokenProvider,
            onUnauthorized: onUnauthorized
        )
    }
}
