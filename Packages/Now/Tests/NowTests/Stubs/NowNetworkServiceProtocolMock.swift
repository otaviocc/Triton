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

    enum Call: Equatable {

        case fetchNowPage(address: String)
        case updateNowPage(address: String, content: String, listed: Bool)
    }

    // MARK: - Properties

    private let shouldFail: Bool
    private let recordedCalls = Mutex<[Call]>([])
    private let nowPages = AsyncStream<NowResponse>.makeStream()

    var calls: [Call] {
        recordedCalls.withLock { $0 }
    }

    // MARK: - Lifecycle

    init(
        shouldFail: Bool = false
    ) {
        self.shouldFail = shouldFail
    }

    // MARK: - Public

    func nowStream() -> AsyncStream<NowResponse> {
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
        _ nowPage: NowResponse
    ) {
        nowPages.continuation.yield(nowPage)
    }

    // MARK: - Private

    private func record(
        _ call: Call
    ) throws {
        recordedCalls.withLock { $0.append(call) }

        if shouldFail {
            throw Failure()
        }
    }
}
