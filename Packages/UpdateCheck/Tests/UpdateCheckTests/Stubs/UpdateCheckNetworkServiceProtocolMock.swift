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
import UpdateCheckNetworkService

final class UpdateCheckNetworkServiceProtocolMock: UpdateCheckNetworkServiceProtocol {

    // MARK: - Nested types

    struct Failure: Error {}

    enum Method: Hashable {

        case fetchLatestRelease
    }

    enum Call: Equatable {

        case fetchLatestRelease

        var method: Method {
            switch self {
            case .fetchLatestRelease: .fetchLatestRelease
            }
        }
    }

    private struct State {

        var calls: [Call] = []
        var failingMethods: Set<Method>
        var isSuspendingCalls: Bool
        var suspendedCalls: [CheckedContinuation<Void, Never>] = []
    }

    // MARK: - Properties

    private let release: ReleaseResponse
    private let state: Mutex<State>

    var calls: [Call] {
        state.withLock { $0.calls }
    }

    // MARK: - Lifecycle

    init(
        release: ReleaseResponse,
        failingMethods: Set<Method> = [],
        suspendsCalls: Bool = false
    ) {
        self.release = release
        state = Mutex(
            State(
                failingMethods: failingMethods,
                isSuspendingCalls: suspendsCalls
            )
        )
    }

    // MARK: - Public

    func fetchLatestRelease() async throws -> ReleaseResponse {
        try await perform(.fetchLatestRelease)

        return release
    }

    func stopFailing(
        _ method: Method
    ) {
        state.withLock { _ = $0.failingMethods.remove(method) }
    }

    func resumeSuspendedCalls() {
        let continuations = state.withLock { state in
            state.isSuspendingCalls = false
            defer { state.suspendedCalls = [] }
            return state.suspendedCalls
        }

        continuations.forEach { $0.resume() }
    }

    // MARK: - Private

    private func perform(
        _ call: Call
    ) async throws {
        await withCheckedContinuation { continuation in
            let shouldResume = state.withLock { state in
                state.calls.append(call)

                guard state.isSuspendingCalls else { return true }

                state.suspendedCalls.append(continuation)
                return false
            }

            if shouldResume {
                continuation.resume()
            }
        }

        let shouldFail = state.withLock { $0.failingMethods.contains(call.method) }

        if shouldFail {
            throw Failure()
        }
    }
}
