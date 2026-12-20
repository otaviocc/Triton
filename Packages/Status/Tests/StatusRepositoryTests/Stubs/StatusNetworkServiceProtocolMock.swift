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

import StatusNetworkService
import Synchronization

final class StatusNetworkServiceProtocolMock: StatusNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case postStatus
        case fetchStatuses
    }

    enum Call: Equatable {

        case postStatus(address: String, emoji: String, content: String)
        case fetchStatuses

        var method: Method {
            switch self {
            case .postStatus: .postStatus
            case .fetchStatuses: .fetchStatuses
            }
        }
    }

    private struct State {

        var calls: [Call] = []
        var statuses: [StatusResponse]
        var failingMethods: Set<Method>
    }

    // MARK: - Properties

    private let state: Mutex<State>

    var calls: [Call] {
        state.withLock { $0.calls }
    }

    // MARK: - Lifecycle

    init(
        statuses: [StatusResponse] = [],
        failingMethods: Set<Method> = []
    ) {
        state = Mutex(State(statuses: statuses, failingMethods: failingMethods))
    }

    // MARK: - Public

    func postStatus(
        address: String,
        emoji: String,
        content: String
    ) async throws {
        try record(.postStatus(address: address, emoji: emoji, content: content))
    }

    func fetchStatuses() async throws -> [StatusResponse] {
        try record(.fetchStatuses)

        return state.withLock { $0.statuses }
    }

    func setStatuses(
        _ statuses: [StatusResponse]
    ) {
        state.withLock { $0.statuses = statuses }
    }

    func setFailing(
        _ isFailing: Bool,
        for method: Method
    ) {
        state.withLock { state in
            if isFailing {
                state.failingMethods.insert(method)
            } else {
                state.failingMethods.remove(method)
            }
        }
    }

    // MARK: - Private

    private func record(
        _ call: Call
    ) throws {
        let shouldFail = state.withLock { state in
            state.calls.append(call)
            return state.failingMethods.contains(call.method)
        }

        if shouldFail {
            throw Failure()
        }
    }
}
