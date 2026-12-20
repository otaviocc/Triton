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

final class SessionServiceProtocolMock: SessionServiceProtocol {

    // MARK: - Nested types

    private struct State {

        var account: Account
        var address: Address
        var selectedAddresses: [SelectedAddress] = []
        var activeAccountObserverCount = 0
        var activeAddressObserverCount = 0
        var accountContinuations: [AsyncStream<Account>.Continuation] = []
        var addressContinuations: [AsyncStream<Address>.Continuation] = []

        func broadcast() {
            accountContinuations.forEach { $0.yield(account) }
            addressContinuations.forEach { $0.yield(address) }
        }
    }

    // MARK: - Properties

    private let state: Mutex<State>

    var account: Account {
        get async { accountSnapshot }
    }

    var address: Address {
        get async { addressSnapshot }
    }

    var accountSnapshot: Account {
        state.withLock { $0.account }
    }

    var addressSnapshot: Address {
        state.withLock { $0.address }
    }

    var selectedAddresses: [SelectedAddress] {
        state.withLock { $0.selectedAddresses }
    }

    var activeAccountObserverCount: Int {
        state.withLock { $0.activeAccountObserverCount }
    }

    var activeAddressObserverCount: Int {
        state.withLock { $0.activeAddressObserverCount }
    }

    // MARK: - Lifecycle

    init(
        account: Account = .notSynchronized,
        address: Address = .notSet
    ) {
        state = Mutex(State(account: account, address: address))
    }

    // MARK: - Public

    func observeAccount() -> AsyncStream<Account> {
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

    func observeAddress() -> AsyncStream<Address> {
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

    func observeSession() -> AsyncStream<Session> {
        AsyncStream { _ in }
    }

    func setCurrentAccount(
        _ currentAccount: CurrentAccount
    ) async {
        state.withLock { state in
            state.account = .account(current: currentAccount)
            state.broadcast()
        }
    }

    func setSelectedAddress(
        _ address: SelectedAddress
    ) async {
        state.withLock { state in
            state.selectedAddresses.append(address)
            state.address = .address(current: address)
            state.broadcast()
        }
    }

    func clearSession() async {
        state.withLock { state in
            state.account = .notSynchronized
            state.address = .notSet
            state.broadcast()
        }
    }
}
