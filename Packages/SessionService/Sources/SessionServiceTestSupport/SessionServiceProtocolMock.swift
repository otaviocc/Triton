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

import SessionServiceInterface
import Synchronization

/// An in-memory session service for tests that broadcasts every change and records what it was asked.
public final class SessionServiceProtocolMock: SessionServiceProtocol {

    // MARK: - Nested types

    /// A mutating request the mock received, in order.
    public enum Call: Equatable, Sendable {

        case setCurrentAccount(CurrentAccount)
        case setSelectedAddress(SelectedAddress)
        case clearSession
    }

    private struct State {

        var account: Account
        var address: Address
        var calls: [Call] = []
        var activeAccountObserverCount = 0
        var activeAddressObserverCount = 0
        var accountContinuations: [AsyncStream<Account>.Continuation] = []
        var addressContinuations: [AsyncStream<Address>.Continuation] = []
        var sessionContinuations: [AsyncStream<Session>.Continuation] = []

        var session: Session {
            switch (account, address) {
            case let (.account(currentAccount), .address(selectedAddress)):
                .session(account: currentAccount, selectedAddress: selectedAddress)
            default:
                .notAvailable
            }
        }

        func broadcast() {
            accountContinuations.forEach { $0.yield(account) }
            addressContinuations.forEach { $0.yield(address) }
            sessionContinuations.forEach { $0.yield(session) }
        }
    }

    // MARK: - Properties

    private let state: Mutex<State>

    public var account: Account {
        get async { accountSnapshot }
    }

    public var address: Address {
        get async { addressSnapshot }
    }

    public var accountSnapshot: Account {
        state.withLock { $0.account }
    }

    public var addressSnapshot: Address {
        state.withLock { $0.address }
    }

    /// Every mutating request so far, oldest first.
    public var calls: [Call] {
        state.withLock { $0.calls }
    }

    /// Every address passed to `setSelectedAddress(_:)`, oldest first.
    public var selectedAddresses: [SelectedAddress] {
        calls.compactMap { call in
            guard case let .setSelectedAddress(address) = call else { return nil }
            return address
        }
    }

    /// The number of `observeAccount()` streams ever created, including finished ones.
    public var accountObserverCount: Int {
        state.withLock { $0.accountContinuations.count }
    }

    /// The number of `observeAddress()` streams ever created, including finished ones.
    public var addressObserverCount: Int {
        state.withLock { $0.addressContinuations.count }
    }

    /// The number of `observeSession()` streams ever created, including finished ones.
    public var sessionObserverCount: Int {
        state.withLock { $0.sessionContinuations.count }
    }

    /// The number of `observeAccount()` streams that have not terminated yet.
    public var activeAccountObserverCount: Int {
        state.withLock { $0.activeAccountObserverCount }
    }

    /// The number of `observeAddress()` streams that have not terminated yet.
    public var activeAddressObserverCount: Int {
        state.withLock { $0.activeAddressObserverCount }
    }

    // MARK: - Lifecycle

    /// Starts with the given account and address, logged out and without an address by default.
    public init(
        account: Account = .notSynchronized,
        address: Address = .notSet
    ) {
        state = Mutex(State(account: account, address: address))
    }

    // MARK: - Public

    public func observeAccount() -> AsyncStream<Account> {
        let (stream, continuation) = AsyncStream<Account>.makeStream()

        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.activeAccountObserverCount -= 1 }
        }

        state.withLock { state in
            continuation.yield(state.account)
            state.accountContinuations.append(continuation)
            state.activeAccountObserverCount += 1
        }

        return stream
    }

    public func observeAddress() -> AsyncStream<Address> {
        let (stream, continuation) = AsyncStream<Address>.makeStream()

        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { $0.activeAddressObserverCount -= 1 }
        }

        state.withLock { state in
            continuation.yield(state.address)
            state.addressContinuations.append(continuation)
            state.activeAddressObserverCount += 1
        }

        return stream
    }

    public func observeSession() -> AsyncStream<Session> {
        let (stream, continuation) = AsyncStream<Session>.makeStream()

        state.withLock { state in
            continuation.yield(state.session)
            state.sessionContinuations.append(continuation)
        }

        return stream
    }

    public func setCurrentAccount(
        _ currentAccount: CurrentAccount
    ) async {
        state.withLock { state in
            state.account = .account(current: currentAccount)
            state.calls.append(.setCurrentAccount(currentAccount))
            state.broadcast()
        }
    }

    public func setSelectedAddress(
        _ address: SelectedAddress
    ) async {
        state.withLock { state in
            state.address = .address(current: address)
            state.calls.append(.setSelectedAddress(address))
            state.broadcast()
        }
    }

    public func clearSession() async {
        state.withLock { state in
            state.account = .notSynchronized
            state.address = .notSet
            state.calls.append(.clearSession)
            state.broadcast()
        }
    }
}
