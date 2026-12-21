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

/// An auth session test double that records token writes, counts observers and lets a test log in and out.
public final class AuthSessionServiceProtocolMock: AuthSessionServiceProtocol {

    // MARK: - Nested types

    private struct State {

        var accessToken: String?
        var isLoggedInReadCount = 0
        var setAccessTokenCalls: [String?] = []
        var nextObserverID = 0
        var loginStateObserverCount = 0
        var loginStateContinuations: [Int: AsyncStream<Bool>.Continuation] = [:]
        var logoutContinuations: [AsyncStream<Void>.Continuation] = []
    }

    // MARK: - Properties

    private static let loggedInToken = "test-token"

    private let state: Mutex<State>

    public var accessToken: String? {
        get async { state.withLock { $0.accessToken } }
    }

    public var isLoggedIn: Bool {
        get async {
            state.withLock { state in
                state.isLoggedInReadCount += 1
                return state.accessToken != nil
            }
        }
    }

    public var isLoggedInSnapshot: Bool {
        state.withLock { $0.accessToken != nil }
    }

    /// How many times `isLoggedIn` was read, so a test can wait for an event that leaves no other trace.
    public var isLoggedInReadCount: Int {
        state.withLock { $0.isLoggedInReadCount }
    }

    /// The tokens passed to `setAccessToken(_:)`, in order.
    public var setAccessTokenCalls: [String?] {
        state.withLock { $0.setAccessTokenCalls }
    }

    /// The number of `observeLoginState()` streams ever created, including finished ones.
    public var loginStateObserverCount: Int {
        state.withLock { $0.loginStateObserverCount }
    }

    /// The number of `observeLoginState()` streams that have not terminated yet.
    public var activeLoginStateObserverCount: Int {
        state.withLock { $0.loginStateContinuations.count }
    }

    /// The number of `observeLogoutEvents()` streams ever created, including finished ones.
    public var logoutObserverCount: Int {
        state.withLock { $0.logoutContinuations.count }
    }

    // MARK: - Lifecycle

    /// Starts logged in with a placeholder token, or logged out.
    public init(
        isLoggedIn: Bool = true
    ) {
        state = Mutex(State(accessToken: isLoggedIn ? Self.loggedInToken : nil))
    }

    /// Starts with the given token, logged in when it is not `nil`.
    public init(
        accessToken: String?
    ) {
        state = Mutex(State(accessToken: accessToken))
    }

    // MARK: - Public

    public func setAccessToken(
        _ token: String?
    ) async {
        state.withLock { state in
            state.setAccessTokenCalls.append(token)
        }

        setToken(token)
    }

    public func invalidateAccessToken(
        _ token: String
    ) async {
        let isCurrentToken = state.withLock { $0.accessToken == token }

        guard isCurrentToken else { return }

        logOut()
    }

    public func observeLoginState() -> AsyncStream<Bool> {
        let (stream, continuation) = AsyncStream<Bool>.makeStream()

        let id = state.withLock { state in
            let id = state.nextObserverID
            state.nextObserverID += 1
            state.loginStateObserverCount += 1
            continuation.yield(state.accessToken != nil)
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

    public func observeLogoutEvents() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()

        state.withLock { state in
            state.logoutContinuations.append(continuation)
        }

        return stream
    }

    /// Logs in with a placeholder token and broadcasts `true` to every login state observer.
    public func logIn() {
        setToken(Self.loggedInToken)
    }

    /// Logs out, broadcasting `false` to every login state observer and an event to every logout observer.
    public func logOut() {
        setToken(nil)

        state.withLock { state in
            state.logoutContinuations.forEach { $0.yield() }
        }
    }

    // MARK: - Private

    private func setToken(
        _ token: String?
    ) {
        state.withLock { state in
            state.accessToken = token
            state.loginStateContinuations.values.forEach { $0.yield(token != nil) }
        }
    }
}
