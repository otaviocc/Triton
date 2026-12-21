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
import Foundation
import Synchronization

public actor AuthSessionService: AuthSessionServiceProtocol {

    // MARK: - Properties

    private var _accessToken: String?
    private var _isLoggedIn: Bool {
        didSet { loginStorage.withLock { $0 = _isLoggedIn } }
    }

    private let loginStorage: Mutex<Bool>
    private let keychainStore: KeychainStoreProtocol

    private let loginStateContinuation: AsyncStream<Bool>.Continuation
    private let logoutEventContinuation: AsyncStream<Void>.Continuation
    private var loginStateObservers: [UUID: AsyncStream<Bool>.Continuation] = [:]
    private var logoutEventObservers: [UUID: AsyncStream<Void>.Continuation] = [:]
    public nonisolated let logoutEventStream: AsyncStream<Void>

    public var isLoggedIn: Bool {
        _isLoggedIn
    }

    public nonisolated var isLoggedInSnapshot: Bool {
        loginStorage.withLock { $0 }
    }

    public var accessToken: String? {
        _accessToken
    }

    // MARK: - Lifecycle

    init(
        keychainStore: KeychainStoreProtocol
    ) {
        self.keychainStore = keychainStore

        let token = keychainStore.wrappedValue
        _accessToken = token
        _isLoggedIn = token != nil
        loginStorage = Mutex(token != nil)

        var loginContinuation: AsyncStream<Bool>.Continuation!
        _ = AsyncStream<Bool> { continuation in
            loginContinuation = continuation
        }
        loginStateContinuation = loginContinuation

        var logoutContinuation: AsyncStream<Void>.Continuation!
        var logoutStream: AsyncStream<Void>!
        logoutStream = AsyncStream<Void> { continuation in
            logoutContinuation = continuation
        }
        logoutEventStream = logoutStream
        logoutEventContinuation = logoutContinuation
    }

    // MARK: - Public

    public func setAccessToken(_ token: String?) async {
        let previousToken = _accessToken
        _accessToken = token
        keychainStore.wrappedValue = token

        let newLoginState = token != nil

        if _isLoggedIn != newLoginState {
            _isLoggedIn = newLoginState
            for observer in loginStateObservers.values {
                observer.yield(newLoginState)
            }
        }

        if previousToken != nil, token == nil {
            for observer in logoutEventObservers.values {
                observer.yield()
            }
        }
    }

    public func invalidateAccessToken(_ token: String) async {
        guard token == _accessToken else { return }

        await setAccessToken(nil)
    }

    public nonisolated func observeLoginState() -> AsyncStream<Bool> {
        let id = UUID()

        return AsyncStream { continuation in
            Task { [weak self] in
                await self?.addLoginStateObserver(id: id, continuation: continuation)
            }

            continuation.onTermination = { @Sendable [weak self] _ in
                Task { await self?.removeLoginStateObserver(id) }
            }
        }
    }

    public nonisolated func observeLogoutEvents() -> AsyncStream<Void> {
        let id = UUID()

        return AsyncStream { continuation in
            Task { [weak self] in
                await self?.addLogoutEventObserver(id: id, continuation: continuation)
            }

            continuation.onTermination = { @Sendable [weak self] _ in
                Task { await self?.removeLogoutEventObserver(id) }
            }
        }
    }

    // MARK: - Private

    private func addLoginStateObserver(
        id: UUID,
        continuation: AsyncStream<Bool>.Continuation
    ) {
        loginStateObservers[id] = continuation
        continuation.yield(_isLoggedIn)
    }

    private func removeLoginStateObserver(
        _ id: UUID
    ) {
        loginStateObservers.removeValue(forKey: id)
    }

    private func addLogoutEventObserver(
        id: UUID,
        continuation: AsyncStream<Void>.Continuation
    ) {
        logoutEventObservers[id] = continuation
    }

    private func removeLogoutEventObserver(
        _ id: UUID
    ) {
        logoutEventObservers.removeValue(forKey: id)
    }
}
