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

    struct Request: Equatable {

        let method: HTTPMethod
        let path: String
        let body: Data?
    }

    // MARK: - Properties

    private(set) var requests: [Request] = []
    private var responses: [String: Data]
    private var failingPaths: Set<String>

    // MARK: - Lifecycle

    init(
        responses: [String: Data] = [:],
        failingPaths: Set<String> = []
    ) {
        self.responses = responses
        self.failingPaths = failingPaths
    }

    // MARK: - Public

    func run<ResponseModel>(
        _ networkRequest: NetworkRequest<some Any, ResponseModel>
    ) async throws -> NetworkResponse<ResponseModel> {
        let path = networkRequest.path ?? ""

        try requests.append(
            Request(
                method: networkRequest.method,
                path: path,
                body: networkRequest.body.map { body in
                    try body as? Data ?? JSONEncoder().encode(body)
                }
            )
        )

        if failingPaths.contains(path) {
            throw Failure()
        }

        return try NetworkResponse(
            value: JSONDecoder().decode(
                ResponseModel.self,
                from: responses[path] ?? Data("{}".utf8)
            ),
            response: URLResponse()
        )
    }

    func setResponse(
        _ data: Data,
        for path: String
    ) {
        responses[path] = data
    }

    func setFailing(
        _ isFailing: Bool,
        for path: String
    ) {
        if isFailing {
            failingPaths.insert(path)
        } else {
            failingPaths.remove(path)
        }
    }
}
