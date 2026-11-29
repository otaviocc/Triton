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

/// A network client whose requests stay in flight until the test releases them.
actor GatedNetworkClient: NetworkClientProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    // MARK: - Properties

    var pendingRequests: Int {
        continuations.count
    }

    private var continuations: [CheckedContinuation<Void, Never>] = []
    private let shouldFail: Bool

    // MARK: - Lifecycle

    init(
        shouldFail: Bool = false
    ) {
        self.shouldFail = shouldFail
    }

    // MARK: - Public

    func run<ResponseModel>(
        _ networkRequest: NetworkRequest<some Any, ResponseModel>
    ) async throws -> NetworkResponse<ResponseModel> {
        await withCheckedContinuation { continuations.append($0) }

        if shouldFail {
            throw Failure()
        }

        return try NetworkResponse(
            value: JSONDecoder().decode(ResponseModel.self, from: Data("{}".utf8)),
            response: URLResponse()
        )
    }

    func releaseOne() {
        continuations.removeFirst().resume()
    }
}
