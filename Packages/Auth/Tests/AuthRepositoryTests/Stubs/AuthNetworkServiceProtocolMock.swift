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

import AuthNetworkService
import Foundation
import Synchronization

final class AuthNetworkServiceProtocolMock: AuthNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Call: Equatable {

        case authorizationURL(state: String)
        case accessToken(code: String)
    }

    // MARK: - Properties

    private let shouldFail: Bool
    private let buildsAuthorizationURL: Bool
    private let recordedCalls = Mutex<[Call]>([])

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        shouldFail: Bool = false,
        buildsAuthorizationURL: Bool = true
    ) {
        self.shouldFail = shouldFail
        self.buildsAuthorizationURL = buildsAuthorizationURL
    }

    // MARK: - Public

    func authorizationURL(
        state: String
    ) -> URL? {
        recordedCalls.withLock { $0.append(.authorizationURL(state: state)) }

        guard buildsAuthorizationURL else { return nil }

        var components = URLComponents(string: "https://auth.example/authorize")
        components?.queryItems = [.init(name: "state", value: state)]

        return components?.url
    }

    func accessToken(
        code: String
    ) async throws -> String {
        recordedCalls.withLock { $0.append(.accessToken(code: code)) }

        if shouldFail {
            throw Failure()
        }

        return "token-for-\(code)"
    }
}
