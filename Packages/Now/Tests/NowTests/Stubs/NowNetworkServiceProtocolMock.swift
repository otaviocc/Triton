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

import NowNetworkService
import Synchronization

final class NowNetworkServiceProtocolMock: NowNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchNowPage
        case updateNowPage
    }

    enum Call: Equatable {

        case fetchNowPage(address: String)
        case updateNowPage(address: String, content: String, listed: Bool)

        var method: Method {
            switch self {
            case .fetchNowPage: .fetchNowPage
            case .updateNowPage: .updateNowPage
            }
        }
    }

    // MARK: - Properties

    private let failingMethods: Set<Method>
    private let recordedCalls = Mutex<[Call]>([])
    private let nowPages = AsyncStream<FetchedNowPage>.makeStream()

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

    func nowStream() -> AsyncStream<FetchedNowPage> {
        nowPages.stream
    }

    func fetchNowPage(
        for address: String
    ) async throws {
        try record(.fetchNowPage(address: address))
    }

    func updateNowPage(
        address: String,
        content: String,
        listed: Bool
    ) async throws {
        try record(.updateNowPage(address: address, content: content, listed: listed))
    }

    func emit(
        _ fetched: FetchedNowPage
    ) {
        nowPages.continuation.yield(fetched)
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
