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

/// A `NetworkClientProtocol` double that records requests and answers or fails by endpoint.
public actor NetworkClientProtocolMock: NetworkClientProtocol {

    // MARK: - Nested types

    /// The error thrown for a failing endpoint.
    public struct Failure: Error {

        public init() {}
    }

    /// The method and path a response or failure is registered for.
    public struct Endpoint: Hashable, Sendable {

        public let method: HTTPMethod
        public let path: String

        public init(
            method: HTTPMethod,
            path: String
        ) {
            self.method = method
            self.path = path
        }
    }

    /// A recorded request; a `Data` body is kept as is, any other body is JSON-encoded.
    public struct Request: Equatable, Sendable {

        public let method: HTTPMethod
        public let path: String
        public let queryItems: [URLQueryItem]
        public let body: Data?

        public init(
            method: HTTPMethod,
            path: String,
            queryItems: [URLQueryItem] = [],
            body: Data?
        ) {
            self.method = method
            self.path = path
            self.queryItems = queryItems
            self.body = body
        }
    }

    // MARK: - Properties

    /// Every request run so far, in order.
    public private(set) var requests: [Request] = []
    private var responses: [Endpoint: Data]
    private var failures: [Endpoint: any Error]

    // MARK: - Lifecycle

    /// Creates a mock that answers `{}` for any endpoint without a registered response.
    ///
    /// - Parameters:
    ///   - responses: The data each endpoint returns.
    ///   - failingEndpoints: The endpoints that throw `Failure`.
    ///   - failures: The endpoints that throw an error of their own, which wins over `failingEndpoints`.
    public init(
        responses: [Endpoint: Data] = [:],
        failingEndpoints: Set<Endpoint> = [],
        failures: [Endpoint: any Error] = [:]
    ) {
        self.responses = responses
        self.failures = failingEndpoints.reduce(into: failures) { failures, endpoint in
            failures[endpoint] = failures[endpoint] ?? Failure()
        }
    }

    // MARK: - Public

    public func run<ResponseModel>(
        _ networkRequest: NetworkRequest<some Any, ResponseModel>
    ) async throws -> NetworkResponse<ResponseModel> {
        let endpoint = Endpoint(
            method: networkRequest.method,
            path: networkRequest.path ?? ""
        )

        try requests.append(
            Request(
                method: endpoint.method,
                path: endpoint.path,
                queryItems: networkRequest.queryItems,
                body: networkRequest.body.map { body in
                    try body as? Data ?? JSONEncoder().encode(body)
                }
            )
        )

        if let failure = failures[endpoint] {
            throw failure
        }

        return try NetworkResponse(
            value: JSONDecoder().decode(
                ResponseModel.self,
                from: responses[endpoint] ?? Data("{}".utf8)
            ),
            response: URLResponse()
        )
    }

    /// Registers the data returned for the endpoint from now on.
    public func setResponse(
        _ data: Data,
        for endpoint: Endpoint
    ) {
        responses[endpoint] = data
    }

    /// Makes the endpoint throw `Failure`, or stop throwing any error.
    public func setFailing(
        _ isFailing: Bool,
        for endpoint: Endpoint
    ) {
        failures[endpoint] = isFailing ? Failure() : nil
    }
}
