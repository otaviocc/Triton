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

import Synchronization
import WebpageNetworkService

final class WebpageNetworkServiceProtocolMock: WebpageNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchWebpage
        case updateWebpage
    }

    enum Call: Equatable {

        case fetchWebpage(address: String)
        case updateWebpage(address: String, content: String)

        var method: Method {
            switch self {
            case .fetchWebpage: .fetchWebpage
            case .updateWebpage: .updateWebpage
            }
        }
    }

    // MARK: - Properties

    private let failingMethods: Set<Method>
    private let recordedCalls = Mutex<[Call]>([])
    private let webpages = AsyncStream<FetchedWebpage>.makeStream()

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        failingMethods: Set<Method> = []
    ) {
        self.failingMethods = failingMethods
    }

    // MARK: - Public

    func webpageStream() -> AsyncStream<FetchedWebpage> {
        webpages.stream
    }

    func fetchWebpage(
        for address: String
    ) async throws {
        try record(.fetchWebpage(address: address))
    }

    func updateWebpage(
        address: String,
        content: String
    ) async throws {
        try record(.updateWebpage(address: address, content: content))
    }

    func emit(
        _ fetched: FetchedWebpage
    ) {
        webpages.continuation.yield(fetched)
    }

    // MARK: - Private

    private func record(
        _ call: Call
    ) throws {
        recordedCalls.withLock { $0.append(call) }

        if failingMethods.contains(call.method) {
            throw Failure()
        }
    }
}
