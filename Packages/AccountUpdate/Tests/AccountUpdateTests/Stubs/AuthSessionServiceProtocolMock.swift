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

import AuthSessionServiceInterface
import Synchronization

final class AuthSessionServiceProtocolMock: AuthSessionServiceProtocol {

    // MARK: - Nested types

    private struct State {

        var isLoggedIn: Bool
        var isLoggedInReadCount = 0
        var nextObserverID = 0
        var loginStateContinuations: [Int: AsyncStream<Bool>.Continuation] = [:]
        var logoutContinuations: [AsyncStream<Void>.Continuation] = []
    }

    // MARK: - Properties

    private let state: Mutex<State>

    var accessToken: String? {
        get async { isLoggedInSnapshot ? "test-token" : nil }
    }

    var isLoggedIn: Bool {
        get async {
            state.withLock { state in
                state.isLoggedInReadCount += 1
                return state.isLoggedIn
            }
        }
    }

    var isLoggedInSnapshot: Bool {
        state.withLock { $0.isLoggedIn }
    }

    var isLoggedInReadCount: Int {
        state.withLock { $0.isLoggedInReadCount }
    }

    var loginStateObserverCount: Int {
        state.withLock { $0.loginStateContinuations.count }
    }

    var logoutObserverCount: Int {
        state.withLock { $0.logoutContinuations.count }
    }

    // MARK: - Lifecycle

    init(
        isLoggedIn: Bool = true
    ) {
        state = Mutex(State(isLoggedIn: isLoggedIn))
    }

    // MARK: - Public

    func setAccessToken(
        _ token: String?
    ) async {}

    func observeLoginState() -> AsyncStream<Bool> {
        let (stream, continuation) = AsyncStream<Bool>.makeStream()

        let id = state.withLock { state in
            let id = state.nextObserverID
            state.nextObserverID += 1
            continuation.yield(state.isLoggedIn)
            state.loginStateContinuations[id] = continuation
            return id
        }

        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in
                state.loginStateContinuations[id] = nil
            }
        }

        return stream
    }

    func observeLogoutEvents() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()

        state.withLock { state in
            state.logoutContinuations.append(continuation)
        }

        return stream
    }

    func logIn() {
        setLoggedIn(true)
    }

    func logOut() {
        guard setLoggedIn(false) else { return }

        state.withLock { state in
            state.logoutContinuations.forEach { $0.yield() }
        }
    }

    // MARK: - Private

    @discardableResult
    private func setLoggedIn(
        _ isLoggedIn: Bool
    ) -> Bool {
        state.withLock { state in
            guard state.isLoggedIn != isLoggedIn else { return false }

            state.isLoggedIn = isLoggedIn
            state.loginStateContinuations.values.forEach { $0.yield(isLoggedIn) }
            return true
        }
    }
}
