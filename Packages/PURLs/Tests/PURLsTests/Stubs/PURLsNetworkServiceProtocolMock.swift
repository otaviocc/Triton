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

import PURLsNetworkService
import Synchronization

final class PURLsNetworkServiceProtocolMock: PURLsNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchPURLs
        case addPURL
        case deletePURL
    }

    enum Call: Equatable {

        case fetchPURLs(address: String)
        case addPURL(address: String, name: String, url: String)
        case deletePURL(address: String, name: String)

        var method: Method {
            switch self {
            case .fetchPURLs: .fetchPURLs
            case .addPURL: .addPURL
            case .deletePURL: .deletePURL
            }
        }
    }

    // MARK: - Properties

    private let failingMethods: Set<Method>
    private let recordedCalls = Mutex<[Call]>([])
    private let purls = AsyncStream<[PURLResponse]>.makeStream()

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

    func purlsStream() -> AsyncStream<[PURLResponse]> {
        purls.stream
    }

    func fetchPURLs(
        for address: String
    ) async throws {
        try record(.fetchPURLs(address: address))
    }

    func addPURL(
        address: String,
        name: String,
        url: String
    ) async throws {
        try record(.addPURL(address: address, name: name, url: url))
    }

    func deletePURL(
        address: String,
        name: String
    ) async throws {
        try record(.deletePURL(address: address, name: name))
    }

    func emit(
        _ purls: [PURLResponse]
    ) {
        self.purls.continuation.yield(purls)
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
