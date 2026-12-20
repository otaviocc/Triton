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

/// Creates network clients configured for the GitHub REST API.
public protocol GitHubAPIFactoryProtocol {

    /// Creates an unauthenticated client for `https://api.github.com`.
    func makeGitHubAPIClient() -> NetworkClientProtocol
}

/// The default factory for GitHub REST API clients.
public struct GitHubAPIFactory: GitHubAPIFactoryProtocol {

    // MARK: - Lifecycle

    public init() {}

    // MARK: - Public

    public func makeGitHubAPIClient() -> NetworkClientProtocol {
        NetworkClient(
            configuration: makeAPIConfiguration()
        )
    }
}

// MARK: - Private

private func makeAPIConfiguration() -> NetworkConfiguration {
    .init(
        session: URLSession.shared,
        defaultDecoder: JSONDecoder(),
        defaultEncoder: JSONEncoder(),
        baseURL: URL(string: "https://api.github.com")!,
        logger: StdoutLogger(),
        logLevel: .warning,
        interceptors: []
    )
}
