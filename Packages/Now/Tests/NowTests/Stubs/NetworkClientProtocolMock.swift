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

actor NetworkClientProtocolMock: NetworkClientProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    struct Endpoint: Hashable {

        let method: HTTPMethod
        let path: String
    }

    struct Request: Equatable {

        let method: HTTPMethod
        let path: String
        let body: Data?
    }

    // MARK: - Properties

    private(set) var requests: [Request] = []
    private var responses: [Endpoint: Data]
    private var failingEndpoints: Set<Endpoint>

    // MARK: - Lifecycle

    init(
        responses: [Endpoint: Data] = [:],
        failingEndpoints: Set<Endpoint> = []
    ) {
        self.responses = responses
        self.failingEndpoints = failingEndpoints
    }

    // MARK: - Public

    func run<ResponseModel>(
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
                body: networkRequest.body.map { try JSONEncoder().encode($0) }
            )
        )

        if failingEndpoints.contains(endpoint) {
            throw Failure()
        }

        return try NetworkResponse(
            value: JSONDecoder().decode(
                ResponseModel.self,
                from: responses[endpoint] ?? Data("{}".utf8)
            ),
            response: URLResponse()
        )
    }

    func setResponse(
        _ data: Data,
        for endpoint: Endpoint
    ) {
        responses[endpoint] = data
    }

    func setFailing(
        _ isFailing: Bool,
        for endpoint: Endpoint
    ) {
        if isFailing {
            failingEndpoints.insert(endpoint)
        } else {
            failingEndpoints.remove(endpoint)
        }
    }
}
