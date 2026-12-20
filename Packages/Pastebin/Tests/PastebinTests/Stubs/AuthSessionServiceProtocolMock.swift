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
        var loginStateContinuations: [AsyncStream<Bool>.Continuation] = []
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
    ) async {
        setLoggedIn(token != nil)
    }

    func observeLoginState() -> AsyncStream<Bool> {
        let (stream, continuation) = AsyncStream<Bool>.makeStream()

        state.withLock { state in
            continuation.yield(state.isLoggedIn)
            state.loginStateContinuations.append(continuation)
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

    func logOut() {
        setLoggedIn(false)

        state.withLock { state in
            state.logoutContinuations.forEach { $0.yield() }
        }
    }

    // MARK: - Private

    private func setLoggedIn(
        _ isLoggedIn: Bool
    ) {
        state.withLock { state in
            state.isLoggedIn = isLoggedIn
            state.loginStateContinuations.forEach { $0.yield(isLoggedIn) }
        }
    }
}
